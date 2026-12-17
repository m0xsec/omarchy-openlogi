import QtQuick
import qs.Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "alanfrigo.openlogi"

  readonly property var openLogi: bar && bar.shell ? bar.shell.serviceFor(moduleName) : null

  // Mirrors of the service state; plain properties so previews can set them.
  property bool serviceAvailable: openLogi !== null
  property string agentState: openLogi ? openLogi.agentState : "connecting"
  property bool protocolReady: openLogi ? openLogi.protocolReady : false
  property string inventoryState: openLogi ? openLogi.inventoryState : "unknown"
  property var deviceNames: openLogi && openLogi.deviceNames ? openLogi.deviceNames : []
  property string lastError: openLogi ? openLogi.lastError : ""

  readonly property int maxLabelLength: 18

  // One of: missing, error, connecting, scanning, empty, ready.
  readonly property string status: {
    if (!serviceAvailable) return "missing"
    if (agentState === "incompatible" || agentState === "unavailable") return "error"
    if (agentState !== "connected" || !protocolReady) return "connecting"
    if (inventoryState === "unavailable") return "error"
    if (inventoryState === "scanning" || inventoryState === "unknown") return "scanning"
    return deviceNames.length ? "ready" : "empty"
  }

  function isKeyboard(name) {
    return /keys|keyboard|craft|mechanical|\bk\d{3}\b/i.test(String(name))
  }

  function shorten(name) {
    var value = String(name).trim()
    return value.length > maxLabelLength ? value.slice(0, maxLabelLength - 1).trim() + "…" : value
  }

  // Pointing devices first: the Action Ring lives on the mouse.
  readonly property var orderedNames: deviceNames.slice().sort(function(a, b) {
    return (isKeyboard(a) ? 1 : 0) - (isKeyboard(b) ? 1 : 0)
  })

  readonly property string icon: {
    switch (status) {
    case "error": return "\u{F05D6}"        // md-alert_circle_outline
    case "connecting":
    case "scanning": return "\u{F04E6}"     // md-sync
    case "ready": return isKeyboard(orderedNames[0]) ? "\u{F030C}" : "\u{F037D}" // md-keyboard / md-mouse
    default: return "\u{F037E}"             // md-mouse_off
    }
  }

  readonly property string label: {
    if (status !== "ready") return ""
    var first = shorten(orderedNames[0])
    return deviceNames.length > 1 ? first + " +" + (deviceNames.length - 1) : first
  }

  readonly property string statusText: {
    switch (status) {
    case "missing": return "OpenLogi integration is unavailable on this bar"
    case "connecting": return "Connecting to OpenLogi…"
    case "scanning": return "OpenLogi: searching for devices…"
    case "empty": return "OpenLogi: no devices connected"
    case "ready":
      var count = deviceNames.length
      return "OpenLogi: " + count + (count === 1 ? " device" : " devices") + " connected\n"
        + orderedNames.map(function(name) { return "• " + name }).join("\n")
    }
    if (agentState === "incompatible") return "OpenLogi is incompatible with this plugin"
    if (agentState === "unavailable") return "OpenLogi agent is unavailable"
    return "OpenLogi: couldn't list devices"
  }
  readonly property string detailText: statusText + (lastError ? "\n" + lastError : "")

  function openDesktop() {
    if (openLogi) openLogi.openDesktop()
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.icon
    labelText: vertical ? "" : root.label
    tooltipText: root.detailText
    active: root.status === "error"
    dimmed: root.status === "missing" || root.status === "connecting" || root.status === "scanning" || root.status === "empty"
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: "Open OpenLogi"
    Accessible.description: root.detailText
    onPressed: function(mouseButton) { if (mouseButton === Qt.LeftButton) root.openDesktop() }
    Keys.onPressed: function(event) {
      if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
        root.openDesktop()
        event.accepted = true
      }
    }
  }
}
