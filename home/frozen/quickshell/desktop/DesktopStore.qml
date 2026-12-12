pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs

// Shortcuts on the desktop, for the DESKTOP wallpaper mode (components/wallpaper/DesktopIcons.qml).
//
// What is saved, per monitor name: a list of { id, col, row }, what it is and the grid cell it sits on.
// An id is an app's desktop entry id ("firefox"), or "file:/full/path" or "dir:/full/path" for a file or
// folder, or "special:trash" for the trash. Names and icons are looked up when shown, so they always match
// the app or file. Folders look like they do in Dolphin: the home and the usual folders (Downloads, Pictures ...)
// have their own icon, and a folder given another icon or colour in Dolphin keeps it (that lives in its .directory file).
// Each monitor has its own list. Saved LAYOUTS are named copies of one monitor's list that can be loaded
// onto any monitor.
//
// The grid always fills the screen: the number of rows depends on the screen shape (see below) and the rows
// share whatever height is left under the top bar, so they squeeze together when the bar is pinned.
// When a layout asks for a cell the screen does not have, the icon is SHOWN in the nearest free cell and
// its saved cell is left alone, so it goes back when the room comes back.
Singleton {
  id: root

  // ================= edit here =================
  readonly property int rowsWide: 10       // rows on a wide screen (16:9)
  readonly property int rowsTall: 12       // rows on a taller screen (16:10)
  readonly property real wideAspect: 1.65  // width / height at or above this counts as wide
  readonly property int cellTarget: 100    // wanted cell width in pixels (the columns are the screen width / this)
  readonly property int pad: 16            // gap between the grid and the screen edge
  readonly property real iconRatio: 0.58   // icon size as a part of the cell height
  readonly property int dragPollMs: 50     // how often the pointer is read while dragging from the launcher
  readonly property bool debug: true       // logs to `qs log` (look for [desktop]); set false when all works

  // file icons by extension (icon theme names). Pictures show themselves, anything else gets the last one.
  readonly property var pictureExt: ["png", "jpg", "jpeg", "webp", "gif", "bmp", "svg", "avif"]
  readonly property var fileIcons: ({
    "pdf": "application-pdf",
    "txt": "text-x-generic", "md": "text-x-generic", "log": "text-x-generic", "conf": "text-x-generic",
    "nix": "text-x-script", "sh": "text-x-script", "py": "text-x-script", "lua": "text-x-script", "js": "text-x-script", "qml": "text-x-script",
    "zip": "package-x-generic", "tar": "package-x-generic", "gz": "package-x-generic", "xz": "package-x-generic", "7z": "package-x-generic", "rar": "package-x-generic",
    "mp3": "audio-x-generic", "flac": "audio-x-generic", "ogg": "audio-x-generic", "wav": "audio-x-generic", "m4a": "audio-x-generic", "opus": "audio-x-generic",
    "mp4": "video-x-generic", "mkv": "video-x-generic", "webm": "video-x-generic", "mov": "video-x-generic", "avi": "video-x-generic",
    "doc": "x-office-document", "docx": "x-office-document", "odt": "x-office-document",
    "xls": "x-office-spreadsheet", "xlsx": "x-office-spreadsheet", "ods": "x-office-spreadsheet", "csv": "x-office-spreadsheet",
    "ppt": "x-office-presentation", "pptx": "x-office-presentation", "odp": "x-office-presentation",
    "iso": "application-x-cd-image", "img": "application-x-cd-image"
  })

  // the usual folders by their name in ~/.config/user-dirs.dirs, and the icon each one gets
  readonly property var xdgIcons: ({
    "DESKTOP": "user-desktop",
    "DOWNLOAD": "folder-download",
    "DOCUMENTS": "folder-documents",
    "MUSIC": "folder-music",
    "PICTURES": "folder-pictures",
    "VIDEOS": "folder-videos",
    "TEMPLATES": "folder-templates",
    "PUBLICSHARE": "folder-publicshare"
  })

  function log(text) {
    if (debug)
      console.log("[desktop] " + text);
  }

  // ================= room the top bar takes =================
  property var reserve: ({})               // monitor name -> pixels

  function setReserve(name, px) {
    if (reserve[name] === px)
      return;
    const copy = Object.assign({}, reserve);
    copy[name] = px;
    reserve = copy;
    log("top bar on '" + name + "' takes " + px + " px");
  }

  function reserveOf(name) {
    return reserve[name] || 0;
  }

  // ================= grid =================
  // columns, rows, and the size of one cell for a monitor of this size (cw x ch), and where the grid starts
  function geomFor(name, width, height) {
    const w = Math.max(1, width);
    const h = Math.max(1, height);
    const cols = Math.max(1, Math.round((w - 2 * pad) / cellTarget));
    const rows = (w / h >= wideAspect) ? rowsWide : rowsTall;
    const top = reserveOf(name) + pad;
    return { cols: cols, rows: rows, cw: (w - 2 * pad) / cols, ch: Math.max(1, (h - top - pad) / rows), top: top };
  }

  function screenNamed(name) {
    return Array.from(Quickshell.screens).find(s => s.name === name) || null;
  }

  function geom(name) {
    const s = screenNamed(name);
    return geomFor(name, s ? s.width : 1, s ? s.height : 1);
  }

  // ================= saved icons and layouts =================
  FileView {
    id: file
    path: Quickshell.statePath("desktop-icons.json")
    watchChanges: true
    onFileChanged: reload()
    onAdapterUpdated: writeAdapter()
    onLoadFailed: error => {
      if (error === FileViewError.FileNotFound)
        writeAdapter();
    }

    JsonAdapter {
      id: db
      property string icons: "{}"          // { "HDMI-A-1": [ { id, col, row } ], ... }
      property string layouts: "{}"        // { "My layout": [ { id, col, row } ], ... }
    }
  }

  function parse(text) {
    try {
      return JSON.parse(text);
    } catch (e) {
      return {};
    }
  }

  function stored(name) {
    return parse(db.icons)[name] || [];
  }

  function save(name, list) {
    const all = parse(db.icons);
    all[name] = list;
    db.icons = JSON.stringify(all);
  }

  function layoutNames() {
    return Object.keys(parse(db.layouts)).sort((a, b) => a.localeCompare(b));
  }

  // what the monitor shows right now, as a list
  function shownList(name) {
    const g = geom(name);
    return fit(stored(name).filter(it => exists(it.id)), g.cols, g.rows);
  }

  function saveLayout(layoutName, monitor) {
    const all = parse(db.layouts);
    all[layoutName] = shownList(monitor);
    db.layouts = JSON.stringify(all);
    log("layout saved: " + layoutName + " (" + all[layoutName].length + " icons)");
  }

  function loadLayout(layoutName, monitor) {
    const list = parse(db.layouts)[layoutName];
    if (list)
      save(monitor, list);
  }

  function deleteLayout(layoutName) {
    const all = parse(db.layouts);
    delete all[layoutName];
    db.layouts = JSON.stringify(all);
  }

  // asks for a name with KDE's dialog, then saves (the same name overwrites that layout)
  Process {
    id: namer
    property string monitor: ""
    stdout: StdioCollector {
      onStreamFinished: {
        const n = text.trim();
        if (n !== "")
          root.saveLayout(n, namer.monitor);
      }
    }
  }

  function askLayoutName(monitor) {
    if (namer.running)
      return;
    namer.monitor = monitor;
    namer.command = [Tools.kdialog, "--title", "Save layout", "--inputbox", "Name for this layout (an existing name is overwritten):", "Layout " + (layoutNames().length + 1)];
    namer.running = true;
  }

  // ================= what an id is =================
  // an installed app by its desktop entry id (null when it is gone)
  function entryFor(id) {
    const all = DesktopEntries.applications.values;
    for (let i = 0; i < all.length; i++)
      if (all[i].id === id)
        return all[i];
    return null;
  }

  // same icon rules as the launcher list
  function iconSource(entry) {
    const ic = entry ? (entry.icon || "") : "";
    if (ic.startsWith("/"))
      return "file://" + ic;
    return Quickshell.iconPath(ic, true) || Quickshell.iconPath("application-x-executable");
  }

  function isPath(id) {
    return id.startsWith("file:") || id.startsWith("dir:");
  }

  function pathOf(id) {
    return id.slice(id.indexOf(":") + 1);
  }

  function exists(id) {
    if (isWidget(id))
      return widgetKinds[kindOf(id)] !== undefined;
    return isPath(id) || id === "special:trash" || entryFor(id) !== null;
  }

  function nameOf(id) {
    if (isWidget(id))
      return (widgetKinds[kindOf(id)] || {}).name || "";
    if (id === "special:trash")
      return "Trash";
    if (!isPath(id)) {
      const e = entryFor(id);
      return e ? e.name : "";
    }
    const parts = pathOf(id).split("/").filter(x => x !== "");
    return parts.length ? parts[parts.length - 1] : "/";
  }

  // first icon of the list the theme has (a name from the theme, or a picture file)
  function firstIcon(names) {
    for (const n of names) {
      if (!n)
        continue;
      if (n.startsWith("/"))
        return "file://" + n;
      const found = Quickshell.iconPath(n, true);
      if (found)
        return found;
    }
    return "";
  }

  function folderIcon(path) {
    const p = path.length > 1 ? path.replace(/\/+$/, "") : path;
    const names = [dirInfo.custom[p]];
    if (p === dirInfo.home)
      names.push("user-home");
    if (dirInfo.xdg[p])
      names.push(dirInfo.xdg[p]);
    names.push("folder", "inode-directory");
    return firstIcon(names);
  }

  function iconOf(id) {
    if (id === "special:trash")
      return firstIcon([dirInfo.trashFull ? "user-trash-full" : "user-trash", "user-trash"]);
    if (!isPath(id))
      return iconSource(entryFor(id));
    const path = pathOf(id);
    if (id.startsWith("dir:"))
      return folderIcon(path);
    const ext = path.split(".").pop().toLowerCase();
    if (pictureExt.indexOf(ext) >= 0)
      return "file://" + path.split("/").map(encodeURIComponent).join("/");
    return Quickshell.iconPath(fileIcons[ext] || "text-x-generic", true) || Quickshell.iconPath("text-x-generic");
  }

  function openItem(id) {
    if (id === "special:trash") {
      Quickshell.execDetached(["xdg-open", "trash:/"]);
      return;
    }
    if (isPath(id)) {
      Quickshell.execDetached(["xdg-open", pathOf(id)]);
      return;
    }
    const e = entryFor(id);
    if (e)
      e.execute();
  }

  // ---- how folders look: read from the disk, only when the saved icons change ----
  property var dirInfo: ({ custom: {}, xdg: {}, home: "", trashFull: false })

  // every folder saved on any monitor, one per line
  readonly property string dirKey: {
    const all = parse(db.icons);
    const seen = {};
    for (const monitor in all)
      for (const it of all[monitor])
        if (it.id.startsWith("dir:"))
          seen[pathOf(it.id)] = true;
    return Object.keys(seen).sort().join("\n");
  }

  readonly property bool hasTrash: Object.keys(parse(db.icons)).some(m => parse(db.icons)[m].some(it => it.id === "special:trash"))

  onDirKeyChanged: scanSoon.restart()
  onHasTrashChanged: scanSoon.restart()

  Timer {
    id: scanSoon
    interval: 300
    onTriggered: root.scan()
  }

  // while the trash is on the desktop its icon follows whether it is empty
  Timer {
    interval: 20000
    repeat: true
    running: root.hasTrash
    onTriggered: root.scan()
  }

  // prints  d<TAB>path<TAB>Icon  for each folder's .directory file, x<TAB>NAME<TAB>path for the usual folders
  // (from ~/.config/user-dirs.dirs when it exists, else the standard names under the home folder),
  // h<TAB>home and t<TAB>full|empty for the trash
  Process {
    id: scanner
    stdout: StdioCollector {
      onStreamFinished: {
        const info = { custom: {}, xdg: {}, home: "", trashFull: false };
        for (const line of text.split("\n")) {
          const f = line.split("\t");
          if (f[0] === "d" && f[2])
            info.custom[f[1]] = f[2];
          else if (f[0] === "x" && f[2] && root.xdgIcons[f[1]])
            info.xdg[f[2].replace(/\/+$/, "")] = root.xdgIcons[f[1]];
          else if (f[0] === "h")
            info.home = f[1];
          else if (f[0] === "t")
            info.trashFull = f[1] === "full";
        }
        root.dirInfo = info;
      }
    }
  }

  function scan() {
    if (scanner.running)
      return;
    const script = '[ -f "$HOME/.config/user-dirs.dirs" ] && . "$HOME/.config/user-dirs.dirs"; ' +
      'for n in DESKTOP:Desktop DOWNLOAD:Downloads DOCUMENTS:Documents MUSIC:Music PICTURES:Pictures VIDEOS:Videos TEMPLATES:Templates PUBLICSHARE:Public; do k=${n%%:*}; eval "v=\\$XDG_${k}_DIR"; [ -n "$v" ] || v="$HOME/${n##*:}"; printf "x\\t%s\\t%s\\n" "$k" "$v"; done; ' +
      'printf "h\\t%s\\n" "$HOME"; ' +
      'if [ -n "$(ls -A "$HOME/.local/share/Trash/files" 2>/dev/null)" ]; then printf "t\\tfull\\n"; else printf "t\\tempty\\n"; fi; ' +
      'for p; do f="${p%/}/.directory"; [ -f "$f" ] && printf "d\\t%s\\t%s\\n" "${p%/}" "$(sed -n "s/^Icon=//p" "$f" | head -n 1)"; done';
    scanner.command = ["sh", "-c", script, "sh"].concat(dirKey === "" ? [] : dirKey.split("\n"));
    scanner.running = true;
  }

  Component.onCompleted: scanSoon.restart()

  // ids of the saved icons that still exist, in saved order
  function idsFor(name) {
    return stored(name).filter(it => exists(it.id)).map(it => it.id);
  }

  // Puts every item on a cell inside the grid, none on top of another. Icons cover one cell, widgets w x h.
  // The first in the list wins its place, the others take the nearest free spot that is big enough.
  // Returns the same list with the cells (and widget sizes) it ended up with.
  function fit(list, cols, rows) {
    const taken = {};
    const out = [];
    const free = (c, r, w, h) => {
      for (let y = r; y < r + h; y++)
        for (let x = c; x < c + w; x++)
          if (taken[x + "," + y])
            return false;
      return true;
    };
    for (const it of list) {
      const s = spanOf(it);
      const w = Math.min(s.w, cols);
      const h = Math.min(s.h, rows);
      let c = Math.max(0, Math.min(cols - w, it.col));
      let r = Math.max(0, Math.min(rows - h, it.row));
      if (!free(c, r, w, h)) {
        let best = null;
        let bestDist = Infinity;
        for (let rr = 0; rr + h <= rows; rr++) {
          for (let cc = 0; cc + w <= cols; cc++) {
            const d = (cc - c) * (cc - c) + (rr - r) * (rr - r);
            if (d < bestDist && free(cc, rr, w, h)) {
              bestDist = d;
              best = [cc, rr];
            }
          }
        }
        if (!best)
          continue;               // no room: this item stays saved but is not shown
        c = best[0];
        r = best[1];
      }
      for (let y = r; y < r + h; y++)
        for (let x = c; x < c + w; x++)
          taken[x + "," + y] = true;
      const placed = Object.assign({}, it, { col: c, row: r });
      if (isWidget(it.id)) {
        placed.w = w;
        placed.h = h;
      }
      out.push(placed);
    }
    return out;
  }

  // id -> { col, row } as shown right now (the saved cells are not touched)
  function resolved(name, cols, rows) {
    const map = {};
    for (const it of fit(stored(name).filter(it => exists(it.id)), cols, rows))
      map[it.id] = it;
    return map;
  }

  // Put icons on exact cells (items: [{ id, col, row }]), as a move or as new shortcuts. They win their
  // cells; whoever was there goes to the nearest free cell.
  function placeCells(name, items) {
    const g = geom(name);
    const ids = items.map(it => it.id);
    const all = stored(name);
    const alive = all.filter(it => ids.indexOf(it.id) < 0 && exists(it.id));
    const gone = all.filter(it => ids.indexOf(it.id) < 0 && !exists(it.id));   // uninstalled apps keep their cell
    save(name, fit(items.concat(alive), g.cols, g.rows).concat(gone));
    log("placed " + ids.length + " on " + name);
  }

  // several new icons starting at one cell: the first gets it, the rest the nearest free cells
  function placeMany(name, ids, col, row) {
    placeCells(name, ids.map(id => ({ id: id, col: col, row: row })));
  }

  function place(name, id, col, row) {
    placeMany(name, [id], col, row);
  }

  function removeMany(name, ids) {
    save(name, stored(name).filter(it => ids.indexOf(it.id) < 0));
  }

  // ================= widgets =================
  // A widget is an item that covers w x h cells and shows one of the files in components/wallpaper/widgets/.
  // Its id is "widget:<kind>:<unique>". It is saved like an icon, plus its size (w, h in cells) and, for the
  // image widget, v: the mark (lib/logos.js) or "file:/path" it shows.
  //
  // ---- edit here: each kind's menu name, file, first size, and the sizes the corner may be dragged between ----
  readonly property var widgetKinds: ({
    clock:   { name: "CLOCK + CALENDAR", file: "ClockWidget.qml",   w: 3, h: 4, minW: 2, minH: 3, maxW: 6, maxH: 8 },
    moon:    { name: "MOON PHASE",       file: "MoonWidget.qml",    w: 2, h: 2, minW: 2, minH: 2, maxW: 5, maxH: 5 },
    weather: { name: "WEATHER",          file: "WeatherWidget.qml", w: 3, h: 2, minW: 2, minH: 2, maxW: 6, maxH: 5 },
    orrery:  { name: "PLANET ORBITS",    file: "OrreryWidget.qml",  w: 4, h: 4, minW: 3, minH: 3, maxW: 8, maxH: 8 },
    image:   { name: "IMAGE / LOGO",     file: "LogoWidget.qml",    w: 2, h: 2, minW: 1, minH: 1, maxW: 6, maxH: 6 }
  })

  function isWidget(id) {
    return id.startsWith("widget:");
  }

  function kindOf(id) {
    return isWidget(id) ? id.split(":")[1] : "";
  }

  function newWidgetId(kind) {
    return "widget:" + kind + ":" + Date.now().toString(36);
  }

  // how many cells an item covers: { w, h } (1 x 1 for anything that is not a widget)
  function spanOf(it) {
    const k = widgetKinds[kindOf(it.id)];
    if (!k)
      return { w: 1, h: 1 };
    return {
      w: Math.max(k.minW, Math.min(k.maxW, it.w || k.w)),
      h: Math.max(k.minH, Math.min(k.maxH, it.h || k.h))
    };
  }

  // the item as it is shown now ({ id, col, row, w, h, v }) or undefined
  function shown(name, id) {
    const g = geom(name);
    return resolved(name, g.cols, g.rows)[id];
  }

  function addWidget(name, kind, col, row) {
    const k = widgetKinds[kind];
    if (!k)
      return;
    const item = { id: newWidgetId(kind), col: col, row: row, w: k.w, h: k.h };
    if (kind === "image")
      item.v = "logo:tux";
    placeCells(name, [item]);
    log("widget " + kind + " added on " + name);
  }

  function resizeItem(name, id, w, h) {
    const cur = shown(name, id);
    if (cur)
      placeCells(name, [Object.assign({}, cur, { w: w, h: h })]);
  }

  // what the image widget shows: a mark id from lib/logos.js, or "file:/path"
  function setVariant(name, id, v) {
    const cur = shown(name, id);
    if (cur)
      placeCells(name, [Object.assign({}, cur, { v: v })]);
  }

  // ---- logos for the image widget: colourless SVG files, one per name (fetch-logos.sh fills the folder) ----
  readonly property string logoDir: Quickshell.env("HOME") + "/.local/share/desktop-logos"
  property var logoNames: []

  Process {
    id: logoScan
    stdout: StdioCollector {
      onStreamFinished: root.logoNames = text.split("\n").filter(n => n !== "")
    }
  }

  // reads the folder (the menu does this each time it opens, so new files show up at once)
  function scanLogos() {
    if (logoScan.running)
      return;
    logoScan.command = ["sh", "-c", 'for f in "$1"/*.svg; do [ -f "$f" ] && basename "$f" .svg; done; true', "sh", logoDir];
    logoScan.running = true;
  }

  Process {
    id: imagePicker
    property string monitor: ""
    property string widgetId: ""
    stdout: StdioCollector {
      onStreamFinished: {
        const path = text.trim();
        if (path !== "")
          root.setVariant(imagePicker.monitor, imagePicker.widgetId, "file:" + path);
      }
    }
  }

  function pickImage(name, id) {
    if (imagePicker.running)
      return;
    imagePicker.monitor = name;
    imagePicker.widgetId = id;
    imagePicker.command = [Tools.kdialog, "--getopenfilename", Quickshell.env("HOME"), "*.png *.jpg *.jpeg *.webp *.svg *.gif|Pictures"];
    imagePicker.running = true;
  }

  // ================= "Add app..." from the desktop menu =================
  // The next app picked in the launcher goes on this cell instead of starting.
  property var pick: null                  // { monitor, col, row }

  function startPick(name, col, row) {
    pick = { monitor: name, col: col, row: row };
    Quickshell.execDetached(["qs", "ipc", "call", "launcher", "open"]);
  }

  // true when the launcher click was used up as a pick
  function takePick(entry) {
    if (!pick)
      return false;
    place(pick.monitor, entry.id, pick.col, pick.row);
    pick = null;
    return true;
  }

  // ================= files and folders =================
  // Paths come from the file dialog (Add file / Add folder in the menu) or from dropping files on the desktop.
  // Each path is checked once for being a folder, then saved as "dir:..." or "file:...".
  Process {
    id: classify
    property var spot: ({ monitor: "", col: 0, row: 0 })
    stdout: StdioCollector {
      onStreamFinished: {
        const ids = text.split("\n").filter(l => l !== "");
        if (ids.length)
          root.placeMany(classify.spot.monitor, ids, classify.spot.col, classify.spot.row);
      }
    }
  }

  function addPaths(name, paths, col, row) {
    if (classify.running || paths.length === 0)
      return;
    classify.spot = { monitor: name, col: col, row: row };
    classify.command = ["sh", "-c", 'for p in "$@"; do if [ -d "$p" ]; then echo "dir:$p"; else echo "file:$p"; fi; done', "sh"].concat(paths);
    classify.running = true;
  }

  // file:// addresses (what a file manager drops) -> paths
  function addUrls(name, urls, col, row) {
    const paths = Array.from(urls).map(String).filter(u => u.startsWith("file://")).map(u => decodeURIComponent(u.slice(7)));
    addPaths(name, paths, col, row);
  }

  // KDE's own file dialog (kdialog, the same one the Studio uses)
  Process {
    id: picker
    property var spot: ({ monitor: "", col: 0, row: 0 })
    stdout: StdioCollector {
      onStreamFinished: root.addPaths(picker.spot.monitor, text.split("\n").filter(l => l !== ""), picker.spot.col, picker.spot.row)
    }
  }

  function pickFiles(name, col, row) {
    if (picker.running)
      return;
    picker.spot = { monitor: name, col: col, row: row };
    picker.command = [Tools.kdialog, "--multiple", "--separate-output", "--getopenfilename", Quickshell.env("HOME")];
    picker.running = true;
  }

  function pickFolder(name, col, row) {
    if (picker.running)
      return;
    picker.spot = { monitor: name, col: col, row: row };
    picker.command = [Tools.kdialog, "--getexistingdirectory", Quickshell.env("HOME")];
    picker.running = true;
  }

  // ================= dragging an app out of the launcher =================
  // The launcher keeps the pointer while the button is down, so the pointer's place on screen is read from
  // Hyprland every dragPollMs, but only while a drag is going on.
  property var drag: null                  // { entry, x, y, monitor, col, row, valid } (x, y: on that monitor)
  property string lastAim: ""

  function dragStart(entry) {
    lastAim = "";
    log("drag started: " + entry.id);
    drag = { entry: entry, x: 0, y: 0, monitor: "", col: 0, row: 0, valid: false };
  }

  function dragCancel() {
    drag = null;
  }

  function dragEnd() {
    const d = drag;
    drag = null;
    log("drag ended: monitor=" + (d ? d.monitor : "-") + " valid=" + (d ? d.valid : false) + " cell=" + (d ? d.col + "," + d.row : "-"));
    if (d && d.valid)
      place(d.monitor, d.entry.id, d.col, d.row);
  }

  // where the pointer is (screen layout coordinates) -> monitor and cell; only DESKTOP monitors accept a drop
  function aim(gx, gy) {
    if (!drag)
      return;
    let next = { entry: drag.entry, x: 0, y: 0, monitor: "", col: 0, row: 0, valid: false };
    for (const s of Array.from(Quickshell.screens)) {
      if (gx < s.x || gy < s.y || gx >= s.x + s.width || gy >= s.y + s.height)
        continue;
      const g = geomFor(s.name, s.width, s.height);
      const lx = gx - s.x;
      const ly = gy - s.y;
      next = {
        entry: drag.entry,
        x: lx,
        y: ly,
        monitor: s.name,
        col: Math.max(0, Math.min(g.cols - 1, Math.floor((lx - pad) / g.cw))),
        row: Math.max(0, Math.min(g.rows - 1, Math.floor((ly - g.top) / g.ch))),
        valid: WallpaperState.modeOf(s.name) === "desktop"
      };
      break;
    }
    const key = next.monitor + ":" + next.valid;
    if (key !== lastAim) {
      lastAim = key;
      log("pointer " + gx + "," + gy + " -> monitor=" + (next.monitor || "none") + " desktop mode=" + next.valid);
    }
    drag = next;
  }

  Process {
    id: cursor
    command: ["hyprctl", "cursorpos", "-j"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          const p = JSON.parse(text);
          root.aim(p.x, p.y);
        } catch (e) {
          root.log("could not read the pointer position: " + text);
        }
      }
    }
  }

  Timer {
    interval: root.dragPollMs
    repeat: true
    running: root.drag !== null
    onTriggered: if (!cursor.running)
      cursor.running = true
  }
}
