import QtQuick
import qs.Commons
import qs.Ui

Column {
  id: root

  property var store: null
  property color foreground: Colors.foreground
  property string fontFamily: Style.font.family

  readonly property var firewall: store ? store.firewall : ({})
  readonly property color dimmed: Qt.darker(foreground, 1.5)

  component PolicyRow: Item {
    id: policyRow

    property string label: ""
    property string current: ""
    signal chosen(string policy)

    width: root.width
    height: Math.max(policyLabel.implicitHeight, policyButtons.implicitHeight)

    Text {
      id: policyLabel
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: policyRow.label
      color: root.dimmed
      font.family: root.fontFamily
      font.pixelSize: Style.font.bodySmall
    }

    Row {
      id: policyButtons
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.spacing.xs

      Button {
        text: "Allow all"
        fontSize: Style.font.caption
        foreground: root.foreground
        fontFamily: root.fontFamily
        bordered: true
        active: policyRow.current === "allow"
        enabled: root.firewall.installed && !root.store.busy
        onClicked: if (policyRow.current !== "allow") policyRow.chosen("allow")
      }

      Button {
        text: "Deny all"
        fontSize: Style.font.caption
        foreground: root.foreground
        fontFamily: root.fontFamily
        bordered: true
        active: policyRow.current === "deny"
        enabled: root.firewall.installed && !root.store.busy
        onClicked: if (policyRow.current !== "deny") policyRow.chosen("deny")
      }
    }
  }

  spacing: Style.space(10)

  Item {
    width: parent.width
    height: Math.max(statusColumn.implicitHeight, firewallSwitch.implicitHeight)

    Column {
      id: statusColumn
      anchors.left: parent.left
      anchors.right: firewallSwitch.left
      anchors.rightMargin: Style.space(12)
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(2)

      Text {
        textFormat: Text.PlainText
        text: !root.firewall.installed ? "Firewall not installed" : (root.firewall.enabled ? "Firewall on" : "Firewall off")
        color: root.firewall.enabled ? Colors.accent : root.foreground
        font.family: root.fontFamily
        font.pixelSize: Style.font.body
        font.bold: true
      }

      Text {
        width: parent.width
        wrapMode: Text.WordWrap
        textFormat: Text.PlainText
        text: !root.firewall.installed
          ? "Install ufw to block connections. Monitoring still works."
          : (root.firewall.enabled
            ? "ufw is filtering traffic. " + root.firewall.ruleCount + (root.firewall.ruleCount === 1 ? " rule" : " rules") + "."
            : "Monitoring only. Nothing is being blocked.")
        color: root.dimmed
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
      }
    }

    ToggleSwitch {
      id: firewallSwitch
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      visible: root.firewall.installed
      checked: root.firewall.enabled
      foreground: root.foreground
      enabled: !root.store.busy
      onToggled: root.store.setFirewall(!root.firewall.enabled)
    }
  }

  PolicyRow {
    label: "Outgoing, when no rule matches"
    current: root.firewall.outgoing
    onChosen: function(policy) { root.store.setOutgoing(policy) }
  }

  PolicyRow {
    label: "Incoming, when no rule matches"
    current: root.firewall.incoming
    onChosen: function(policy) { root.store.setIncoming(policy) }
  }

  Text {
    visible: root.store && root.store.actionError !== ""
    width: parent.width
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: root.store ? root.store.actionError : ""
    color: Colors.urgent
    font.family: root.fontFamily
    font.pixelSize: Style.font.caption
  }
}
