{ pkgs, lib, ... }:

# Mirror and control an Android phone on the laptop with scrcpy. `phone-screen` uses the phone on USB when it is
# plugged in, and otherwise the one connected over Wi-Fi (adb connect <phone-ip>:5555, once per boot of the phone).
# On the phone: Settings > Developer options > USB debugging, then plug in and tap Allow.
# With requirePassword on, Phone Screen asks for your password (or fingerprint) every time it opens, through the same
# polkit prompt as other admin actions. This only guards the Phone Screen app; `scrcpy` in a terminal is not asked.
# (QtScrcpy was tried and cannot decode the stream from the current scrcpy server, so it is not installed.)
let
  # scrcpy without its own two menu entries ("scrcpy" and "scrcpy (console)"), so only Phone Screen shows up
  scrcpy = pkgs.symlinkJoin {
    name = "scrcpy-no-menu-entries";
    paths = [ pkgs.scrcpy ];
    postBuild = "rm -rf $out/share/applications";
  };

  requirePassword = true; # false = open without asking

  args = ""; # extra scrcpy options go here, for example "--stay-awake --max-size 1280"

  # the question polkit asks (its action file is installed below)
  policy = pkgs.writeTextDir "share/polkit-1/actions/local.phone-screen.open.policy" ''
    <?xml version="1.0" encoding="UTF-8"?>
    <!DOCTYPE policyconfig PUBLIC "-//freedesktop//DTD PolicyKit Policy Configuration 1.0//EN" "http://www.freedesktop.org/standards/PolicyKit/1/policyconfig.dtd">
    <policyconfig>
      <action id="local.phone-screen.open">
        <description>Show the phone screen</description>
        <message>Authentication is required to show the phone screen</message>
        <defaults>
          <allow_any>auth_self</allow_any>
          <allow_inactive>auth_self</allow_inactive>
          <allow_active>auth_self</allow_active>
        </defaults>
      </action>
    </policyconfig>
  '';

  phoneScreen = pkgs.writeShellScriptBin "phone-screen" ''
    ${lib.optionalString requirePassword "${pkgs.polkit.bin}/bin/pkcheck --action-id local.phone-screen.open --process $$ --allow-user-interaction || exit 1"}
    scrcpy=${scrcpy}/bin/scrcpy
    $scrcpy --select-usb ${args} "$@" || $scrcpy --select-tcpip ${args} "$@" \
      || ${pkgs.libnotify}/bin/notify-send "Phone Screen" "No phone found. Plug it in, or run: adb connect <phone-ip>:5555"
  '';
in
{
  environment.systemPackages = [
    phoneScreen
    policy
    scrcpy
    pkgs.android-tools # adb
    (pkgs.makeDesktopItem {
      name = "phone-screen";
      desktopName = "Phone Screen";
      comment = "Mirror and control the Android phone";
      exec = "phone-screen";
      icon = "phone";
      categories = [ "Utility" ];
    })
  ];
}
