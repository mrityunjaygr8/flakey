{pkgs, ...}: {
  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      vulkan-loader
    ];
  };

  programs.gamemode.enable = true;
  users.users.mgr8.extraGroups = ["gamemode"];

  environment.systemPackages = with pkgs; [
    gamescope
    mangohud
    vulkan-tools
  ];

  # PengVIn looks for MangoHud's Vulkan implicit-layer manifest under
  # XDG_DATA_HOME/vulkan, /etc/vulkan, /usr/share/vulkan, or
  # VK_ADD_IMPLICIT_LAYER_PATH. NixOS puts it in /run/current-system/sw/share,
  # so point the loader at the store path explicitly.
  environment.sessionVariables.VK_ADD_IMPLICIT_LAYER_PATH =
    "${pkgs.mangohud}/share/vulkan/implicit_layer.d";

  # DualSense over Bluetooth streams ~220 input reports/s; with L2CAP ERTM
  # enabled the send buffer fills and BlueZ tears down the HID session
  # ("hidp_send_message() ... Resource temporarily unavailable (11)").
  boot.extraModprobeConfig = "options bluetooth disable_ertm=1";

  # Use the kernel HIDP path instead of BlueZ's userspace HID proxy, which is
  # the side that drops the DualSense HID session with the error above.
  hardware.bluetooth.input.General.UserspaceHID = false;
}
