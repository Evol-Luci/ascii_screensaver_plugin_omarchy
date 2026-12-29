import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons

// A selectable row in the left-hand list: title plus a muted status line,
// with an optional inline weight stepper (− N +) on the right so random
// weights can be tuned straight from the sidebar without switching pages.
Rectangle {
  id: root

  property string title: ""
  property string subtitle: ""
  property bool selected: false
  property bool dimmed: false

  property bool showWeightControl: false
  property int weight: 5
  property int minWeight: 0
  property int maxWeight: 20

  signal clicked()
  signal weightEdited(int newWeight)

  property int _repeatDir: 0

  function _stepWeight(delta) {
    var next = Math.max(root.minWeight, Math.min(root.maxWeight, root.weight + delta))
    if (next !== root.weight) root.weightEdited(next)
  }

  implicitHeight: row.implicitHeight + Style.spacing.lg * 2
  radius: Style.cornerRadius
  color: selected ? Commons.Color.menu.selectedBackground
    : (mouse.containsMouse ? Commons.Color.menu.selectedBackground : "transparent")
  opacity: selected || mouse.containsMouse ? 1.0 : (dimmed ? 0.55 : 1.0)

  Timer {
    id: repeatDelay
    interval: 350
    repeat: false
    onTriggered: {
      if (root._repeatDir !== 0) {
        root._stepWeight(root._repeatDir)
        repeatTick.start()
      }
    }
  }

  Timer {
    id: repeatTick
    interval: 90
    repeat: true
    onTriggered: {
      if (root._repeatDir !== 0) root._stepWeight(root._repeatDir)
      else stop()
    }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }

  RowLayout {
    id: row
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    anchors.leftMargin: Style.spacing.lg
    anchors.rightMargin: Style.spacing.lg
    spacing: Style.spacing.sm

    ColumnLayout {
      Layout.fillWidth: true
      spacing: Style.spacing.xxs

      Text {
        Layout.fillWidth: true
        text: root.title
        textFormat: Text.PlainText
        color: root.selected ? Commons.Color.menu.selectedText : Commons.Color.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.subtitle
        elide: Text.ElideRight
      }

      Text {
        Layout.fillWidth: true
        visible: root.subtitle !== ""
        text: root.subtitle
        textFormat: Text.PlainText
        color: Commons.Color.muted
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
        elide: Text.ElideRight
      }
    }

    Rectangle {
      id: stepper
      visible: root.showWeightControl
      Layout.alignment: Qt.AlignVCenter
      implicitWidth: stepperRow.implicitWidth + Style.spacing.xxs * 2
      implicitHeight: Style.space(24)
      radius: Style.cornerRadius
      color: Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.06)
      border.color: Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.15)
      border.width: Style.normalBorderWidth

      // Swallow stray clicks on the pill readout so adjusting weight doesn't
      // accidentally switch the active page.
      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        hoverEnabled: true
      }

      RowLayout {
        id: stepperRow
        anchors.centerIn: parent
        spacing: 0

        Rectangle {
          implicitWidth: Style.space(22)
          implicitHeight: Style.space(22)
          radius: Style.cornerRadius
          color: decMouse.containsMouse && root.weight > root.minWeight
            ? Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.14)
            : "transparent"
          opacity: root.weight > root.minWeight ? 1.0 : 0.35

          Text {
            anchors.centerIn: parent
            text: "−"
            textFormat: Text.PlainText
            color: root.selected ? Commons.Color.menu.selectedText : Commons.Color.foreground
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
            font.bold: true
          }

          MouseArea {
            id: decMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: root.weight > root.minWeight ? Qt.PointingHandCursor : Qt.ArrowCursor
            onPressed: {
              root._stepWeight(-1)
              root._repeatDir = -1
              repeatDelay.restart()
            }
            onReleased: {
              root._repeatDir = 0
              repeatDelay.stop()
              repeatTick.stop()
            }
            onCanceled: {
              root._repeatDir = 0
              repeatDelay.stop()
              repeatTick.stop()
            }
          }
        }

        Text {
          Layout.minimumWidth: Style.space(20)
          horizontalAlignment: Text.AlignHCenter
          text: String(root.weight)
          textFormat: Text.PlainText
          color: root.weight > 0
            ? (root.selected ? Commons.Color.menu.selectedText : Commons.Color.foreground)
            : Commons.Color.muted
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
          font.bold: true
        }

        Rectangle {
          implicitWidth: Style.space(22)
          implicitHeight: Style.space(22)
          radius: Style.cornerRadius
          color: incMouse.containsMouse && root.weight < root.maxWeight
            ? Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.14)
            : "transparent"
          opacity: root.weight < root.maxWeight ? 1.0 : 0.35

          Text {
            anchors.centerIn: parent
            text: "+"
            textFormat: Text.PlainText
            color: root.selected ? Commons.Color.menu.selectedText : Commons.Color.foreground
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
            font.bold: true
          }

          MouseArea {
            id: incMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: root.weight < root.maxWeight ? Qt.PointingHandCursor : Qt.ArrowCursor
            onPressed: {
              root._stepWeight(1)
              root._repeatDir = 1
              repeatDelay.restart()
            }
            onReleased: {
              root._repeatDir = 0
              repeatDelay.stop()
              repeatTick.stop()
            }
            onCanceled: {
              root._repeatDir = 0
              repeatDelay.stop()
              repeatTick.stop()
            }
          }
        }
      }
    }
  }
}
