import QtQuick

// The mouse handling every desktop item shares, icons and widgets alike (the grid logic itself is in DesktopIcons):
//   click / ctrl+click    select one / add or remove one
//   drag                  moves the whole selection (snaps to cells on release)
//   right click           the item's menu          double click   `opened`
MouseArea {
  id: hit

  required property var desk
  required property string appId

  signal opened

  readonly property bool selected: desk.isSel(appId)

  anchors.fill: parent
  hoverEnabled: true
  acceptedButtons: Qt.LeftButton | Qt.RightButton

  property real startX: 0        // the press, in desktop coordinates
  property real startY: 0
  property bool moved: false
  property bool ctrl: false

  onPressed: mouse => {
    desk.closeMenu();
    ctrl = (mouse.modifiers & Qt.ControlModifier) !== 0;
    moved = false;
    if (mouse.button === Qt.RightButton) {
      if (!selected)
        desk.setSel([appId]);
      desk.showMenu(parent.x + mouse.x, parent.y + mouse.y, appId);
      return;
    }
    if (ctrl)
      desk.toggleSel(appId);
    else if (!selected)
      desk.setSel([appId]);
    const p = mapToItem(desk, mouse.x, mouse.y);
    startX = p.x;
    startY = p.y;
  }

  onPositionChanged: mouse => {
    if (!pressed || !(pressedButtons & Qt.LeftButton) || !selected)
      return;
    const p = mapToItem(desk, mouse.x, mouse.y);
    if (!moved && Math.abs(p.x - startX) + Math.abs(p.y - startY) < 8)
      return;
    moved = true;
    desk.groupDrag = true;
    desk.gdx = p.x - startX;
    desk.gdy = p.y - startY;
  }

  onReleased: mouse => {
    if (moved)
      desk.commitDrag();
    else if (mouse.button === Qt.LeftButton && !ctrl)
      desk.setSel([appId]);               // a plain click on one of several selected items keeps only that one
  }

  onCanceled: {
    desk.groupDrag = false;
    desk.gdx = 0;
    desk.gdy = 0;
  }

  onDoubleClicked: mouse => {
    if (mouse.button === Qt.LeftButton)
      opened();
  }
}
