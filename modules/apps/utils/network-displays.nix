{ lib, config, pkgs, ... }:
let
  # niri reports DMA-BUFs as 1 byte long (consumers are meant to ignore the
  # size), but pipewiresrc believes it and the GL upload then crashes. Use the
  # real buffer size. Only the casting app gets this pipewire.
  pipewire = pkgs.pipewire.overrideAttrs (old: {
    postPatch = (old.postPatch or "") + ''
      substituteInPlace src/gst/gstpipewirepool.c \
        --replace-fail \
          'GstFdMemoryFlags fd_flags = GST_FD_MEMORY_FLAG_NONE;' \
          'GstFdMemoryFlags fd_flags = GST_FD_MEMORY_FLAG_NONE;
      off_t real_size = lseek (d->fd, 0, SEEK_END);

      if (d->maxsize <= 1 && real_size > 0)
        d->maxsize = real_size;'
      substituteInPlace src/gst/gstpipewiresrc.c \
        --replace-fail \
          'gst_memory_share (pmem, d->chunk->offset, d->chunk->size);' \
          'gst_memory_share (pmem, d->chunk->offset,
            d->type == SPA_DATA_DmaBuf && d->chunk->size == 1 ? -1 : (gssize) d->chunk->size);'

      # niri doesn't timestamp its frames, so never hold them back until
      # their timestamp is "due".
      substituteInPlace src/gst/gstpipewiresrc.c \
        --replace-fail \
          '/* for live sources, sync on the timestamp of the buffer */
        if (gst_base_src_is_live (basesrc)) {' \
          'if (FALSE) {'
    '';
  });

  # niri only shares the screen as GPU buffers (DMA-BUF), which the app's
  # capture pipeline rejects ("no more input formats"). Copy them to normal
  # memory first, converting right away so niri gets its buffers back.
  gnome-network-displays = (pkgs.gnome-network-displays.override { inherit pipewire; }).overrideAttrs (old: {
    postPatch = (old.postPatch or "") + ''
      substituteInPlace src/app/nd-window.c \
        --replace-fail \
          'dst = gst_element_factory_make ("intervideosink", "inter video sink");' \
          'GstElement *download = gst_parse_bin_from_description ("glupload ! glcolorconvert ! gldownload ! videoconvert ! capsfilter caps=video/x-raw,format=I420", TRUE, NULL);
        if (!download)
          g_error ("Error creating GL download elements, missing dependency!");
        gst_bin_add (bin, download);

        dst = gst_element_factory_make ("intervideosink", "inter video sink");' \
        --replace-fail \
          'gst_element_link_many (src, filter, dst, NULL);' \
          'gst_element_link_many (src, filter, download, dst, NULL);' \
        --replace-fail \
          'gst_element_link_many (src, dst, NULL);' \
          'gst_element_link_many (src, download, dst, NULL);'

      # niri doesn't timestamp its frames, so GStreamer's QoS thinks they are
      # all late and drops everything after the first few (frozen picture).
      substituteInPlace src/app/nd-window.c \
        --replace-fail \
          '"max-lateness", (gint64) - 1,' \
          '"max-lateness", (gint64) - 1,
                      "qos", FALSE,'

      # Always feed the encoder one fixed format. Otherwise the stream starts
      # with a black placeholder and changes format when the screen arrives (or
      # the cast changes size), which the TV may not recover from.
      substituteInPlace src/app/nd-window.c \
        --replace-fail \
          'gst_bin_add (bin, res);' \
          'GstElement *fixed = gst_parse_bin_from_description ("videoscale ! videoconvert ! capsfilter caps=video/x-raw,format=I420,width=1920,height=1080,framerate=30/1,pixel-aspect-ratio=1/1,colorimetry=bt709,chroma-site=mpeg2", TRUE, NULL);
        if (!fixed)
          g_error ("Error creating format conversion elements, missing dependency!");
        gst_bin_add_many (bin, res, fixed, NULL);
        gst_element_link (res, fixed);
        res = fixed;'

      # The app starts its pipeline twice (connection check, then playback).
      # Keep the capture in its own pipeline so it is only started once.
      substituteInPlace src/app/nd-window.c \
        --replace-fail \
          'static GstElement *
      sink_create_source_cb (NdWindow * self, NdSink * sink)' \
          'static void
      stop_capture (gpointer data)
      {
        gst_element_set_state (GST_ELEMENT (data), GST_STATE_NULL);
        gst_object_unref (data);
      }

      static GstElement *
      sink_create_source_cb (NdWindow * self, NdSink * sink)' \
        --replace-fail \
          'bin = GST_BIN (gst_bin_new ("screencast source bin"));' \
          'GstBin *out = GST_BIN (gst_bin_new ("screencast source bin"));
        bin = GST_BIN (gst_object_ref_sink (gst_pipeline_new ("screencast capture")));' \
        --replace-fail \
          'res = gst_element_factory_make ("intervideosrc", "screencastsrc");' \
          'g_object_set_data_full (G_OBJECT (out), "nd-capture", bin, stop_capture);
        if (gst_element_set_state (GST_ELEMENT (bin), GST_STATE_PLAYING) == GST_STATE_CHANGE_FAILURE)
          g_warning ("Could not start the screen capture");
        bin = out;

        res = gst_element_factory_make ("intervideosrc", "screencastsrc");'

      # The app only asks x264 for low latency once it is already running,
      # which has no effect and adds ~2s of delay. Set it up front.
      substituteInPlace src/wfd/wfd-media-factory.c \
        --replace-fail \
          '"Profile Baseline");
            break;' \
          '"Profile Baseline");
            g_object_set (encoder,
                          "pass", 4,
                          "tune", 0x4,
                          "threads", 1,
                          "speed-preset", 1,
                          "bitrate", 4096,
                          "key-int-max", 30,
                          "vbv-buf-capacity", 50,
                          "ref", 1,
                          "bframes", (guint) 0,
                          "b-adapt", FALSE,
                          "cabac", FALSE,
                          "dct8x8", FALSE,
                          "rc-lookahead", 0,
                          "sync-lookahead", 0,
                          "sliced-threads", FALSE,
                          "insert-vui", TRUE,
                          NULL);
            break;'
    '';
  });
