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

  # Allow running AppImages directly (PengVIn.AppImage is executed in place
  # from ~/Applications so its self-updater can replace the file).
  boot.binfmt.registrations.appimage = {
    wrapInterpreterInShell = false;
    interpreter = "${pkgs.appimage-run}/bin/appimage-run";
    recognitionType = "magic";
    offset = 0;
    mask = ''\xff\xff\xff\xff\x00\x00\x00\x00\xff\xff\xff'';
    magicOrExtension = ''\x7fELF\x00\x00\x00\x00AI\x02'';
  };
}
