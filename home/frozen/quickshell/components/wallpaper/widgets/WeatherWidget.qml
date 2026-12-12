import QtQuick
import qs
import qs.data

// The weather of the saved place (Weather.qml does the fetching; nothing extra is requested here).
// A small panel shows the glyph, the temperature and the sky; taller ones add the detail lines.
Item {
  id: w

  property color accent: Theme.orange              // set by DesktopWidget
  property string variant: ""

  // ---- edit here ----
  readonly property real rowRatio: 0.085           // detail line height as a part of the shorter side

  readonly property real pad: Math.max(8, Math.min(width, height) * 0.07)
  readonly property real unit: Math.min(width, height)
  readonly property real bigPx: Math.max(18, Math.min(unit * 0.30, width * 0.22))
  readonly property real smallPx: Math.max(10, Math.min(unit * 0.075, 17))

  // label and value of each detail line, most useful first
  readonly property var details: [
    ["HIGH / LOW", Weather.fmt(Weather.high) + " / " + Weather.fmt(Weather.low) + Weather.tempUnit],
    ["FEELS", Weather.fmt(Weather.feelsLike) + Weather.tempUnit],
    ["WIND", Weather.windText],
    ["HUMIDITY", Weather.humidity + "%"],
    ["RAIN TODAY", Weather.fmt(Weather.precipToday, 1) + " " + Weather.precipUnit]
  ]

  readonly property real headBottom: sky.y + sky.height
  readonly property real rowH: smallPx * 1.5
  readonly property int rowsFit: Math.max(0, Math.min(details.length, Math.floor((height - headBottom - pad) / rowH)))

  Text {
    id: place
    x: w.pad
    y: w.pad * 0.7
    width: w.width - 2 * w.pad
    elide: Text.ElideRight
    text: Weather.locationName.toUpperCase()
    color: Theme.fgDim
    font.family: Theme.fontMono
    font.bold: true
    font.pixelSize: w.smallPx
  }

  Text {
    id: glyph
    x: w.pad
    anchors.top: place.bottom
    anchors.topMargin: 2
    text: Weather.glyph
    color: w.accent
    font.family: "Weather Icons"
    font.pixelSize: w.bigPx * 1.1
  }

  Text {
    anchors.left: glyph.right
    anchors.leftMargin: w.pad
    anchors.verticalCenter: glyph.verticalCenter
    text: Weather.tempText
    color: Theme.fg
    font.family: Theme.fontMono
    font.bold: true
    font.pixelSize: w.bigPx
  }

  Text {
    id: sky
    x: w.pad
    anchors.top: glyph.bottom
    width: w.width - 2 * w.pad
    elide: Text.ElideRight
    text: Weather.description
    color: Theme.fg
    font.family: Theme.fontMono
    font.pixelSize: w.smallPx * 1.1
  }

  Column {
    x: w.pad
    y: w.headBottom + w.pad * 0.6
    width: w.width - 2 * w.pad

    Repeater {
      model: w.details.slice(0, w.rowsFit)

      Item {
        required property var modelData
        width: parent.width
        height: w.rowH

        Text {
          text: modelData[0]
          color: Theme.fgDim
          font.family: Theme.fontMono
          font.pixelSize: w.smallPx * 0.9
          anchors.verticalCenter: parent.verticalCenter
        }

        Text {
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          text: modelData[1]
          color: Theme.fg
          font.family: Theme.fontMono
          font.bold: true
          font.pixelSize: w.smallPx
        }
      }
    }
  }
}
