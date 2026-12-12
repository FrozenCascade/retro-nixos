{ pkgs, ... }:

# Gleba (fantasy world simulator by Calandiel, https://calandiel.itch.io/gleba). It is an itch.io download and not in
# nixpkgs, so this runs the program from its own folder, like gprojector.nix does. Unpack the Linux download into `dir`:
#   mkdir -p ~/Applications/Gleba && tar -xf ~/Downloads/<the linux file> -C ~/Applications/Gleba   (or unzip -d)
# The build is a ready-made Linux binary, which NixOS cannot run directly, so it goes through steam-run.
# The launcher picks the first executable file in `dir` whose name starts with `exe`; update the folder
# (and re-download) the same way for new versions.
let
  dir = "$HOME/Applications/Gleba"; # change this if you keep the folder elsewhere
  exe = "Gleba"; # start of the binary's file name

  launcher = pkgs.writeShellScriptBin "gleba" ''
    bin=$(${pkgs.findutils}/bin/find "${dir}" -maxdepth 3 -type f -executable -iname '${exe}*' ! -name '*.so*' 2>/dev/null | ${pkgs.coreutils}/bin/head -n 1)
    if [ -z "$bin" ]; then
      ${pkgs.libnotify}/bin/notify-send "Gleba" "Unpack the Linux download into ${dir}"
      exit 1
    fi
    cd "$(dirname "$bin")"
    exec ${pkgs.steam-run}/bin/steam-run "$bin" "$@"
  '';
in
{
  environment.systemPackages = [
    launcher
    (pkgs.makeDesktopItem {
      name = "gleba";
      desktopName = "Gleba";
      comment = "Fantasy world simulator";
      exec = "gleba";
      icon = "google-earth";
      categories = [ "Game" ];
    })
  ];
}
