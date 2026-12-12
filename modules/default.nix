{ lib, ... }:

# Imports every module in system/, desktop/ and applications/ (the .nix files directly inside them), so a new
# module needs no edit anywhere: drop the file in and rebuild. Folders inside those (sddm/, keyboard/) are
# pulled in by the module that owns them.
let
  # ---- edit here ----
  # Modules that exist but are switched off. Add the path to turn one off, remove it to turn it back on.
  skip = [
    # "applications/kde-games.nix"
  ];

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
