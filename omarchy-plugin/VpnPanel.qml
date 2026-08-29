import QtQuick
import Quickshell
import Quickshell.Io
import qs.Ui
import qs.Commons

// VPN bar widget: status + clickable menu for WireGuard (omarchy-vpn) and
// GlobalProtect (NetworkManager). Follows the bluetooth/network Panel pattern:
// the root Panel is the bar entry point and owns both the bar icon (button)
// and a KeyboardPanel popup, so shell.summon routes to it through the base
// Panel's open/close/opened contract.
Panel {
  id: root
  moduleName: "limehawk.vpn"
  ipcTarget: "limehawk.vpn"
  manageIpc: false

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  readonly property string gpProfile: "GlobalProtect finitec"

  property bool wgConnected: false
  property string wgTooltip: "VPN: Disconnected"
  property bool gpConnected: false

  readonly property bool anyConnected: root.wgConnected || root.gpConnected

  // md-shield / md-shield_check (Material icon set, same as bluetooth/volume).
  readonly property string glyph: String.fromCodePoint(root.anyConnected ? 0xF0565 : 0xF0498)

  function refresh() {
    if (!statusProc.running) statusProc.running = true
    if (!nmProc.running) nmProc.running = true
  }

  // WireGuard status from omarchy-vpn (--waybar json).
  Process {
    id: statusProc
    command: ["omarchy-vpn", "--waybar"]
    stdout: StdioCollector {
      id: statusOut
      waitForEnd: true
    }
    onExited: function(exitCode) {
      if (exitCode !== 0) return
      try {
        var data = JSON.parse(String(statusOut.text || "").trim())
        root.wgTooltip = data.tooltip || ""
        root.wgConnected = data.class === "connected"
      } catch (e) {}
    }
  }

  // GlobalProtect active-connection check via NetworkManager.
  Process {
    id: nmProc
    command: ["nmcli", "-t", "-f", "NAME,TYPE", "connection", "show", "--active"]
    stdout: StdioCollector {
      id: nmOut
      waitForEnd: true
    }
    onExited: function(exitCode) {
      var active = String(nmOut.text || "")
      root.gpConnected = active.split("\n").some(function(line) {
        return line.indexOf(root.gpProfile + ":vpn") === 0
      })
    }
  }

  Timer {
    interval: 4000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.refresh()
  }

  function toggleWg() {
    var cmd = root.wgConnected ? "omarchy-vpn down" : "omarchy-vpn up"
    if (root.bar) root.bar.run(cmd)
  }

  function toggleGp() {
    var cmd = root.gpConnected
      ? "nmcli connection down \"" + root.gpProfile + "\""
      : "nmcli connection up \"" + root.gpProfile + "\""
    if (root.bar) root.bar.run(cmd)
  }

  function openTui() {
    if (root.bar) root.bar.run("omarchy-launch-or-focus-tui --app-id=TUI.float omarchy-vpn")
  }

  // Left click opens the VPN menu; right click opens the TUI.
  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.glyph
    active: root.anyConnected
    dimmed: !root.anyConnected
    tooltipText: root.wgTooltip + "\n"
      + (root.gpConnected ? "GlobalProtect: Connected" : "GlobalProtect: Disconnected")
      + "\nClick: VPN menu | Right: TUI"
    onPressed: function(b) {
      if (b === Qt.RightButton) root.openTui()
      else root.toggle()
    }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    contentWidth: panel.fittedContentWidth(Style.space(360))
    contentHeight: panel.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(8)

      PanelHero {
        width: parent.width
        title: "VPN"
        meta: root.anyConnected ? "Connected" : "Disconnected"
        detail: root.wgConnected && root.gpConnected ? "WG + GP"
          : (root.wgConnected ? "WireGuard" : (root.gpConnected ? "GP" : ""))
        foreground: root.bar.foreground
        fontFamily: root.bar.fontFamily
      }

      Row {
        width: parent.width
        spacing: Style.space(8)

        VpnRow {
          width: (parent.width - parent.spacing) / 2
          label: "WireGuard"
          connected: root.wgConnected
          foreground: root.bar.foreground
          onActivated: root.toggleWg()
        }

        VpnRow {
          width: (parent.width - parent.spacing) / 2
          label: "GlobalProtect"
          connected: root.gpConnected
          foreground: root.bar.foreground
          onActivated: root.toggleGp()
        }
      }

      PanelSeparator {
        width: parent.width
        visible: true
        foreground: root.bar.foreground
      }

      CursorSurface {
        width: parent.width
        height: Style.space(34)
        foreground: root.bar.foreground
        radius: Style.cornerRadius

        Text {
          anchors.centerIn: parent
          text: "Open omarchy-vpn TUI"
          color: root.bar.foreground
          font.family: root.bar.fontFamily
          font.pixelSize: Style.font.body
        }

        MouseArea {
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: root.openTui()
        }
      }
    }
  }

  // Half-width VPN card: label + a plain on/off badge. Clicking toggles.
  component VpnRow: CursorSurface {
    id: row
    required property string label
    required property bool connected
    signal activated()

    readonly property color dim: Qt.darker(foreground, 1.4)

    height: Style.space(34)
    // foreground drives CursorSurface's fill/currentFill from the base.
    foreground: root.bar.foreground

    Row {
      anchors.left: parent.left
      anchors.leftMargin: Style.space(10)
      anchors.right: parent.right
      anchors.rightMargin: Style.space(10)
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(6)

      Text {
        text: row.label
        color: row.foreground
        font.family: root.bar.fontFamily
        font.pixelSize: Style.font.body
        elide: Text.ElideRight
        width: parent.width - parent.spacing - badge.implicitWidth
        clip: true
      }

      Text {
        id: badge
        text: row.connected ? "●" : "○"
        color: row.connected ? Color.accent : row.dim
        font.family: root.bar.fontFamily
        font.pixelSize: Style.font.caption
      }
    }

    MouseArea {
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: row.activated()
    }
  }
}
