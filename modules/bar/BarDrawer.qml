import QtQuick
import QtQuick.Layouts
import qs

Item {
    id: root

    required property real capsulePad

    property int hoveredIcon: -1

    function hitIcon(px, py) {
        for (var i = 0; i < buttons.children.length; i++) {
            var c = buttons.children[i];
            if (px >= buttons.x + c.x && px < buttons.x + c.x + c.width
                && py >= buttons.y + c.y && py < buttons.y + c.y + c.height)
                return i;
        }
        return -1;
    }

    implicitWidth: buttons.implicitWidth + root.capsulePad
    implicitHeight: buttons.implicitHeight

    RowLayout {
        id: buttons

        anchors.right: parent.right
        anchors.rightMargin: root.capsulePad
        anchors.verticalCenter: parent.verticalCenter
        width: implicitWidth
        height: implicitHeight
        spacing: Globals.geometry.spacing.md

        Item {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: wifiGlyph.implicitWidth + (Globals.geometry.spacing.sm * 2)
            implicitHeight: wifiGlyph.implicitHeight + (Globals.geometry.spacing.xs * 2)

            scale: wifiMouseArea.pressed ? 0.98 : 1.0
            Behavior on scale { BaseMotion { duration: Globals.motion.hover } }

            Rectangle {
                anchors.fill: parent
                radius: Globals.shape.sm
                color: root.hoveredIcon === 0 ? Globals.colors.hover : "transparent"
                Behavior on color { BaseMotion { duration: Globals.motion.hover } }
            }

            NetworkGlyph {
                id: wifiGlyph

                anchors.centerIn: parent
                implicitWidth: 22 * Globals.shellScale
                implicitHeight: 22 * Globals.shellScale
                level: Network.signalStrength / 100
                on: Network.wifiEnabled
            }

            MouseArea {
                id: wifiMouseArea

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Modules.toggleModule("network")
            }
        }

        BaseButton {
            Layout.alignment: Qt.AlignVCenter
            icon: Bluetooth.powered ? "bluetooth" : "bluetooth-off"
            size: Globals.typography.icon.md
            paddingHorizontal: Globals.geometry.spacing.sm
            paddingVertical: Globals.geometry.spacing.xs
            opacity: Bluetooth.powered ? 1 : 0.55
            iconColor: Globals.colors.text
            hoverColor: Globals.colors.hover
            forceHover: root.hoveredIcon === 1
            onClicked: Modules.toggleModule("bluetooth")
        }

        BaseButton {
            Layout.alignment: Qt.AlignVCenter
            icon: "audio-lines"
            size: Globals.typography.icon.md
            paddingHorizontal: Globals.geometry.spacing.sm
            paddingVertical: Globals.geometry.spacing.xs
            opacity: Equalizer.enabled ? 1 : 0.55
            iconColor: Globals.colors.text
            hoverColor: Globals.colors.hover
            forceHover: root.hoveredIcon === 2
            onClicked: Modules.toggleModule("equalizer")
        }

        Item {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: bellBox.implicitWidth + (Globals.geometry.spacing.sm * 2)
            implicitHeight: bellBox.implicitHeight + (Globals.geometry.spacing.xs * 2)

            scale: dndMouseArea.pressed ? 0.98 : 1.0
            Behavior on scale { BaseMotion { duration: Globals.motion.hover } }

            Rectangle {
                anchors.fill: parent
                radius: Globals.shape.sm
                color: root.hoveredIcon === 3 ? Globals.colors.hover : "transparent"
                Behavior on color { BaseMotion { duration: Globals.motion.hover } }
            }

            Item {
                id: bellBox

                anchors.centerIn: parent
                implicitWidth: Globals.typography.icon.md
                implicitHeight: Globals.typography.icon.md

                readonly property bool dnd: Preferences.notifications.mode === 1

                BaseIcon {
                    anchors.centerIn: parent
                    icon: "bell"
                    size: Globals.typography.icon.md
                    color: Globals.colors.text
                    opacity: parent.dnd ? 0 : 1
                    rotation: parent.dnd ? -180 : 0
                    scale: parent.dnd ? 0.3 : 1
                    Behavior on opacity { BaseMotion {} }
                    Behavior on rotation { BaseMotion {} }
                    Behavior on scale { BaseMotion {} }
                }

                BaseIcon {
                    anchors.centerIn: parent
                    icon: "bell-off"
                    size: Globals.typography.icon.md
                    color: Globals.colors.text
                    opacity: parent.dnd ? 1 : 0
                    rotation: parent.dnd ? 0 : 180
                    scale: parent.dnd ? 1 : 0.3
                    Behavior on opacity { BaseMotion {} }
                    Behavior on rotation { BaseMotion {} }
                    Behavior on scale { BaseMotion {} }
                }
            }

            MouseArea {
                id: dndMouseArea

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Preferences.notifications.mode = bellBox.dnd ? 0 : 1
            }
        }

        BaseButton {
            Layout.alignment: Qt.AlignVCenter
            icon: "settings"
            size: Globals.typography.icon.md
            paddingHorizontal: Globals.geometry.spacing.sm
            paddingVertical: Globals.geometry.spacing.xs
            iconColor: Globals.colors.text
            hoverColor: Globals.colors.hover
            forceHover: root.hoveredIcon === 4
            onClicked: Modules.toggleSettings()
        }
    }
}
