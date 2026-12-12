{ lib, ... }:

# Settings that are about you rather than this one machine: language, a few basic programs, unfree packages.
# Machine-specific things (host name, time zone, boot) stay in hosts/<host>/default.nix.
let
  locale = "en_US.UTF-8"; # ---- edit here: one place for the language and every regional format ----
in
{
  i18n.defaultLocale = locale;
  i18n.extraLocaleSettings = lib.genAttrs [
    "LC_ADDRESS"
    "LC_IDENTIFICATION"
    "LC_MEASUREMENT"
    "LC_MONETARY"
    "LC_NAME"
    "LC_NUMERIC"
    "LC_PAPER"
    "LC_TELEPHONE"
    "LC_TIME"
  ] (_: locale);

  programs.firefox.enable = true;
  programs.git.enable = true;

  # Steam, Vivaldi and others are unfree
  nixpkgs.config.allowUnfree = true;
}
