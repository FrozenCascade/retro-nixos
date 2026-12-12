import QtQuick
import QtQuick.Effects
import qs
import qs.desktop

// An image panel. `variant` is "logo:<name>" for logos/<name>.svg in DesktopStore.logoDir (colourless SVGs,
// tinted here with the theme's text colour) or "file:/path" for any picture of your own (shown as it is,
// except an SVG inside the logo folder, which is tinted too). Pick it in the widget's right-click menu (LOGO).
Item {
  id: w

  property color accent: Theme.orange              // set by DesktopWidget
  property string variant: "logo:tux"

  // ---- edit here ----
  readonly property real share: 0.70               // part of the panel a logo may fill
  readonly property color tint: Theme.fg           // colour the colourless logos get

  readonly property bool isFile: variant.startsWith("file:")
  readonly property string logoName: isFile ? "" : variant.replace(/^logo:/, "")
  readonly property string path: isFile ? variant.slice(5) : (logoName !== "" ? DesktopStore.logoDir + "/" + logoName + ".svg" : "")
  readonly property bool tinted: path.startsWith(DesktopStore.logoDir + "/") && path.endsWith(".svg")
  readonly property real size: Math.min(width, height)

  Image {
    id: pic
    anchors.centerIn: parent
    width: w.tinted ? w.size * w.share : parent.width - w.size * 0.12
    height: w.tinted ? w.size * w.share : parent.height - w.size * 0.12
    fillMode: Image.PreserveAspectFit
    asynchronous: true
    smooth: true
    sourceSize: Qt.size(width * 2, height * 2)
    source: w.path !== "" ? "file://" + w.path.split("/").map(encodeURIComponent).join("/") : ""

    // black on see-through logos: lift to white first, otherwise the colour has nothing to tint
    layer.enabled: w.tinted
    layer.effect: MultiEffect {
      brightness: 1.0
      colorization: 1.0
      colorizationColor: w.tint
    }
  }

  Text {
    visible: pic.status !== Image.Ready && pic.status !== Image.Loading
    anchors.centerIn: parent
    width: parent.width - 16
    horizontalAlignment: Text.AlignHCenter
    wrapMode: Text.Wrap
    text: "NO LOGO\nrun fetch-logos.sh"
    color: Theme.fgDim
    font.family: Theme.fontMono
    font.pixelSize: Math.max(9, w.size * 0.08)
  }
}
