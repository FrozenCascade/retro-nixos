import QtQuick
import qs
import qs.data
import qs.system
import "../../../lib/calendar.js" as Cal

// The month calendar with the date and a small clock above it. The grid takes all the room that is left,
// so a tall widget gets tall cells and a wide one wide cells; the text scales with the cell.
// Follows the clock zone picked in the calendar (Clock.qml) and the week start from its settings.
Item {
  id: w

  property color accent: Theme.orange              // set by DesktopWidget
  property string variant: ""

  // ---- edit here ----
  readonly property bool twentyFour: true
  readonly property bool showTime: true            // the small clock in the header
  readonly property bool showOtherMonths: true     // days of the neighbouring months, dimmed

  readonly property var today: Cal.ymd(Clock.todayDn)
  readonly property bool mondayFirst: CalendarStore.settings.weekStartsMonday
  readonly property real pad: Math.max(8, Math.min(width, height) * 0.05)
  readonly property real headPx: Math.max(12, Math.min(width * 0.085, height * 0.075))

  // the month as a flat list: 7 weekday heads, then every day of the weeks it touches
  readonly property var month: {
    const first = Cal.dayNumber(today.y, today.m, 1);
    const days = Cal.daysInMonth(today.y, today.m);
    const lead = (Cal.weekday(first) - (mondayFirst ? 1 : 0) + 7) % 7;
    const weeks = Math.ceil((lead + days) / 7);
    const cells = [];
    for (let i = 0; i < 7; i++)
      cells.push({ t: Cal.DAYS_SHORT[(i + (mondayFirst ? 1 : 0)) % 7].slice(0, 2), head: true, now: false, dim: false });
    for (let i = 0; i < weeks * 7; i++) {
      const d = i - lead + 1;
      const inside = d >= 1 && d <= days;
      const t = inside ? d : (w.showOtherMonths ? Cal.ymd(first + d - 1).d : "");
      cells.push({ t: String(t), head: false, now: inside && d === today.d, dim: !inside });
    }
    return { cells: cells, weeks: weeks };
  }

  Text {
    id: monthText
    x: w.pad
    y: w.pad * 0.8
    width: w.width - 2 * w.pad
    elide: Text.ElideRight
    text: Cal.MONTHS[w.today.m] + " " + w.today.y
    color: Theme.fg
    font.family: Theme.fontMono
    font.bold: true
    font.pixelSize: w.headPx
  }

  Text {
    id: dayText
    x: w.pad
    anchors.top: monthText.bottom
    anchors.topMargin: 2
    text: Cal.DAYS_LONG[Clock.zd.getUTCDay()] + " " + w.today.d
    color: w.accent
    font.family: Theme.fontMono
    font.bold: true
    font.pixelSize: w.headPx * 0.72
  }

  Text {
    visible: w.showTime
    anchors.right: parent.right
    anchors.rightMargin: w.pad
    anchors.baseline: dayText.baseline
    text: (w.twentyFour ? Clock.hh : Clock.hh12) + ":" + Clock.mm
    color: Theme.fg
    font.family: Theme.fontMono
    font.bold: true
    font.pixelSize: w.headPx * 0.9
  }

  Rectangle {
    id: rule
    x: w.pad
    anchors.top: dayText.bottom
    anchors.topMargin: w.pad * 0.5
    width: w.width - 2 * w.pad
    height: 2
    color: Theme.fgDim
    opacity: 0.6
  }

  Item {
    id: grid
    anchors {
      top: rule.bottom
      topMargin: w.pad * 0.5
      left: parent.left
      right: parent.right
      bottom: parent.bottom
      margins: w.pad
    }

    readonly property real cellW: width / 7
    readonly property real cellH: height / (1 + w.month.weeks)

    Repeater {
      model: w.month.cells

      Item {
        required property var modelData
        required property int index

        x: (index % 7) * grid.cellW
        y: Math.floor(index / 7) * grid.cellH
        width: grid.cellW
        height: grid.cellH

        Rectangle {
          visible: modelData.now
          anchors.centerIn: parent
          width: Math.min(parent.width, parent.height) * 0.9
          height: width
          radius: Retro.corner
          color: w.accent
        }

        Text {
          anchors.centerIn: parent
          text: modelData.t
          color: modelData.now ? Theme.bg : (modelData.head ? Theme.fgDim : Theme.fg)
          opacity: modelData.dim ? 0.35 : 1
          font.family: Theme.fontMono
          font.bold: modelData.head || modelData.now
          font.pixelSize: Math.max(8, Math.min(grid.cellH * 0.5, grid.cellW * 0.42))
        }
      }
    }
  }
}
