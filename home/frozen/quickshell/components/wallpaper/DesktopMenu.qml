import Quickshell
import QtQuick
import qs
import qs.desktop

// The right-click menu of the desktop: a small box drawn inside the wallpaper window.
//   on an icon:       OPEN, REMOVE (everything selected)
//   on empty space:   ADD APP (opens the launcher; the app you click goes on this cell), ADD FILE, ADD FOLDER, ADD TRASH,
//                     SAVE LAYOUT (asks for a name; an existing name is overwritten), LAYOUTS
//   LAYOUTS:          click a name to load it on this monitor; UPD saves the current icons over it, DEL deletes it
Rectangle {
  id: menu

  required property var desk

  property real atX: 0
  property real atY: 0
  property string forId: ""
  property string page: "main"

  // ---- edit here ----
  readonly property int rowHeight: 26
  readonly property int menuWidth: 220

  readonly property var layouts: DesktopStore.layoutNames()

  // { label, act, arg }: one row each
  readonly property var rows: {
    if (page === "layouts")
      return layouts.map(n => ({ label: n, act: "load", arg: n })).concat([{ label: "< BACK", act: "back", arg: "" }]);
    const back = { label: "< BACK", act: "back", arg: "" };
    if (page === "widgets")
      return Object.keys(DesktopStore.widgetKinds).map(k => ({ label: DesktopStore.widgetKinds[k].name, act: "widget", arg: k })).concat([back]);
    if (page === "logos")
      return DesktopStore.logoNames.map(n => ({ label: n.toUpperCase(), act: "logo", arg: "logo:" + n })).concat([{ label: "FILE...", act: "imagefile", arg: "" }, back]);
    if (forId !== "") {
      const remove = { label: desk.selCount > 1 ? "REMOVE " + desk.selCount : "REMOVE", act: "remove", arg: "" };
      if (DesktopStore.isWidget(forId))
        return DesktopStore.kindOf(forId) === "image" ? [{ label: "LOGO >", act: "logos", arg: "" }, remove] : [remove];
      return [{ label: "OPEN", act: "open", arg: "" }, remove];
    }
    const list = [
      { label: "ADD APP...", act: "add", arg: "" },
      { label: "ADD FILE...", act: "addfile", arg: "" },
      { label: "ADD FOLDER...", act: "addfolder", arg: "" },
      { label: "ADD TRASH", act: "addtrash", arg: "" },
      { label: "ADD WIDGET >", act: "widgets", arg: "" },
      { label: "SAVE LAYOUT...", act: "savelayout", arg: "" }
    ];
    if (layouts.length > 0)
      list.push({ label: "LAYOUTS >", act: "layouts", arg: "" });
    return list;
  }

  visible: false
  width: menuWidth
  height: rows.length * rowHeight + 4
  color: Theme.bg
  border.width: Retro.borderWidth
  border.color: Theme.fgDim
  radius: Retro.corner

  // dark offset like the other retro boxes
  Rectangle {
    z: -1
    x: Retro.shadowOffset
    y: Retro.shadowOffset
    width: parent.width
    height: parent.height
    radius: Retro.corner
    color: Retro.shadowColor
  }

  function open(x, y, id) {
    DesktopStore.scanLogos();
    forId = id;
    page = "main";
    atX = x;
    atY = y;
    place();
    visible = true;
  }

  // keep the box on the screen
  function place() {
    menu.x = Math.max(4, Math.min(desk.width - menuWidth - 8, atX));
    menu.y = Math.max(4, Math.min(desk.height - height - 8, atY));
  }

  onHeightChanged: if (visible)
    place()

  function close() {
    visible = false;
  }

  function run(act, arg) {
    const where = desk.cellAt(atX, atY);
    const name = desk.monitor;
    if (act === "widgets" || act === "logos") {
      page = act;
      return;
    }
    if (act === "widget") {
      close();
      DesktopStore.addWidget(name, arg, where.col, where.row);
      return;
    }
    if (act === "logo") {
      DesktopStore.setVariant(name, forId, arg);
      close();
      return;
    }
    if (act === "imagefile") {
      close();
      DesktopStore.pickImage(name, forId);
      return;
    }
    if (act === "layouts") {
      page = "layouts";
      return;
    }
    if (act === "back") {
      page = "main";
      return;
    }
    if (act === "load") {
      DesktopStore.loadLayout(arg, name);
      close();
      return;
    }
    if (act === "update") {
      DesktopStore.saveLayout(arg, name);
      close();
      return;
    }
    if (act === "delete") {
      DesktopStore.deleteLayout(arg);
      if (DesktopStore.layoutNames().length === 0)
        page = "main";
      return;
    }
    close();
    if (act === "add")
      DesktopStore.startPick(name, where.col, where.row);
    else if (act === "addfile")
      DesktopStore.pickFiles(name, where.col, where.row);
    else if (act === "addfolder")
      DesktopStore.pickFolder(name, where.col, where.row);
    else if (act === "addtrash")
      DesktopStore.place(name, "special:trash", where.col, where.row);
    else if (act === "savelayout")
      DesktopStore.askLayoutName(name);
    else if (act === "remove")
      desk.removeSelected();
    else if (act === "open")
      DesktopStore.openItem(forId);
  }

  Column {
    anchors {
      fill: parent
      margins: 2
    }

    Repeater {
      model: menu.rows

      Rectangle {
        id: row
        required property var modelData
        readonly property bool isLayout: modelData.act === "load"

        width: parent.width
        height: menu.rowHeight
        color: rowHit.containsMouse ? Theme.bgSel : "transparent"

        Text {
          anchors {
            left: parent.left
            leftMargin: 10
            right: chips.left
            rightMargin: 6
            verticalCenter: parent.verticalCenter
          }
          elide: Text.ElideRight
          text: row.modelData.label
          color: Theme.fg
          font.family: Theme.fontMono
          font.bold: true
          font.pointSize: Theme.fontSize - 1
        }

        MouseArea {
          id: rowHit
          anchors.fill: parent
          hoverEnabled: true
          onClicked: menu.run(row.modelData.act, row.modelData.arg)
        }

        // layout rows: save over it, delete it
        Row {
          id: chips
          visible: row.isLayout
          anchors {
            right: parent.right
            rightMargin: 6
            verticalCenter: parent.verticalCenter
          }
          spacing: 8

          Repeater {
            model: row.isLayout ? [{ t: "UPD", act: "update", c: Theme.green }, { t: "DEL", act: "delete", c: Theme.red }] : []

            Text {
              required property var modelData
              text: modelData.t
              color: chipHit.containsMouse ? Theme.fg : modelData.c
              font.family: Theme.fontMono
              font.bold: true
              font.pointSize: Theme.fontSize - 2

              MouseArea {
                id: chipHit
                anchors {
                  fill: parent
                  margins: -4
                }
                hoverEnabled: true
                onClicked: menu.run(parent.modelData.act, row.modelData.arg)
              }
            }
          }
        }
      }
    }
  }
}
