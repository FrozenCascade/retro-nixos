{ pkgs, ... }:
{
  # KDE applications without enabling the Plasma desktop
  environment.systemPackages = with pkgs.kdePackages; [
    gwenview
    dolphin
    ark
    okular
    kate
    kio-extras
    kdegraphics-thumbnailers
    ffmpegthumbs
    kimageformats
    breeze-icons
    breeze
    plasma-integration
    kde-cli-tools
    kservice
    kconfig
    kleopatra
    filelight # disk usage map
  ];

  xdg.portal.config.hyprland = {
    default = [
      "hyprland"
      "gtk"
    ];
    "org.freedesktop.impl.portal.FileChoo ser" = [ "kde" ];
  };

  # KDE portal backend, including Dolphin's application chooser
  xdg.portal = {
    enable = true;
    extraPortals = [
      pkgs.kdePackages.xdg-desktop-portal-kde
    ];
  };

  # Application-menu metadata used by KDE application discovery
  environment.etc."xdg/menus/applications.menu".source =
    "${pkgs.kdePackages.plasma-workspace}/etc/xdg/menus/plasma-applications.menu";

  # Match Hyprland's XDG_MENU_PREFIX=hyprland-
  environment.etc."xdg/menus/hyprland-applications.menu".source =
    "${pkgs.kdePackages.plasma-workspace}/etc/xdg/menus/plasma-applications.menu";
}
