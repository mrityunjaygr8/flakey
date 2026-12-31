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
}
