# Waveshare UPS HAT (B): 2S battery pack behind an INA219 on the Pi's I2C bus.
# Read through the kernel's ina2xx hwmon driver; `battery` prints the current state.
{ lib, config, pkgs, ... }:
let
  # The GPIO header bus, found by hardware address: its i2c-N number is not stable
  # (i2c-0 and i2c-1 are the HDMI ports on mainline kernels)
  bus = "/sys/bus/platform/devices/fe804000.i2c/i2c-*";

  battery = pkgs.writeShellApplication {
    name = "battery";
    text = ''
      hwmon=$(echo ${bus}/*-0042/hwmon/hwmon*)
      if [ ! -r "$hwmon/in1_input" ]; then
        echo "battery: UPS HAT not available, see: systemctl status ups-hat-b" >&2
        exit 1
      fi

      mv=$(<"$hwmon/in1_input")
      ma=$(<"$hwmon/curr1_input")

      # No fuel gauge: estimate linearly from 6.0 V (empty) to 8.4 V (full), as Waveshare does
      percent=$(( (mv - 6000) / 24 ))
      if (( percent > 100 )); then percent=100; fi
      if (( percent < 0 )); then percent=0; fi

      # Positive current flows into the batteries
      state=idle
      if (( ma > 0 )); then state=charging; fi
      if (( ma < 0 )); then state=discharging; fi

      echo "$percent% $state ($mv mV, $ma mA)"
    '';
  };
in
lib.my.mkModule { inherit config; } "hardware.upsHatB" "Waveshare UPS HAT (B) battery monitoring" {
  hardware.i2c.enable = true;
  boot.kernelModules = [ "ina2xx" ];

  environment.systemPackages = [ battery pkgs.i2c-tools ];

  # The HAT is not described in the device tree, so register the sensor by hand
  systemd.services.ups-hat-b = {
    description = "Register the UPS HAT (B) battery sensor";
    wantedBy = [ "multi-user.target" ];
    after = [ "systemd-modules-load.service" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      for _ in $(seq 10); do
        bus=$(echo ${bus})
        [ -e "$bus/new_device" ] && break
        sleep 1
      done

      [ -e "$bus/''${bus##*i2c-}-0042" ] || echo ina219 0x42 > "$bus/new_device"

      hwmon=$(echo ${bus}/*-0042/hwmon/hwmon*)
      if [ ! -e "$hwmon/shunt_resistor" ]; then
        echo "no INA219 answered at 0x42 on $bus" >&2
        echo 0x42 > "$bus/delete_device"
        exit 1
      fi

      echo 100000 > "$hwmon/shunt_resistor" # 0.1 ohm, in micro-ohms
    '';
  };
}
