{ ... }:

# The FUSE helper (fusermount3 and /etc/fuse.conf). Since NixOS 26.11 it is opt-in, and modules that need it
# (gvfs, flatpak, ...) switch it on themselves. sshfs (Phones tab, "OPEN FILES") and ifuse (iphone-backup)
# are plain packages here, so this keeps it on for them.
{
  programs.fuse.enable = true;
}
