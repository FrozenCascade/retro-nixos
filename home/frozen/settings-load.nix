# Merges settings.defaults.nix with your settings.nix and checks the result, so a typo stops the
# build with a readable message instead of reaching Hyprland or Quickshell.
# Use it anywhere settings are needed:   settings = import ./settings-load.nix { inherit lib host; };
{ lib, host ? null }:
let
  # a machine can override some values: home/frozen/host-settings/<host>.nix (host = the folder name under hosts/)
  hostFile = if host == null then null else ./host-settings + "/${host}.nix";
  overrides = if hostFile != null && builtins.pathExists hostFile then import hostFile else { };
  merged = lib.recursiveUpdate (lib.recursiveUpdate (import ./settings.defaults.nix) (import ./settings.nix)) overrides;
in
assert lib.assertMsg (
  merged.workspaceCount >= 1 && merged.workspaceCount <= 10
) "settings.nix: workspaceCount must be between 1 and 10";
assert lib.assertMsg (
  merged.keyboardLayouts != [ ]
) "settings.nix: keyboardLayouts needs at least one layout";
assert lib.assertMsg (
  merged.power.lockMinutes >= 1 && merged.power.lockMinutes < merged.power.suspendMinutes
) "settings.nix: power.lockMinutes must be at least 1 and smaller than power.suspendMinutes";
assert lib.assertMsg (
  merged.bar.height > merged.bar.revealHeight
) "settings.nix: bar.height must be larger than bar.revealHeight";
assert lib.assertMsg (
  merged.pointer.sensitivity >= -1.0 && merged.pointer.sensitivity <= 1.0
) "settings.nix: pointer.sensitivity must be between -1.0 and 1.0";
assert lib.assertMsg (
  builtins.elem merged.pointer.accelProfile [
    "flat"
    "adaptive"
  ]
) "settings.nix: pointer.accelProfile must be \"flat\" or \"adaptive\"";
assert lib.assertMsg (
  merged.pointer.touchpad.scrollFactor >= 0.25 && merged.pointer.touchpad.scrollFactor <= 3.0
) "settings.nix: pointer.touchpad.scrollFactor must be between 0.25 and 3.0";
merged
