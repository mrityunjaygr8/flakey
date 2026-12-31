{lib, pkgs, ...}: {
  home.packages = with pkgs; [
    appimage-run
    qbittorrent
  ];

  home.activation.pengvinApplicationsDir = lib.hm.dag.entryAfter ["writeBoundary"] ''
    run mkdir -p "$HOME/Applications"
  '';

  xdg.desktopEntries.pengvin = {
    name = "PengVIn";
    genericName = "GTA VI runtime";
    comment = "Native Linux AMD runtime for Grand Theft Auto VI";
    exec = "env MANGOHUD=1 gamemoderun /home/mgr8/Applications/PengVIn.AppImage";
    icon = "applications-games";
    terminal = false;
    categories = ["Game"];
  };
}
