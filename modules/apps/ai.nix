{ lib, config, pkgs, ...}:
lib.my.mkModule { inherit config; } "apps.ai" "ai i guess" {
  hardware.graphics.enable = true;
    environment.systemPackages = [
      pkgs.llama-cpp-vulkan
      pkgs.vulkan-tools
      pkgs.unstable.claude-code
    ];
}
