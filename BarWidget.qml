import QtQuick
import qs.Commons
import qs.Commons as Commons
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

  property bool popupOpen: false
  function close() { popupOpen = false }

  readonly property color foreground: bar ? bar.foreground : Commons.Color.foreground
  readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family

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

  function deviceIcon(name) {
    return isKeyboard(name) ? "\u{F030C}" : "\u{F037D}" // md-keyboard / md-mouse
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
    case "ready": return deviceIcon(orderedNames[0])
    default: return "\u{F037E}"             // md-mouse_off
    }
  }

  readonly property string statusText: {
    switch (status) {
    case "missing": return "Integration unavailable on this bar"
    case "connecting": return "Connecting…"
    case "scanning": return "Searching for devices…"
    case "empty": return "No devices connected"
    case "ready":
      var count = deviceNames.length
      return count === 1 ? "1 device connected" : count + " devices connected"
    }
    if (agentState === "incompatible") return "Incompatible with this plugin"
    if (agentState === "unavailable") return "Agent unavailable"
    return "Couldn't list devices"
  }

  readonly property string tooltip: status === "ready" && deviceNames.length === 1
    ? "OpenLogi: " + orderedNames[0]
    : "OpenLogi: " + statusText

  function openDesktop() {
    popupOpen = false
    if (openLogi) openLogi.openDesktop()
  }

  function refresh() {
    if (openLogi) openLogi.refresh()
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.icon
    tooltipText: root.popupOpen ? "" : root.tooltip
    active: root.status === "error"
    dimmed: root.status === "missing" || root.status === "connecting" || root.status === "scanning" || root.status === "empty"
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: "OpenLogi"
    Accessible.description: root.tooltip + ". Click to open OpenLogi, right-click for device status, middle-click to refresh."
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.LeftButton) root.openDesktop()
      else if (mouseButton === Qt.RightButton) root.popupOpen = !root.popupOpen
      else if (mouseButton === Qt.MiddleButton) root.refresh()
    }
    Keys.onPressed: function(event) {
      if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
        root.openDesktop()
        event.accepted = true
      } else if (event.key === Qt.Key_Menu) {
        root.popupOpen = !root.popupOpen
        event.accepted = true
      }
    }
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(260))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(8)

      Column {
        width: parent.width
        spacing: Style.space(2)

        Text {
          textFormat: Text.PlainText
          text: "OpenLogi"
          color: root.foreground
          font.family: root.fontFamily
          font.pixelSize: Style.font.subtitle
          font.bold: true
        }

        Text {
          width: parent.width
          textFormat: Text.PlainText
          text: root.statusText
          wrapMode: Text.Wrap
          color: root.status === "error" && root.bar ? root.bar.urgent : Qt.darker(root.foreground, 1.3)
          font.family: root.fontFamily
          font.pixelSize: Style.font.bodySmall
        }
      }

      Column {
        width: parent.width
        spacing: Style.space(6)
        visible: root.status === "ready"

        Repeater {
          model: root.status === "ready" ? root.orderedNames : []

          Row {
            id: deviceRow
            required property var modelData
            width: parent.width
            spacing: Style.space(8)

            Text {
              id: deviceGlyph
              textFormat: Text.PlainText
              text: root.deviceIcon(deviceRow.modelData)
              color: root.foreground
              font.family: root.fontFamily
              font.pixelSize: Style.font.body
              anchors.verticalCenter: parent.verticalCenter
            }

            Text {
              width: deviceRow.width - deviceGlyph.width - deviceRow.spacing
              textFormat: Text.PlainText
              text: String(deviceRow.modelData)
              elide: Text.ElideRight
              color: root.foreground
              font.family: root.fontFamily
              font.pixelSize: Style.font.body
              anchors.verticalCenter: parent.verticalCenter
            }
          }
        }
      }

      Text {
        width: parent.width
        visible: root.lastError !== ""
        textFormat: Text.PlainText
        text: root.lastError
        wrapMode: Text.Wrap
        maximumLineCount: 4
        elide: Text.ElideRight
        color: root.bar ? root.bar.urgent : Commons.Color.urgent
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
      }

      Text {
        width: parent.width
        textFormat: Text.PlainText
        text: "Left-click to open · Middle-click to refresh"
        wrapMode: Text.Wrap
        color: Qt.darker(root.foreground, 1.6)
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
      }
    }
  }
}
