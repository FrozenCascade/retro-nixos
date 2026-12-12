import QtQuick
import Quickshell
import qs
import qs.data
import "../../../lib/calendar.js" as Cal

// The moon as it looks now, with its name, how much is lit, and the next full and new moon.
// The phase comes from the same math as the calendar (lib/calendar.js). It is redrawn once an hour.
// The lit side flips when the saved weather place is in the southern hemisphere.
Item {
  id: w

  property color accent: Theme.orange              // set by DesktopWidget
  property string variant: ""

  // ---- edit here ----
  readonly property real minTextHeight: 110        // below this the text is left out and only the moon shows
  readonly property real wideRatio: 1.35           // wider than this: moon on the left, text on the right

  SystemClock {
    id: tick
    precision: SystemClock.Hours
  }

  readonly property real nowMs: tick.date.getTime()
  readonly property real cycle: Cal.moonCycle(nowMs)
  readonly property bool flip: Weather.latitude < 0

  // the next full and new moon, as "DEC 24"
  readonly property var upcoming: {
    const found = { full: "", newMoon: "" };
    for (const e of Cal.moonEvents(nowMs, nowMs + 32 * 86400000)) {
      const key = e.kind === "new" ? "newMoon" : e.kind;
      if ((key === "full" || key === "newMoon") && found[key] === "") {
        const d = new Date(e.ms);
        found[key] = Cal.MONTHS_SHORT[d.getMonth()] + " " + d.getDate();
      }
    }
    return found;
  }

  readonly property real pad: Math.max(8, Math.min(width, height) * 0.07)
  readonly property bool side: width > height * wideRatio
  readonly property bool showText: height >= minTextHeight
  readonly property real disc: side ? Math.min(height - 2 * pad, width * 0.5)
                                    : Math.min(width - 2 * pad, (height - 2 * pad) * (showText ? 0.62 : 1))
  readonly property real textPx: Math.max(10, Math.min(18, Math.min(width, height) * 0.085))

  // repaint when anything the drawing uses changes
  readonly property string sig: cycle + "|" + flip + "|" + disc + "|" + Theme.fg + "|" + Theme.bgAlt + "|" + Theme.fgDim
  onSigChanged: moon.requestPaint()

  Canvas {
    id: moon
    width: w.disc
    height: w.disc
    x: w.side ? w.pad : (w.width - width) / 2
    y: w.side ? (w.height - height) / 2 : w.pad

    onPaint: {
      const c = getContext("2d");
      c.reset();
      const r = width / 2 - 2;
      const p = w.cycle;
      const k = Math.cos(2 * Math.PI * p);
      c.translate(width / 2, height / 2);
      if (w.flip)
        c.scale(-1, 1);

      // the dark side
      c.beginPath();
      c.arc(0, 0, r, 0, 2 * Math.PI);
      c.fillStyle = Theme.bgAlt;
      c.fill();
      c.lineWidth = 1.5;
      c.strokeStyle = Theme.fgDim;
      c.stroke();

      // the lit part: one limb, then the terminator back (an ellipse as wide as the cosine says)
      const waxing = p < 0.5;
      c.beginPath();
      if (waxing)
        c.arc(0, 0, r, -Math.PI / 2, Math.PI / 2, false);
      else
        c.arc(0, 0, r, Math.PI / 2, Math.PI * 1.5, false);
      const n = 40;
      for (let i = 0; i <= n; i++) {
        const t = (waxing ? 1 - i / n : i / n) * Math.PI;
        c.lineTo((waxing ? 1 : -1) * r * k * Math.sin(t), -r * Math.cos(t));
      }
      c.closePath();
      c.fillStyle = Theme.fg;
      c.fill();
    }
  }

  Column {
    visible: w.showText
    spacing: 2
    x: w.side ? moon.x + moon.width + w.pad : w.pad
    y: w.side ? (w.height - height) / 2 : moon.y + moon.height + w.pad * 0.6
    width: w.side ? w.width - x - w.pad : w.width - 2 * w.pad

    Text {
      width: parent.width
      horizontalAlignment: w.side ? Text.AlignLeft : Text.AlignHCenter
      elide: Text.ElideRight
      text: Cal.moonName(w.cycle)
      color: w.accent
      font.family: Theme.fontMono
      font.bold: true
      font.pixelSize: w.textPx * 1.15
    }

    Text {
      width: parent.width
      horizontalAlignment: w.side ? Text.AlignLeft : Text.AlignHCenter
      text: Math.round(Cal.moonLit(w.cycle) * 100) + "% LIT"
      color: Theme.fg
      font.family: Theme.fontMono
      font.pixelSize: w.textPx
    }

    Text {
      width: parent.width
      horizontalAlignment: w.side ? Text.AlignLeft : Text.AlignHCenter
      visible: w.height >= 150
      elide: Text.ElideRight
      text: "FULL " + w.upcoming.full + "  NEW " + w.upcoming.newMoon
      color: Theme.fgDim
      font.family: Theme.fontMono
      font.pixelSize: w.textPx * 0.85
    }
  }
}
