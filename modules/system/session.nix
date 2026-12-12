{ pkgs, ... }:

# Small services a graphical session expects: the GnuPG agent (with its passphrase dialog) and dconf.
{
  # GnuPG agent with a graphical passphrase dialog
  programs.gnupg.agent = {
    enable = true;
    pinentryPackage = pkgs.pinentry-qt;
  };

  programs.dconf.enable = true;
}
