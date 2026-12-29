import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Shown in the detail pane until something is picked from the sidebar.
ColumnLayout {
  id: root

  property int animationCount: 0
  property int enabledCount: 0
  property int marketplaceCount: 0
  property string mode: "random"
  property var missingLegacyIds: []

  signal restoreLegacyRequested()
  signal dismissLegacyBanner()

  property bool showThanks: false

  spacing: Style.spacing.lg

  // User-initiated prompt when upgrading from a config that referenced
  // animations moved to the Marketplace (never auto-downloads at startup).
  Rectangle {
    Layout.fillWidth: true
    visible: root.missingLegacyIds && root.missingLegacyIds.length > 0
    color: Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.06)
    border.color: Qt.rgba(Commons.Color.accent.r, Commons.Color.accent.g, Commons.Color.accent.b, 0.35)
    border.width: Style.normalBorderWidth
    radius: Style.cornerRadius
    implicitHeight: legacyCol.implicitHeight + Style.spacing.lg * 2

    ColumnLayout {
      id: legacyCol
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.margins: Style.spacing.lg
      spacing: Style.spacing.sm

      Text {
        Layout.fillWidth: true
        text: {
          var ids = root.missingLegacyIds || []
          var preview = ids.slice(0, 4).join(", ")
          var more = ids.length > 4 ? " (+" + (ids.length - 4) + " more)" : ""
          return ids.length + (ids.length === 1 ? " animation" : " animations")
            + " from your previous setup moved to the Marketplace: " + preview + more + "."
        }
        textFormat: Text.PlainText
        color: Commons.Color.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.body
        wrapMode: Text.WordWrap
      }

      Text {
        Layout.fillWidth: true
        text: "Nothing is downloaded automatically. You can restore them now through the validated Marketplace installer or dismiss this notice."
        textFormat: Text.PlainText
        color: Commons.Color.muted
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
        wrapMode: Text.WordWrap
      }

      RowLayout {
        spacing: Style.spacing.sm

        Button {
          text: "Restore from Marketplace"
          selected: true
          onClicked: root.restoreLegacyRequested()
        }

        Button {
          text: "Dismiss"
          onClicked: root.dismissLegacyBanner()
        }
      }
    }
  }

  Text {
    Layout.fillWidth: true
    text: "ASCII Screensaver"
    textFormat: Text.PlainText
    color: Commons.Color.foreground
    font.family: Style.font.family
    font.pixelSize: Style.font.heading
    wrapMode: Text.WordWrap
  }

  Text {
    Layout.fillWidth: true
    text: root.mode === "single"
      ? "Playing one chosen animation every time the screensaver starts."
      : "Picking a random animation each time the screensaver starts, weighted by the values you set."
    textFormat: Text.PlainText
    color: Commons.Color.foreground
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    wrapMode: Text.WordWrap
  }

  Text {
    Layout.fillWidth: true
    text: root.animationCount + " animations installed, " + root.enabledCount + " enabled."
    textFormat: Text.PlainText
    color: Commons.Color.muted
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    wrapMode: Text.WordWrap
  }

  Text {
    Layout.fillWidth: true
    text: root.marketplaceCount + " from the Marketplace, "
      + (root.animationCount - root.marketplaceCount) + " built-in."
    textFormat: Text.PlainText
    color: Commons.Color.muted
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
    wrapMode: Text.WordWrap
  }

  Text {
    Layout.fillWidth: true
    text: "Choose General on the left to set how long the screen waits before the screensaver and the lock appear, or pick any animation to tune how it looks. Changes save as you make them."
    textFormat: Text.PlainText
    color: Commons.Color.muted
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    wrapMode: Text.WordWrap
  }

  Text {
    Layout.fillWidth: true
    Layout.topMargin: Style.spacing.md
    text: "♥ a note from the dev"
    textFormat: Text.PlainText
    color: Commons.Color.accent
    font.family: Style.font.family
    font.pixelSize: Style.font.caption

    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      onClicked: root.showThanks = !root.showThanks
    }
  }

  ColumnLayout {
    Layout.fillWidth: true
    visible: root.showThanks
    spacing: Style.spacing.sm

    Text {
      Layout.fillWidth: true
      text: "I grew up with screensavers — the flying toasters, the pipes, the mesmerizing 3D mazes that meant nothing was actually happening but you'd watch anyway. This started as an attempt to bring a little of that back, rebuilt in ASCII for an idle screen that still feels alive. The classic aquarium screensaver got a full reimagining here, and enough of it swam over into Terrarium that it ended up living there too. But I didn't want it to stop at nostalgia — the Marketplace is where this gets to grow past whatever I could dream up alone. Every animation you switch to started as someone's “what if this existed” — and I'm genuinely excited to see what people build next. If you've got an idea for something new, or your own spin on something old, the Marketplace repo is open. Submit it — I'd love to see it."
      textFormat: Text.PlainText
      color: Commons.Color.muted
      font.family: Style.font.family
      font.pixelSize: Style.font.body
      wrapMode: Text.WordWrap
    }

    RowLayout {
      Layout.fillWidth: true
      spacing: Style.spacing.lg

      Text {
        text: "Star the plugin on GitHub"
        textFormat: Text.PlainText
        color: Commons.Color.accent
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
        font.underline: linkArea.containsMouse

        MouseArea {
          id: linkArea
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: Qt.openUrlExternally("https://github.com/Evol-Luci/ascii_screensaver_plugin_omarchy")
        }
      }

      Text {
        text: "Browse & submit animations"
        textFormat: Text.PlainText
        color: Commons.Color.accent
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
        font.underline: submitLinkArea.containsMouse

        MouseArea {
          id: submitLinkArea
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: Qt.openUrlExternally("https://github.com/Evol-Luci/ascii-screensaver-animations")
        }
      }
    }
  }

  Item { Layout.fillHeight: true }
}
