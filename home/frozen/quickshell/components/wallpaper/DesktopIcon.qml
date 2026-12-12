import QtQuick
import qs
import qs.desktop

// One shortcut. Its cell comes from the grid (desk.cells), so it slides when the grid changes (the top bar
// pinning, another monitor shape). While the selection is dragged, every selected icon follows the pointer
// and snaps to a cell on release (the work is done in DesktopIcons).
Item {
  id: icon

  required property var desk
  required property string appId

  readonly property var cell: desk.cells[appId]
  readonly property bool selected: desk.isSel(appId)
  readonly property bool moving: desk.groupDrag && selected

  // ---- edit here ----
  readonly property int slideMs: 140
  readonly property int labelHeight: 30

  visible: cell !== undefined
  width: desk.g.cw
  height: desk.g.ch
  x: (cell ? desk.cellX(cell.col) : 0) + (moving ? desk.gdx : 0)
  y: (cell ? desk.cellY(cell.row) : 0) + (moving ? desk.gdy : 0)
  z: moving ? 10 : 0
  opacity: moving ? 0.8 : 1

  Behavior on x {
    enabled: !icon.moving
    NumberAnimation { duration: icon.slideMs; easing.type: Easing.OutCubic }
  }
  Behavior on y {
    enabled: !icon.moving
    NumberAnimation { duration: icon.slideMs; easing.type: Easing.OutCubic }
  }

  // hover and selection
  Rectangle {
    anchors.fill: parent
    anchors.margins: 3
    radius: Retro.corner
    visible: icon.selected || hit.containsMouse
    color: Qt.rgba(desk.accent.r, desk.accent.g, desk.accent.b, icon.selected ? 0.22 : 0.10)
    border.width: icon.selected ? 2 : 0
    border.color: Qt.rgba(desk.accent.r, desk.accent.g, desk.accent.b, 0.9)
  }

  Image {
    id: pic
    anchors.horizontalCenter: parent.horizontalCenter
    width: Math.min(icon.height * DesktopStore.iconRatio, icon.width * 0.7)
    height: width
    y: Math.max(3, (icon.height - icon.labelHeight - height) / 2)
    sourceSize: Qt.size(width * 2, height * 2)
    fillMode: Image.PreserveAspectFit
    asynchronous: true
    smooth: true
    source: DesktopStore.iconOf(icon.appId)
  }

  Text {
    anchors {
      horizontalCenter: parent.horizontalCenter
      bottom: parent.bottom
      bottomMargin: 5
    }
    width: parent.width - 10
    height: icon.labelHeight
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignTop
    wrapMode: Text.Wrap
    maximumLineCount: 2
    elide: Text.ElideRight
    text: DesktopStore.nameOf(icon.appId)
    color: Theme.fg
    font.family: Theme.fontSans
    font.bold: true
    font.pointSize: Theme.fontSize - 1
    style: Text.Outline                   // keeps the name readable on any picture
    styleColor: Qt.rgba(0, 0, 0, 0.75)
  }

  DesktopMouse {
    id: hit
    desk: icon.desk
    appId: icon.appId
    onOpened: DesktopStore.openItem(icon.appId)
  }
}
