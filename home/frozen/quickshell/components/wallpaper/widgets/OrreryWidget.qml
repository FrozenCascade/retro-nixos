import QtQuick
import Quickshell
import qs
import "../../../lib/planets.js" as Planets

// The solar system seen from above the north pole of the sun: each planet's orbit and where the planet
// is right now (math in lib/planets.js). Distances are squeezed with a square root so that Mercury and
// Neptune both fit. Redrawn once an hour. Orbits first: small dots, no names.
Item {
  id: w

  property color accent: Theme.orange              // set by DesktopWidget
  property string variant: ""

  // ---- edit here ----
  readonly property int orbitSteps: 96             // points per orbit line
  readonly property var colors: [Theme.fgDim, Theme.yellow, Theme.aqua, Theme.red, Theme.orange, Theme.yellow, Theme.blue, Theme.purple]

  SystemClock {
    id: tick
    precision: SystemClock.Hours
  }

  readonly property real nowMs: tick.date.getTime()
  readonly property real size: Math.min(width, height)

  readonly property string sig: nowMs + "|" + width + "|" + height + "|" + Theme.fg + "|" + Theme.fgDim + "|" + accent
  onSigChanged: sky.requestPaint()

  Canvas {
    id: sky
    anchors.fill: parent

    onPaint: {
      const c = getContext("2d");
      c.reset();
      const cx = width / 2;
      const cy = height / 2;
      const R = w.size / 2 - 8;
      const px = w.size;
      const place = pt => {
        const au = Math.hypot(pt.x, pt.y);
        const k = au > 0 ? Planets.squeeze(au) * R / au : 0;
        return { x: cx + pt.x * k, y: cy - pt.y * k };
      };

      // the orbits
      c.lineWidth = Math.max(1.2, px * 0.005);
      c.strokeStyle = Qt.rgba(Theme.fgDim.r, Theme.fgDim.g, Theme.fgDim.b, 0.8);
      for (const p of Planets.PLANETS) {
        c.beginPath();
        const pts = Planets.orbit(p, w.nowMs, w.orbitSteps);
        for (let i = 0; i < pts.length; i++) {
          const q = place(pts[i]);
          if (i === 0)
            c.moveTo(q.x, q.y);
          else
            c.lineTo(q.x, q.y);
        }
        c.closePath();
        c.stroke();
      }

      // the sun
      c.beginPath();
      c.arc(cx, cy, Math.max(2.5, px * 0.018), 0, 2 * Math.PI);
      c.fillStyle = Theme.yellow;
      c.fill();

      // the planets
      const dot = Math.max(1.8, px * 0.010);
      Planets.PLANETS.forEach((p, i) => {
        const q = place(Planets.position(p, w.nowMs));
        c.beginPath();
        c.arc(q.x, q.y, p.name === "EARTH" ? dot * 1.3 : dot, 0, 2 * Math.PI);
        c.fillStyle = w.colors[i];
        c.fill();
        if (p.name === "EARTH") {
          c.beginPath();
          c.arc(q.x, q.y, dot * 2, 0, 2 * Math.PI);
          c.lineWidth = 1.2;
          c.strokeStyle = w.accent;
          c.stroke();
        }
      });
    }
  }
}
