{ lib, host, ... }:

# Imports every module in system/, desktop/ and applications/ (the .nix files directly inside them), so a new
# module needs no edit anywhere: drop the file in and rebuild. Folders inside those (sddm/, keyboard/) are
# pulled in by the module that owns them.
let
  # ---- edit here ----
  # Modules that exist but are switched off. Add the path to turn one off, remove it to turn it back on.
  skip = [
    # "applications/kde-games.nix"
  ] ++ (hostSkip.${host} or [ ]);
  # Modules a machine does not take, by host name (the folder name under hosts/)
  hostSkip = {
    desktop = [
      "system/fingerprint.nix" # no reader on the desktop
      "system/secure-boot.nix" # no Secure Boot on the desktop (Lanzaboote would need its own keys)
    ];
  };

  inFolder =
    dir:
    let
      files = lib.filterAttrs (name: kind: kind == "regular" && lib.hasSuffix ".nix" name) (
        builtins.readDir (./. + "/${dir}")
      );
    in
    map (name: ./. + "/${dir}/${name}") (
      lib.filter (name: !(lib.elem "${dir}/${name}" skip)) (lib.attrNames files)
    );
in
{
  imports = lib.concatMap inFolder [
    "system"
    "desktop"
    "applications"
  ];
}
