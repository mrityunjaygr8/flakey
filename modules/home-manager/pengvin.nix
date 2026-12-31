{pkgs, ...}: {
  home.packages = with pkgs; [
    pengvin
  ];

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
