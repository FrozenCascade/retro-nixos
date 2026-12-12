import QtQuick
import qs
import qs.desktop

// A grid of the pictures found in WallpaperState.pictureDirs (~/Pictures). Click one to pick it.
Rectangle {
  id: chooser

  signal picked(string path)

  height: 190
  radius: Retro.corner
  color: Retro.inset
  border.width: Retro.borderWidth
  border.color: Theme.fgDim

  Text {
    x: 12
    y: 8
    text: "PICK A PICTURE FROM ~/PICTURES"
    color: Theme.fgDim
    font.family: Theme.fontMono
    font.bold: true
    font.pointSize: Theme.fontSize - 2
  }

  Text {
    anchors.centerIn: parent
    visible: WallpaperState.pictures.length === 0
    text: "NO PICTURES FOUND"
    color: Theme.fgDim
    font.family: Theme.fontMono
    font.pointSize: Theme.fontSize - 1
  }

  Flickable {
    x: 10
    y: 28
    width: parent.width - 20
    height: parent.height - 36
    clip: true
    contentWidth: width
    contentHeight: flow.implicitHeight
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: Flickable.VerticalFlick

    Flow {
      id: flow
      width: parent.width
      spacing: 6

      Repeater {
        model: WallpaperState.pictures

        delegate: Rectangle {
          required property string modelData

          width: 84
          height: 50
          radius: Retro.corner
          color: Theme.bgAlt
          border.width: 2
          border.color: tileMouse.containsMouse ? Theme.orange : Theme.fgDim
          clip: true

          Image {
            anchors.fill: parent
            anchors.margins: 2
            asynchronous: true
            sourceSize: Qt.size(168, 100)
            fillMode: Image.PreserveAspectCrop
            source: "file://" + parent.modelData
          }

          MouseArea {
            id: tileMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: chooser.picked(parent.modelData)
          }
        }
      }
    }
  }
}
