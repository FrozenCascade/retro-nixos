{ pkgs, ... }:

# iPhone photo backup over USB. Plug the phone in, unlock it, tap Trust, then run `iphone-backup`.
# It mounts the phone's camera folder read-only, copies new photos with rsync (already-copied files are
# skipped, so it is safe to rerun) and unmounts again. First time only: `idevicepair pair`.
let
  dest = "$HOME/Pictures/iphone-backup"; # where the photos go, change this if you like
  mnt = "$HOME/.cache/iphone-mount"; # temporary mount point

  backup = pkgs.writeShellScriptBin "iphone-backup" ''
    set -eu
    ${pkgs.coreutils}/bin/mkdir -p "${dest}" "${mnt}"
    ${pkgs.libimobiledevice}/bin/idevicepair validate >/dev/null 2>&1 || ${pkgs.libimobiledevice}/bin/idevicepair pair
    ${pkgs.ifuse}/bin/ifuse "${mnt}"
    trap '/run/wrappers/bin/fusermount3 -u "${mnt}"' EXIT          # always unmount, even if the copy fails
    ${pkgs.rsync}/bin/rsync -av --progress "${mnt}/DCIM/" "${dest}/"
    echo "Done: ${dest}"
  '';
in
{
  services.usbmuxd.enable = true; # talks to the phone over USB

  environment.systemPackages = [
    backup
    pkgs.libimobiledevice # idevicepair, ideviceinfo
    pkgs.ifuse
    pkgs.libheif # heif-convert photo.heic photo.jpg
  ];
}
