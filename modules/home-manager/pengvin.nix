{pkgs, ...}: {
  home.packages = with pkgs; [
    pengvin
  ];

  home.sessionVariables.VK_ADD_IMPLICIT_LAYER_PATH =
    "${pkgs.mangohud}/share/vulkan/implicit_layer.d";

  xdg.desktopEntries.pengvin = {
    name = "PengVIn";
    genericName = "GTA VI runtime";
    comment = "Native Linux AMD runtime for Grand Theft Auto VI";
    exec = "env MANGOHUD=1 gamemoderun ${pkgs.pengvin}/bin/pengvin gui";
    icon = "applications-games";
    terminal = false;
    categories = ["Game"];
  };
}
