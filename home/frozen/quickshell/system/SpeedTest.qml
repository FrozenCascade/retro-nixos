pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs

// The speed test behind the WI-FI tab. It does nothing until start() is called (the button), and the work is done
// by lib/speedtest.py, which prints a line for every update. The panel only reads from here.
// It measures the whole internet path, so with a VPN on it measures the VPN.
Singleton {
  id: root

  // ---- settings (edit here) ----
  readonly property real seconds: 8              // how long each of download and upload runs
  readonly property real capMegabytes: 150       // each direction stops early after this much data
  readonly property string script: Quickshell.shellPath("lib/speedtest.py")   // servers and streams are set at the top of it

  property bool running: false
  property string phase: ""             // "ping", "down" or "up" while running
  property real ping: -1                // milliseconds, -1 = no result yet
  property real down: -1                // megabits per second; moves during the run, settles at the end
  property real up: -1
  property real used: 0                 // megabytes moved
  property string error: ""
  property bool finished: false         // a full run completed

  function start() {
    if (running)
      return;
    ping = down = up = -1;
    used = 0;
    error = "";
    finished = false;
    phase = "ping";
    running = true;
  }

  function stop() {
    running = false;
    phase = "";
  }

  Process {
    running: root.running
    command: [Tools.python, "-I", root.script, String(root.seconds), String(root.capMegabytes)]

    stdout: SplitParser {
      onRead: line => {
        const at = line.indexOf(" ");
        const key = at < 0 ? line : line.slice(0, at);
        const rest = at < 0 ? "" : line.slice(at + 1);
        const number = Number(rest);

        if (key === "phase") root.phase = rest;
        else if (key === "ping") root.ping = number;
        else if (key === "down" || key === "downfinal") root.down = number;
        else if (key === "up" || key === "upfinal") root.up = number;
        else if (key === "used") root.used = number;
        else if (key === "done") root.finished = true;
        else if (key === "error") root.error = rest;
      }
    }

    onExited: code => {
      if (code !== 0 && root.error === "" && root.running)
        root.error = "test stopped unexpectedly";
      root.running = false;
      root.phase = "";
    }
  }
}
