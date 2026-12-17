{ host, ... }:
# Home Manager for every machine: the user's home (home/frozen), and the machine's name. The home modules read
# `host` (the folder name under hosts/) to pick per-machine settings: home/frozen/host-settings/<host>.nix.
{
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "bak";
    extraSpecialArgs = { inherit host; };
    users.frozen = import ../../home/frozen;
  };
}
