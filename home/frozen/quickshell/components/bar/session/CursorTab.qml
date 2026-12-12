import QtQuick
import qs
import qs.components.shared
import qs.components.bar.tools
import qs.components.bar.calendar
import qs.system

// The CURSOR tab: mouse and touchpad. Changes apply at once and are remembered (system/PointerState.qml).
// "USE SETTINGS.NIX VALUES" goes back to `pointer` in home/frozen/settings.nix.
Flickable {
  id: flick

  // ---- edit here ----
  // the quick speed buttons: a label and a pointer speed from -1.0 to 1.0
  readonly property var speedPresets: [
    { label: "SLOW", value: -0.5 },
    { label: "DEFAULT", value: 0 },
    { label: "FAST", value: 0.5 }
  ]

  // the touchpad switches: the key in PointerState.touchpad and the text next to the box
  readonly property var touchpadSwitches: [
    { key: "naturalScroll", label: "NATURAL SCROLL: CONTENT FOLLOWS FINGERS" },
    { key: "tapToClick", label: "TAP TO CLICK (2 FINGERS = RIGHT CLICK)" },
    { key: "disableWhileTyping", label: "IGNORE THE TOUCHPAD WHILE TYPING" },
    { key: "clickfinger", label: "CLICK BY FINGER COUNT, NOT POSITION" },
    { key: "dragLock", label: "DRAG LOCK: LIFT A FINGER, KEEP DRAGGING" }
  ]

  readonly property real scrollSpan: PointerState.scrollMax - PointerState.scrollMin

  // slider position (0..1) <-> scroll speed
  function scrollToUnit(s) {
    return (s - PointerState.scrollMin) / scrollSpan;
  }

  function unitToScroll(u) {
    return Math.round((PointerState.scrollMin + u * scrollSpan) / 0.05) * 0.05;
  }

  clip: true
  contentWidth: width
  contentHeight: col.implicitHeight + 8
  boundsBehavior: Flickable.StopAtBounds
  flickableDirection: Flickable.VerticalFlick

  // a slider with its value written on the right
  component SliderRow: Item {
    id: row

    property real value: 0          // 0..1
    property string text: ""
    property color fill: Theme.orange
    signal moved(real v)

    width: parent.width
    height: 24

    LineSlider {
      width: parent.width - 80
      anchors.verticalCenter: parent.verticalCenter
      value: row.value
      fill: row.fill
      onMoved: v => row.moved(v)
    }

    Text {
      anchors { right: parent.right; verticalCenter: parent.verticalCenter }
      text: row.text
      color: Theme.fg
      font.family: Theme.fontMono
      font.bold: true
      font.pointSize: Theme.fontSize - 1
    }
  }

  Column {
    id: col
    width: flick.width
    spacing: 10

    // ---- pointer speed (mouse and touchpad) ----
    SectionHead { width: parent.width; text: "POINTER SPEED" }

    SliderRow {
      value: (PointerState.sensitivity + 1) / 2
      text: (PointerState.sensitivity > 0 ? "+" : "") + PointerState.sensitivity.toFixed(2)
      onMoved: v => PointerState.setSensitivity(v * 2 - 1)
    }

    Row {
      spacing: 6

      Repeater {
        model: flick.speedPresets

        MiniButton {
          required property var modelData
          text: modelData.label
          active: Math.abs(PointerState.sensitivity - modelData.value) < 0.005
          onClicked: PointerState.setSensitivity(modelData.value)
        }
      }
    }

    CheckRow {
      label: "FLAT: THE SAME DISTANCE AT ANY HAND SPEED"
      checked: PointerState.flat
      onToggled: value => PointerState.setFlat(value)
    }

    // ---- mouse wheel ----
    SectionHead { width: parent.width; text: "MOUSE WHEEL" }

    SliderRow {
      value: flick.scrollToUnit(PointerState.scroll)
      fill: Theme.blue
      text: PointerState.scroll.toFixed(2) + "x"
      onMoved: v => PointerState.setScroll(flick.unitToScroll(v))
    }

    // ---- touchpad ----
    SectionHead { width: parent.width; text: "TOUCHPAD" }

    Repeater {
      model: flick.touchpadSwitches

      CheckRow {
        required property var modelData
        label: modelData.label
        checked: PointerState.touchpad[modelData.key] === true
        onToggled: value => PointerState.setTouchpad(modelData.key, value)
      }
    }

    Text {
      text: "TOUCHPAD SCROLL SPEED"
      color: Theme.fgDim
      font.family: Theme.fontMono
      font.bold: true
      font.pointSize: Theme.fontSize - 1
    }

    SliderRow {
      value: flick.scrollToUnit(PointerState.touchpad.scroll)
      fill: Theme.blue
      text: PointerState.touchpad.scroll.toFixed(2) + "x"
      onMoved: v => PointerState.setTouchpad("scroll", flick.unitToScroll(v))
    }

    // ---- back to the config ----
    MiniButton {
      text: "USE SETTINGS.NIX VALUES"
      enabled: PointerState.custom
      onClicked: PointerState.reset()
    }

    Text {
      width: parent.width
      wrapMode: Text.WordWrap
      text: "CHANGES APPLY AT ONCE AND ARE REMEMBERED. TO MAKE A VALUE THE DEFAULT FOR EVERY REBUILD, SET `pointer` IN SETTINGS.NIX."
      color: Theme.fgDim
      font.family: Theme.fontMono
      font.pointSize: Theme.fontSize - 2
    }
  }
}