in
lib.my.mkModule { inherit config; } "apps.utils.network-displays" "Cast screen to a TV" {
  hm.home.packages = [ gnome-network-displays ];

  # TV discovery
  services.avahi.enable = true;

  networking.firewall = {
    trustedInterfaces = [ "p2p-wl+" ]; # Miracast direct link
    allowedTCPPorts = [ 7236 7250 ];
    allowedUDPPorts = [ 7236 5353 ];
  };

  # The Hisense TV hosts its own Wi-Fi Direct group while in casting mode, but
  # NetworkManager only ever negotiates a new one, so connecting times out.
  # Let wpa_supplicant join an existing group when there is one.
  networking.networkmanager.package = pkgs.networkmanager.overrideAttrs (old: {
    postPatch = (old.postPatch or "") + ''
      substituteInPlace src/core/supplicant/nm-supplicant-interface.c \
        --replace-fail \
          'g_variant_builder_add(&builder, "{sv}", "join", g_variant_new_boolean(FALSE));' \
          'g_variant_builder_add(&builder, "{sv}", "auto_join", g_variant_new_boolean(TRUE));'
    '';
  });

  # NixOS #599682: hardening hides Miracast peers from NetworkManager
  networking.wireless.enableHardening = false;

  # NixOS #599681: don't restart wpa_supplicant for P2P interfaces
  # (fixed upstream by #605054; drop once nixpkgs includes it)
  services.udev.packages = [
    (pkgs.writeTextDir "lib/udev/rules.d/98-wpa-p2p.rules" ''
      KERNEL=="p2p-*", RUN:="${pkgs.coreutils}/bin/true"
    '')
  ];
}
