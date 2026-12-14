import QtQuick
import qs
import qs.components.shared

// The WI-FI tab: the network list scrolls on top, the speed test stays at the bottom.
// The list is WifiNetworks.qml, the test is SpeedTestPanel.qml (logic in system/SpeedTest.qml).
Item {
  WifiNetworks {
    anchors { left: parent.left; right: parent.right; top: parent.top; bottom: speed.top; bottomMargin: 10 }
  }

  SpeedTestPanel {
    id: speed
    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
  }
}
