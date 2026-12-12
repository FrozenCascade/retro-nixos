{ ... }:

# Nix itself: flakes on, and the store kept from growing for ever.
{
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  # ---- edit here ----
  # Every week: delete system and user generations older than this, then free what nothing uses.
  # Rolling back therefore works for 14 days; the boot menu still lists at most `configurationLimit` entries.
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };

  # Every week: hard-link identical files in the store (saves space, costs a few minutes of disk once a week)
  nix.optimise.automatic = true;
}
