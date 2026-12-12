import Quickshell
import Quickshell.Io
import QtQuick

// Scrolling on the quick button changes the size of the window you are working in:
//   up = maximize        down = back to normal (also out of fullscreen)
// Put one inside the button and call handle() from the onWheel of its MouseArea:
//
//   WindowSizeWheel { id: sizer }
//   MouseArea { onWheel: wheel => sizer.handle(wheel) }
QtObject {
  id: stepper

  property real accumulated: 0
  property int wanted: 0               // 1 = maximize, -1 = restore, set by the last notch

  // waits for a full notch (touchpads send many small steps)
  function handle(wheel) {
    wheel.accepted = true;
    accumulated += wheel.angleDelta.y;
    if (Math.abs(accumulated) < 120)
      return;
    wanted = accumulated > 0 ? 1 : -1;
    accumulated = 0;
    if (!probe.running)
      probe.running = true;
  }

  function toggle(mode) {
    Quickshell.execDetached(["hyprctl", "dispatch", 'hl.dsp.window.fullscreen({ mode = "' + mode + '", action = "toggle" })']);
  }

  // the window's state is read first (0 normal, 1 maximized, 2 fullscreen), so a notch never flips it the wrong way
  property Process probe: Process {
    command: ["hyprctl", "activewindow", "-j"]
    stdout: StdioCollector {
      onStreamFinished: {
        let w = null;
        try {
          w = JSON.parse(text);
        } catch (e) {}
        if (!w || !w.address)
          return;
        const state = Number(w.fullscreen || 0);
        if (stepper.wanted > 0 && state === 0)
          stepper.toggle("maximized");
        else if (stepper.wanted < 0 && state === 1)
          stepper.toggle("maximized");
        else if (stepper.wanted < 0 && state === 2)
          stepper.toggle("fullscreen");
      }
    }
  }
}
