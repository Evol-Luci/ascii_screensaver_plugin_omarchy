import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "ConfigPaths.js" as ConfigPaths

// Bar widget entry point for ASCII Screensaver.
// Left-click summons the FloatingWindow settings panel via omarchy-shell IPC;
// right-click opens a compact PopupCard menu to launch either the full
// multi-monitor screensaver or a single-monitor ambient Spectrum visualizer.
//
// Visibility is driven by two sources in priority order:
//   1. Our own screensaver-config.json (written by the General page toggle).
//   2. The bar widget settings object from the manifest schema (default true).
// This lets the in-panel toggle work without cross-entrypoint communication.

BarWidget {
  id: root
  moduleName: "io.github.evol-luci.ascii-screensaver"

  readonly property string pluginDir: String(Qt.resolvedUrl(".")).replace(/^file:\/\//, "").replace(/\/$/, "")

  // Config from our own screensaver-config.json (undefined = not yet loaded).
  property var ownConfig: ({})
  property bool ownConfigLoaded: false

  // Bar widget setting from the manifest schema (injected via `settings`).
  readonly property bool settingShowIcon: settings ? settings.showBarIcon !== false : true

  // Our own config key takes precedence once loaded; otherwise fall back to
  // the manifest setting.
  readonly property bool showIcon: ownConfigLoaded
    ? (ownConfig.showBarIcon !== false)
    : settingShowIcon

  implicitWidth:  showIcon ? (root.vertical ? root.barSize : button.implicitWidth)  : 0
  implicitHeight: showIcon ? (root.vertical ? button.implicitHeight : root.barSize) : 0
  visible: showIcon

  // Watch the same user config path that Panel.qml writes to, so toggling
  // "Show bar icon" in the General page is reflected here immediately.
  FileView {
    id: userConfigFile
    path: ConfigPaths.userConfigPath()
    watchChanges: true
    printErrors: false
    onLoaded: parseConfig(text())
    onLoadFailed: bundledConfigFile.reload()
    onFileChanged: reload()
  }

  FileView {
    id: bundledConfigFile
    path: ConfigPaths.bundledConfigPath(root.pluginDir)
    watchChanges: true
    printErrors: false
    onLoaded: parseConfig(text())
    onLoadFailed: function(error) { root.ownConfigLoaded = true }
    onFileChanged: reload()
  }

  function parseConfig(jsonText) {
    try {
      var parsed = JSON.parse(jsonText)
      if (parsed && typeof parsed === "object") root.ownConfig = parsed
    } catch (e) {
      // Malformed config — keep defaults.
    }
    root.ownConfigLoaded = true
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    // Nerd Font: nf-md-monitor (󱄄, U+F1104) — matches the README's suggested icon.
    text: "\uDB84\uDD04"
    tooltipText: "ASCII Screensaver — left-click: settings · right-click: launch menu"
    Accessible.name: "Open ASCII Screensaver settings"
    Accessible.role: Accessible.Button
    Accessible.onPressAction: button.triggerPress(Qt.LeftButton)
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.LeftButton) {
        contextMenu.open = false
        Quickshell.execDetached([
          "omarchy-shell", "shell", "summon",
          "io.github.evol-luci.ascii-screensaver", "{}"
        ])
      } else if (mouseButton === Qt.RightButton) {
        contextMenu.open = !contextMenu.open
      }
    }
  }

  PopupCard {
    id: contextMenu
    anchorItem: button
    bar: root.bar
    triggerMode: "click"
    padding: Style.spacing.sm
    contentWidth: contextMenu.fittedContentWidth(Style.space(240))
    contentHeight: contextMenu.fittedContentHeight(menuColumn.implicitHeight)

    ColumnLayout {
      id: menuColumn
      anchors.left: parent.left
      anchors.right: parent.right
      spacing: Style.spacing.xs

      // Option 1: Full screensaver across all monitors
      Rectangle {
        Layout.fillWidth: true
        implicitHeight: screensaverRow.implicitHeight + Style.spacing.sm * 2
        radius: Style.cornerRadius
        color: screensaverMouse.containsMouse ? Commons.Color.menu.selectedBackground : "transparent"

        RowLayout {
          id: screensaverRow
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          anchors.leftMargin: Style.spacing.md
          anchors.rightMargin: Style.spacing.md
          spacing: Style.spacing.md

          Text {
            text: "\uDB84\uDD04"
            textFormat: Text.PlainText
            color: screensaverMouse.containsMouse ? Commons.Color.menu.selectedText : Commons.Color.accent
            font.family: Style.font.family
            font.pixelSize: Style.font.body
          }

          ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Text {
              Layout.fillWidth: true
              text: "Screensaver"
              textFormat: Text.PlainText
              color: screensaverMouse.containsMouse ? Commons.Color.menu.selectedText : Commons.Color.foreground
              font.family: Style.font.family
              font.pixelSize: Style.font.body
              elide: Text.ElideRight
            }

            Text {
              Layout.fillWidth: true
              text: "All screens"
              textFormat: Text.PlainText
              color: screensaverMouse.containsMouse ? Commons.Color.menu.selectedText : Commons.Color.muted
              font.family: Style.font.family
              font.pixelSize: Style.font.caption
              elide: Text.ElideRight
            }
          }
        }

        MouseArea {
          id: screensaverMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            contextMenu.open = false
            Quickshell.execDetached([
              "bash", root.pluginDir + "/bin/ascii-screensaver-launch", "all"
            ])
          }
        }
      }

      // Option 2: Ambient Spectrum visualizer on this monitor only
      Rectangle {
        Layout.fillWidth: true
        implicitHeight: visualizerRow.implicitHeight + Style.spacing.sm * 2
        radius: Style.cornerRadius
        color: visualizerMouse.containsMouse ? Commons.Color.menu.selectedBackground : "transparent"

        RowLayout {
          id: visualizerRow
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          anchors.leftMargin: Style.spacing.md
          anchors.rightMargin: Style.spacing.md
          spacing: Style.spacing.md

          Text {
            text: "\uDB80\uDF88"
            textFormat: Text.PlainText
            color: visualizerMouse.containsMouse ? Commons.Color.menu.selectedText : Commons.Color.accent
            font.family: Style.font.family
            font.pixelSize: Style.font.body
          }

          ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Text {
              Layout.fillWidth: true
              text: "Visualizer"
              textFormat: Text.PlainText
              color: visualizerMouse.containsMouse ? Commons.Color.menu.selectedText : Commons.Color.foreground
              font.family: Style.font.family
              font.pixelSize: Style.font.body
              elide: Text.ElideRight
            }

            Text {
              Layout.fillWidth: true
              text: "This screen only · Esc to close"
              textFormat: Text.PlainText
              color: visualizerMouse.containsMouse ? Commons.Color.menu.selectedText : Commons.Color.muted
              font.family: Style.font.family
              font.pixelSize: Style.font.caption
              elide: Text.ElideRight
            }
          }
        }

        MouseArea {
          id: visualizerMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            var monitorName = contextMenu.popupScreen && contextMenu.popupScreen.name
              ? String(contextMenu.popupScreen.name) : ""
            contextMenu.open = false
            var argv = ["bash", root.pluginDir + "/bin/ascii-screensaver-visualizer"]
            if (monitorName !== "") argv.push(monitorName)
            Quickshell.execDetached(argv)
          }
        }
      }
    }
  }
}
