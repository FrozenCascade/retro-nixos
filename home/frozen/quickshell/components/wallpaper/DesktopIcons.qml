import Quickshell
import QtQuick
import qs
import qs.desktop

// The shortcuts of one monitor, laid on a grid that fills the screen (sizes, rows and saving are in DesktopStore).
// It sits inside the DESKTOP mode, over the selection box's mouse area, so empty space still starts a selection.
//   click / ctrl+click    select one / add or remove one        drag a box over empty space   select the ones inside
//   drag a selected icon  moves every selected icon together (they snap to cells)
//   double click          open                                  right click   menu (add, remove, layouts)
//   from the launcher: drag an app out of the launcher window onto the desktop
//   files and folders: drop them here from a file manager, or use ADD FILE / ADD FOLDER in the menu
Item {
  id: root

  property string monitorName: ""                // handed down by DesktopMode; only used when the window cannot tell

  // The monitor this wallpaper window is on, asked from the window itself so it can never be blank.
  readonly property string monitor: {
    const w = QsWindow.window;
    return w && w.screen && w.screen.name ? w.screen.name : monitorName;
  }

  Component.onCompleted: DesktopStore.log("icons shown on monitor '" + monitor + "' (DesktopMode passed '" + monitorName + "')")

  readonly property color accent: WallpaperState.accentColor(WallpaperState.cfg(monitor).selectColor)

  // columns, rows and cell size for this monitor right now (rows follow the screen shape and squeeze
  // together while the top bar is pinned)
  readonly property var g: DesktopStore.geomFor(monitor, width, height)

  // The list of ids only changes when icons are added or removed, so moving or resizing never rebuilds
  // the icons (they just slide to their new cell).
  readonly property string idKey: DesktopStore.idsFor(monitor).filter(id => !DesktopStore.isWidget(id)).join("|")
  readonly property string widgetKey: DesktopStore.idsFor(monitor).filter(id => DesktopStore.isWidget(id)).join("|")
  readonly property var cells: DesktopStore.resolved(monitor, g.cols, g.rows)

  // ---- selection ----
  property var sel: ({})                         // id -> true
  readonly property int selCount: Object.keys(sel).length

  function isSel(id) {
    return sel[id] === true;
  }

  function selIds() {
    return Object.keys(sel);
  }

  function setSel(ids) {
    const map = {};
    for (const id of ids)
      map[id] = true;
    sel = map;
  }

  function toggleSel(id) {
    const map = Object.assign({}, sel);
    if (map[id])
      delete map[id];
    else
      map[id] = true;
    sel = map;
  }

  // select every icon the box touches (called while the selection box is dragged)
  function selectRect(x, y, w, h) {
    const ids = [];
    for (const id in cells) {
      const rx = cellX(cells[id].col);
      const ry = cellY(cells[id].row);
      const s = spanOf(id);
      if (rx < x + w && rx + g.cw * s.w > x && ry < y + h && ry + g.ch * s.h > y)
        ids.push(id);
    }
    if (ids.slice().sort().join("|") !== selIds().sort().join("|"))
      setSel(ids);
  }

  // ---- moving the selection ----
  property bool groupDrag: false
  property real gdx: 0                           // how far the pointer has moved since the press
  property real gdy: 0

  // whole cells the group moves by, kept so that no selected icon leaves the grid
  function computeShift() {
    if (!groupDrag)
      return { dc: 0, dr: 0 };
    let minC = Infinity, maxC = -1, minR = Infinity, maxR = -1;
    for (const id of selIds()) {
      const c = cells[id];
      if (!c)
        continue;
      minC = Math.min(minC, c.col);
      maxC = Math.max(maxC, c.col + (c.w || 1) - 1);
      minR = Math.min(minR, c.row);
      maxR = Math.max(maxR, c.row + (c.h || 1) - 1);
    }
    if (maxC < 0)
      return { dc: 0, dr: 0 };
    return {
      dc: Math.max(-minC, Math.min(g.cols - 1 - maxC, Math.round(gdx / g.cw))),
      dr: Math.max(-minR, Math.min(g.rows - 1 - maxR, Math.round(gdy / g.ch)))
    };
  }

  readonly property var shiftNow: computeShift()

  function commitDrag() {
    const s = shiftNow;
    const items = selIds().filter(id => cells[id]).map(id => Object.assign({}, cells[id], { col: cells[id].col + s.dc, row: cells[id].row + s.dr }));
    groupDrag = false;
    gdx = 0;
    gdy = 0;
    if (items.length && (s.dc !== 0 || s.dr !== 0))
      DesktopStore.placeCells(monitor, items);
  }

  // an app being dragged in from the launcher, when it is over this monitor
  readonly property var incoming: DesktopStore.drag && DesktopStore.drag.monitor === monitor ? DesktopStore.drag : null
  property var dropCell: null                    // a file dragged over from a file manager

  // how many cells an item covers (widgets are bigger than one)
  function spanOf(id) {
    const c = cells[id];
    return { w: c && c.w ? c.w : 1, h: c && c.h ? c.h : 1 };
  }

  function cellX(col) {
    return DesktopStore.pad + col * g.cw;
  }

  function cellY(row) {
    return g.top + row * g.ch;
  }

  function cellAt(px, py) {
    return {
      col: Math.max(0, Math.min(g.cols - 1, Math.floor((px - DesktopStore.pad) / g.cw))),
      row: Math.max(0, Math.min(g.rows - 1, Math.floor((py - g.top) / g.ch)))
    };
  }

  function closeMenu() {
    menu.close();
  }

  function clearSelection() {
    sel = ({});
    menu.close();
  }

  // id "" is the empty desktop
  function showMenu(x, y, id) {
    menu.open(x, y, id);
  }

  function removeSelected() {
    DesktopStore.removeMany(monitor, selIds());
    sel = ({});
  }

  // files dropped from a file manager (if the compositor passes drops to the wallpaper)
  DropArea {
    anchors.fill: parent
    keys: ["text/uri-list"]
    onPositionChanged: drag => root.dropCell = root.cellAt(drag.x, drag.y)
    onExited: root.dropCell = null
    onDropped: drop => {
      const c = root.cellAt(drop.x, drop.y);
      root.dropCell = null;
      DesktopStore.addUrls(root.monitor, drop.urls, c.col, c.row);
    }
  }

  // widgets first, so icons always draw over them
  Repeater {
    model: root.widgetKey === "" ? [] : root.widgetKey.split("|")

    DesktopWidget {
      required property string modelData
      desk: root
      appId: modelData
    }
  }

  Repeater {
    model: root.idKey === "" ? [] : root.idKey.split("|")

    DesktopIcon {
      required property string modelData
      desk: root
      appId: modelData
    }
  }

  // the cells the moved icons would land on
  Repeater {
    model: root.groupDrag ? root.selIds().filter(id => root.cells[id]) : []

    Rectangle {
      required property string modelData
      x: root.cellX(root.cells[modelData].col + root.shiftNow.dc) + 3
      y: root.cellY(root.cells[modelData].row + root.shiftNow.dr) + 3
      width: root.g.cw * root.spanOf(modelData).w - 6
      height: root.g.ch * root.spanOf(modelData).h - 6
      radius: Retro.corner
      color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.12)
      border.width: 2
      border.color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.7)
    }
  }

  // the cell a launcher app or a dropped file would land on
  Rectangle {
    readonly property var cell: root.dropCell || (root.incoming && root.incoming.valid ? root.incoming : null)
    visible: cell !== null
    x: cell ? root.cellX(cell.col) + 3 : 0
    y: cell ? root.cellY(cell.row) + 3 : 0
    width: root.g.cw - 6
    height: root.g.ch - 6
    radius: Retro.corner
    color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.14)
    border.width: 2
    border.color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.8)
  }

  // the app carried over from the launcher
  Image {
    visible: root.incoming !== null
    width: root.g.ch * DesktopStore.iconRatio
    height: width
    x: root.incoming ? root.incoming.x - width / 2 : 0
    y: root.incoming ? root.incoming.y - height / 2 : 0
    sourceSize: Qt.size(width * 2, height * 2)
    opacity: 0.85
    asynchronous: true
    source: root.incoming ? DesktopStore.iconSource(root.incoming.entry) : ""
  }

  DesktopMenu {
    id: menu
    desk: root
    z: 20
  }
}
