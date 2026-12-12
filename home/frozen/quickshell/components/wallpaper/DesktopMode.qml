import QtQuick
import qs
import qs.desktop

// DESKTOP: a clean background you can drag a selection box over, like a file manager's desktop.
// The box is see-through in the chosen theme colour and fades away when you let go.
Item {
  id: root

  property string monitorName: ""

  readonly property color accent: WallpaperState.accentColor(WallpaperState.cfg(monitorName).selectColor)

  // ---- edit here ----
  readonly property real fillAlpha: 0.22
  readonly property int fadeMs: 260

  MouseArea {
    id: area
    anchors.fill: parent
    acceptedButtons: Qt.LeftButton | Qt.RightButton

    property real startX: 0
    property real startY: 0

    onPressed: mouse => {
      icons.closeMenu();
      if (mouse.button === Qt.RightButton) {
        icons.showMenu(mouse.x, mouse.y, "");
        return;
      }
      icons.clearSelection();
      fade.stop();
      startX = mouse.x;
      startY = mouse.y;
      box.x = mouse.x;
      box.y = mouse.y;
      box.width = 0;
      box.height = 0;
      box.opacity = 1;
    }

    onPositionChanged: mouse => {
      if (!pressed || (pressedButtons & Qt.RightButton))
        return;
      const x = Math.max(0, Math.min(width, mouse.x));
      const y = Math.max(0, Math.min(height, mouse.y));
      box.x = Math.min(startX, x);
      box.y = Math.min(startY, y);
      box.width = Math.abs(x - startX);
      box.height = Math.abs(y - startY);
      icons.selectRect(box.x, box.y, box.width, box.height);
    }

    onReleased: fade.restart()
  }

  // the shortcuts (see DesktopIcons.qml); empty space still reaches the selection box above
  DesktopIcons {
    id: icons
    anchors.fill: parent
    monitorName: root.monitorName
  }

  Rectangle {
    id: box
    visible: opacity > 0.01
    opacity: 0
    radius: 2
    color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, root.fillAlpha)
    border.width: 2
    border.color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.9)
  }

  NumberAnimation {
    id: fade
    target: box
    property: "opacity"
    to: 0
    duration: root.fadeMs
    easing.type: Easing.OutQuad
  }
}
