# Settings that differ on the desktop PC. Everything not listed here comes from ../settings.nix, then
# ../settings.defaults.nix. Which file is used is picked by the machine's name (hosts/<name>).
# Monitor names: run `hyprctl monitors` on the PC and copy them. A name that is not connected is ignored,
# and the bar then shows on whichever screen is there.
{
  externalMonitor = "DP-1"; # the main monitor: numbered workspaces and the top bar
  laptopMonitor = "HDMI-A-1"; # a second screen, if there is one (it gets the single side workspace)
}
