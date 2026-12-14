import QtQuick
import qs
import qs.components.shared
import qs.components.bar.calendar
import qs.system

// The small speed test at the bottom of the WI-FI tab: START, then ping, download and upload one after another.
// Leaving the tab stops a test that is still running, so it never keeps using data in the background.
Item {
  id: panel

  // ---- edit here ----
  readonly property string note: "USES ABOUT 100 MB OF DATA, MEASURES YOUR WHOLE INTERNET LINK"

  height: head.height + 6 + box.height + 6 + status.height

  onVisibleChanged: {
    if (!visible)
      SpeedTest.stop();
  }

  // 12.3 for small values, 123 for large ones, -- when there is nothing yet
  function fmt(v) {
    return v < 0 ? "--" : (v >= 100 ? String(Math.round(v)) : v.toFixed(1));
  }

  // one figure: a label over a big number with its unit
  component Stat: Item {
    id: stat

    property string label: ""
    property string unit: ""
    property string value: "--"
    property bool live: false           // being measured right now

    Text {
      id: caption
      anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 6 }
      text: stat.label
      color: Theme.fgDim
      font.family: Theme.fontMono
      font.bold: true
      font.pointSize: Theme.fontSize - 2
    }

    Row {
      anchors { horizontalCenter: parent.horizontalCenter; top: caption.bottom; topMargin: 2 }
      spacing: 4

      Text {
        id: number
        text: stat.value
        color: stat.live ? Theme.orange : Theme.fg
        font.family: Theme.fontMono
        font.bold: true
        font.pointSize: Theme.fontSize + 6
      }

      Text {
        anchors.baseline: number.baseline
        text: stat.unit
        color: Theme.fgDim
        font.family: Theme.fontMono
        font.pointSize: Theme.fontSize - 2
      }
    }
  }

  Item {
    id: head
    width: parent.width
    height: 26

    SectionHead {
      anchors.verticalCenter: parent.verticalCenter
      width: parent.width - startButton.width - 10
      text: "SPEED TEST"
    }

    MiniButton {
      id: startButton
      anchors { right: parent.right; verticalCenter: parent.verticalCenter }
      text: SpeedTest.running ? "STOP" : (SpeedTest.finished || SpeedTest.error !== "" ? "AGAIN" : "START")
      onClicked: SpeedTest.running ? SpeedTest.stop() : SpeedTest.start()
    }
  }

  Rectangle {
    id: box
    anchors { top: head.bottom; topMargin: 6; left: parent.left; right: parent.right }
    height: 56
    radius: Retro.corner
    color: Retro.inset
    border.width: Retro.borderWidth
    border.color: SpeedTest.running ? Theme.blue : Theme.fgDim

    Row {
      anchors.fill: parent

      Stat {
        width: parent.width / 3
        height: parent.height
        label: "PING"
        unit: "ms"
        value: panel.fmt(SpeedTest.ping)
        live: SpeedTest.phase === "ping"
      }

      Stat {
        width: parent.width / 3
        height: parent.height
        label: "DOWNLOAD"
        unit: "Mbit/s"
        value: panel.fmt(SpeedTest.down)
        live: SpeedTest.phase === "down"
      }

      Stat {
        width: parent.width / 3
        height: parent.height
        label: "UPLOAD"
        unit: "Mbit/s"
        value: panel.fmt(SpeedTest.up)
        live: SpeedTest.phase === "up"
      }
    }
  }

  Text {
    id: status
    anchors { top: box.bottom; topMargin: 6; left: parent.left; right: parent.right }
    elide: Text.ElideRight
    text: SpeedTest.error !== "" ? "FAILED: " + SpeedTest.error.toUpperCase()
        : SpeedTest.running ? "TESTING " + ({ ping: "PING", down: "DOWNLOAD", up: "UPLOAD" })[SpeedTest.phase]
        : SpeedTest.finished ? "DONE, " + Math.round(SpeedTest.used) + " MB USED"
        : panel.note
    color: SpeedTest.error !== "" ? Theme.red : Theme.fgDim
    font.family: Theme.fontMono
    font.bold: true
    font.pointSize: Theme.fontSize - 2
  }
}
