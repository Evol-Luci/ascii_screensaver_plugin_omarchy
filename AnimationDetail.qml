import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "ParamMeta.js" as ParamMeta

// Everything about one animation: whether it plays, how often it is
// picked, and its own parameters.
ColumnLayout {
  id: root

  property string animationName: ""
  property var animationSchema: ({})
  property var entry: ({})
  property bool randomMode: true
  property bool isUserInstalled: false
  property string spectrumAudioMode: "rotation"

  signal uninstallRequested()

  readonly property var paramNames: animationSchema && animationSchema.params
    ? Object.keys(animationSchema.params) : []

  signal enabledToggled(bool value)
  signal weightChanged(int weight)
  signal paramEdited(string paramName, var value)
  signal previewRequested()
  signal spectrumAudioModeSelected(string value)

  spacing: Style.spacing.xl

  Text {
    Layout.fillWidth: true
    text: root.animationSchema && root.animationSchema.title
      ? root.animationSchema.title : ParamMeta.formatLabel(root.animationName)
    textFormat: Text.PlainText
    color: Commons.Color.foreground
    font.family: Style.font.family
    font.pixelSize: Style.font.heading
    wrapMode: Text.WordWrap
  }

  Text {
    Layout.fillWidth: true
    visible: text !== ""
    text: root.animationSchema && root.animationSchema.hint ? root.animationSchema.hint : ""
    textFormat: Text.PlainText
    color: Commons.Color.muted
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    wrapMode: Text.WordWrap
  }

  RowLayout {
    Layout.fillWidth: true
    spacing: Style.spacing.lg

    Button {
      text: "Full Screen Preview"
      onClicked: root.previewRequested()
    }

    Text {
      Layout.fillWidth: true
      text: "The preview above follows these settings as you change them. Full screen plays it as the screensaver would, even while it is switched off."
      textFormat: Text.PlainText
      color: Commons.Color.muted
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
      wrapMode: Text.WordWrap
    }
  }

  RowLayout {
    Layout.fillWidth: true
    spacing: Style.spacing.lg
    visible: root.animationName !== "spectrum"

    Button {
      text: "Uninstall animation"
      onClicked: root.uninstallRequested()
    }

    Text {
      Layout.fillWidth: true
      text: root.isUserInstalled
        ? "Removes this animation from your panel and rotation, and deletes its downloaded files. Reinstall it from the Marketplace tab."
        : "Removes this animation from your panel and rotation. Re-install it from the Marketplace tab."
      textFormat: Text.PlainText
      color: Commons.Color.muted
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
      wrapMode: Text.WordWrap
    }
  }

  Toggle {
    Layout.fillWidth: true
    label: "Enabled"
    description: root.animationName === "spectrum"
      ? "Allow Spectrum to launch when music or audio is playing. It is never picked automatically when silent."
      : (root.randomMode
        ? "Allow this animation to be picked when the screensaver starts."
        : "Only matters in random mode. Single mode always plays the animation chosen under General.")
    checked: root.entry && root.entry.enabled !== false
    onClicked: root.enabledToggled(!(root.entry && root.entry.enabled !== false))
  }

  LabeledDropdown {
    Layout.fillWidth: true
    visible: root.animationName === "spectrum"
    label: "Audio trigger mode"
    description: "rotation: joins the weighted random pool when audio is playing. always: overrides rotation and plays Spectrum whenever audio is playing. Also mirrored under General."
    value: root.spectrumAudioMode
    options: ["rotation", "always"]
    onChanged: function (v) { root.spectrumAudioModeSelected(v) }
  }

  LabeledSlider {
    Layout.fillWidth: true
    visible: root.randomMode && !(root.animationName === "spectrum" && root.spectrumAudioMode === "always")
    label: "Random weight"
    description: root.animationName === "spectrum"
      ? "How likely Spectrum is compared to other animations when audio is playing in rotation mode. A weight of 0 means it is never picked."
      : "How likely this animation is compared to the others. A weight of 0 means it is never picked; doubling the weight roughly doubles how often it appears."
    value: root.entry && root.entry.weight !== undefined ? root.entry.weight : 0
    minimum: 0
    maximum: 20
    step: 1
    integer: true
    onReleased: function (v) { root.weightChanged(Math.round(v)) }
  }

  PanelSeparator {
    Layout.fillWidth: true
    visible: root.paramNames.length > 0
  }

  PanelSectionHeader {
    text: "Appearance"
    visible: root.paramNames.length > 0
  }

  Text {
    Layout.fillWidth: true
    visible: root.paramNames.length === 0
    text: "This animation has no adjustable settings."
    textFormat: Text.PlainText
    color: Commons.Color.muted
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    wrapMode: Text.WordWrap
  }

  Repeater {
    model: root.paramNames

    delegate: ParamEditor {
      required property string modelData

      Layout.fillWidth: true
      animationName: root.animationName
      paramName: modelData
      spec: root.animationSchema.params[modelData]
      currentValue: root.entry && root.entry.params ? root.entry.params[modelData] : undefined
      onEdited: function (value) { root.paramEdited(modelData, value) }
    }
  }

  Item { Layout.fillHeight: true }
}
