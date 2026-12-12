pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick
import qs

// Mouse and touchpad settings, changed from the CURSOR tab of the Session window.
//   - The starting values and the "reset" values are `pointer` in home/frozen/settings.nix.
//   - A change is applied to Hyprland at once (hyprctl eval) and remembered in pointer.json (Quickshell's state folder).
//   - Hyprland puts the values from the config back whenever it reloads its config, so they are applied again then.
// Until the tab changes something, nothing here touches Hyprland: the config's own values are in effect.
Singleton {
  id: root

  // ---- settings (edit here) ----
  readonly property real scrollMin: 0.25        // the slowest scroll the sliders offer (mouse wheel and touchpad)
  readonly property real scrollMax: 3.0         // the fastest

  // each touchpad value and the name Hyprland knows it by (input.touchpad). To add one: a line here,
  // its default in baseTouchpad below, and a row in CursorTab.qml
  readonly property var touchpadKeys: ({
    naturalScroll: "natural_scroll",
    tapToClick: "tap_to_click",
    disableWhileTyping: "disable_while_typing",
    clickfinger: "clickfinger_behavior",
    dragLock: "drag_lock",
    scroll: "scroll_factor"
  })

  // ---- what settings.nix says ----
  // a missing or zero scroll value would stop scrolling, so those become 1.0
  function safeScroll(v) {
    return v > 0 ? clamp(v, scrollMin, scrollMax) : 1.0;
  }

  readonly property real baseScroll: safeScroll(Settings.pointerScrollFactor)
  readonly property var baseTouchpad: ({
    naturalScroll: Settings.touchpadNaturalScroll,
    tapToClick: Settings.touchpadTapToClick,
    disableWhileTyping: Settings.touchpadDisableWhileTyping,
    clickfinger: Settings.touchpadClickfinger,
    dragLock: Settings.touchpadDragLock,
    scroll: safeScroll(Settings.touchpadScrollFactor)
  })

  // ---- current values ----
  property real sensitivity: Settings.pointerSensitivity     // -1.0 slowest ... 1.0 fastest, mouse and touchpad
  property bool flat: Settings.pointerFlat                   // true = flat acceleration profile, false = adaptive
  property real scroll: baseScroll                           // mouse wheel speed, 1.0 = normal
  property var touchpad: baseTouchpad                        // keys as in touchpadKeys
  property bool custom: false                                // the tab changed something (otherwise settings.nix rules)

  // called once from shell.qml: touching the singleton at start-up loads the remembered values
  function start() {
    return custom;
  }

  function clamp(x, lo, hi) {
    return Math.max(lo, Math.min(hi, x));
  }

  function touch() {
    custom = true;
    applySoon.restart();
    saveSoon.restart();
  }

  function setSensitivity(v) {
    sensitivity = Math.round(clamp(v, -1, 1) * 100) / 100;
    touch();
  }

  function setFlat(on) {
    flat = on;
    touch();
  }

  function setScroll(v) {
    scroll = Math.round(clamp(v, scrollMin, scrollMax) * 100) / 100;
    touch();
  }

  // a touchpad switch (true/false) or its scroll speed (a number)
  function setTouchpad(key, v) {
    const value = typeof v === "number" ? Math.round(clamp(v, scrollMin, scrollMax) * 100) / 100 : v;
    touchpad = Object.assign({}, touchpad, { [key]: value });
    touch();
  }

  // back to what settings.nix says
  function reset() {
    sensitivity = Settings.pointerSensitivity;
    flat = Settings.pointerFlat;
    scroll = baseScroll;
    touchpad = baseTouchpad;
    custom = false;
    applySoon.restart();
    saveSoon.restart();
  }

  function luaValue(v) {
    return typeof v === "boolean" ? String(v) : Number(v).toFixed(2);
  }

  // One hyprctl call. The touchpad values go in one pcall each, so a name Hyprland does not know
  // (see touchpadKeys) only loses its own switch.
  function apply() {
    const parts = ['hl.config({ input = { sensitivity = ' + sensitivity.toFixed(2)
      + ', accel_profile = "' + (flat ? "flat" : "adaptive")
      + '", scroll_factor = ' + clamp(scroll, scrollMin, scrollMax).toFixed(2) + ' } })'];
    for (const k of Object.keys(touchpadKeys))
      parts.push('pcall(hl.config, { input = { touchpad = { ["' + touchpadKeys[k] + '"] = ' + luaValue(touchpad[k]) + ' } } })');
    Quickshell.execDetached(["hyprctl", "eval", parts.join("; ")]);
  }

  // a slider drag sends many changes: apply and save once it settles
  Timer {
    id: applySoon
    interval: 120
    onTriggered: root.apply()
  }

  Timer {
    id: saveSoon
    interval: 500
    onTriggered: prefs.setText(JSON.stringify({
      custom: root.custom, sensitivity: root.sensitivity, flat: root.flat, scroll: root.scroll, touchpad: root.touchpad
    }))
  }

  FileView {
    id: prefs
    path: Quickshell.statePath("pointer.json")
    printErrors: false                  // no file yet is normal
    onLoaded: {
      try {
        const d = JSON.parse(prefs.text());
        if (d.custom !== true)
          return;
        root.sensitivity = root.clamp(+d.sensitivity || 0, -1, 1);
        root.flat = d.flat === true;
        root.scroll = root.safeScroll(+d.scroll);
        // only known keys, each of the type it has in settings.nix
        const saved = d.touchpad || {};
        const next = Object.assign({}, root.baseTouchpad);
        for (const k of Object.keys(next)) {
          if (typeof next[k] === "boolean" && typeof saved[k] === "boolean")
            next[k] = saved[k];
          else if (typeof next[k] === "number" && typeof saved[k] === "number")
            next[k] = root.safeScroll(saved[k]);
        }
        root.touchpad = next;
        root.custom = true;
        applySoon.restart();
      } catch (e) {}
    }
  }

  // a config reload resets the pointer to the config's values
  Connections {
    target: Hyprland

    function onRawEvent(event) {
      if (event.name === "configreloaded" && root.custom)
        applySoon.restart();
    }
  }
}
