{ ... }:

# polkit: the permission prompts, and who may mount drives without being asked.
{
  security.polkit.enable = true;

  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
      if (
        (action.id == "org.freedesktop.udisks2.filesystem-mount-system" ||
         action.id == "org.freedesktop.udisks2.filesystem-mount" ||
         action.id == "org.freedesktop.udisks2.encrypted-unlock-system" ||
         action.id == "org.freedesktop.udisks2.encrypted-unlock") &&
        subject.isInGroup("wheel")
      ) {
        return polkit.Result.YES;
      }
    });
  '';

  # pkexec (a setuid wrapper) is opt-in since NixOS 26.11; btrfs-assistant starts itself through it
  security.polkit.enablePkexecWrapper = true;
}
