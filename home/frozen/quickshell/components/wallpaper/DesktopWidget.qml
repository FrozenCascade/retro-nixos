import QtQuick
import qs
import qs.desktop

// A widget on the desktop grid: a retro panel that covers w x h cells and shows one of the widgets in
// widgets/ (the file comes from DesktopStore.widgetKinds). It moves, selects and saves like an icon.
// Select it and drag the square in its corner to resize; the size snaps to cells and stays inside the
// limits of its kind. The content scales with the panel, and never takes the mouse.
Item {
  id: wid

  required property var desk
  required property string appId

  readonly property var cell: desk.cells[appId]
  readonly property var kind: DesktopStore.widgetKinds[DesktopStore.kindOf(appId)]
  readonly property bool selected: desk.isSel(appId)
  readonly property bool moving: desk.groupDrag && selected

  // ---- edit here ----
  readonly property int slideMs: 140
  readonly property real panelAlpha: 0.80        // how solid the panel is
  readonly property int gap: 4                   // space between the panel and its cell edge
  readonly property int gripSize: 14

  // the span while the corner is being dragged (0 = not resizing)
  property int growW: 0
  property int growH: 0
  readonly property int spanW: growW > 0 ? growW : (cell && cell.w ? cell.w : 1)
  readonly property int spanH: growH > 0 ? growH : (cell && cell.h ? cell.h : 1)

  function limit(v, lo, hi, room) {
    return Math.max(lo, Math.min(hi, room, v));
  }

  visible: cell !== undefined && kind !== undefined
  width: spanW * desk.g.cw
  height: spanH * desk.g.ch
  x: (cell ? desk.cellX(cell.col) : 0) + (moving ? desk.gdx : 0)
  y: (cell ? desk.cellY(cell.row) : 0) + (moving ? desk.gdy : 0)
  z: moving ? 10 : 0
  opacity: moving ? 0.8 : 1

  Behavior on x {
    enabled: !wid.moving
    NumberAnimation { duration: wid.slideMs; easing.type: Easing.OutCubic }
  }
  Behavior on y {
    enabled: !wid.moving
    NumberAnimation { duration: wid.slideMs; easing.type: Easing.OutCubic }
  }

  Item {
    id: frame
    anchors.fill: parent
    anchors.margins: wid.gap

    Rectangle {
      x: Retro.shadowOffset
      y: Retro.shadowOffset
      width: parent.width
      height: parent.height
      radius: Retro.corner
      color: Retro.shadowColor
    }

    Rectangle {
      anchors.fill: parent
      radius: Retro.corner
      color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, wid.panelAlpha)
      border.width: Retro.borderWidth
      border.color: wid.selected ? wid.desk.accent : Theme.fgDim
    }

    Loader {
      id: body
      anchors.fill: parent
      anchors.margins: Retro.borderWidth
      clip: true
      enabled: false
      source: wid.kind ? "widgets/" + wid.kind.file : ""
    }

    Binding {
      target: body.item
      property: "accent"
      value: wid.desk.accent
      when: body.item !== null
    }

    Binding {
      target: body.item
      property: "variant"
      value: wid.cell && wid.cell.v ? wid.cell.v : ""
      when: body.item !== null
    }
  }

  DesktopMouse {
    desk: wid.desk
    appId: wid.appId
  }

  // the resize corner
  Rectangle {
    visible: wid.selected && !wid.moving
    width: wid.gripSize
    height: wid.gripSize
    anchors {
      right: frame.right
      bottom: frame.bottom
      margins: 5
    }
    color: wid.desk.accent
    radius: 2

    MouseArea {
      anchors.fill: parent
      anchors.margins: -6
      cursorShape: Qt.SizeFDiagCursor

      property real startX: 0
      property real startY: 0
      property int w0: 1
      property int h0: 1

      function span(p) {
        const k = wid.kind;
        wid.growW = wid.limit(w0 + Math.round((p.x - startX) / wid.desk.g.cw), k.minW, k.maxW, wid.desk.g.cols - wid.cell.col);
        wid.growH = wid.limit(h0 + Math.round((p.y - startY) / wid.desk.g.ch), k.minH, k.maxH, wid.desk.g.rows - wid.cell.row);
      }

      onPressed: mouse => {
        const p = mapToItem(wid.desk, mouse.x, mouse.y);
        startX = p.x;
        startY = p.y;
        w0 = wid.spanW;
        h0 = wid.spanH;
        wid.growW = w0;
        wid.growH = h0;
      }

      onPositionChanged: mouse => {
        if (pressed)
          span(mapToItem(wid.desk, mouse.x, mouse.y));
      }

      onReleased: {
        const w = wid.growW;
        const h = wid.growH;
        wid.growW = 0;
        wid.growH = 0;
        if (w > 0 && (w !== w0 || h !== h0))
          DesktopStore.resizeItem(wid.desk.monitor, wid.appId, w, h);
      }

      onCanceled: {
        wid.growW = 0;
        wid.growH = 0;
      }
    }
  }
}
