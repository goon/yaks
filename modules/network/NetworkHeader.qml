import QtQuick
import QtQuick.Layouts
import qs

// Header row both device pages (wifi, bluetooth) open with: a title, a scan
// button that spins while a scan runs, and a power switch. Callers fill
// title/powered/scanning; the rest is shared so the two pages cannot drift
// apart. `powered` is separate from Item.enabled: the switch must stay
// clickable while the radio is off to turn it back on.
Item {
    id: root

    required property string title
    required property bool powered
    required property bool scanning
    property int spinMs: 1000

    signal scanClicked()
    signal toggleClicked()

    // Match the device rows' lg inset so title and switch align with them.
    Layout.fillWidth: true
    Layout.leftMargin: Globals.geometry.spacing.lg
    Layout.rightMargin: Globals.geometry.spacing.lg
    implicitWidth: headerRow.implicitWidth

    implicitHeight: headerRow.implicitHeight + Globals.geometry.spacing.md * 2

    RowLayout {
        id: headerRow

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: Globals.geometry.spacing.sm

        BaseText {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            text: root.title
            pixelSize: Globals.typography.size.lg
            weight: Globals.typography.weight.demi
            elide: Text.ElideRight
            wrapMode: Text.NoWrap
        }

        RowLayout {
            Layout.alignment: Qt.AlignVCenter
            spacing: Globals.geometry.spacing.xs

            BaseButton {
                id: refreshButton

                icon: "refresh-cw"
                width: Globals.dimensions.controlHeightSmall
                height: Globals.dimensions.controlHeightSmall
                hoverColor: Globals.colors.hover
                enabled: root.powered
                opacity: root.powered ? 1 : 0.4
                onClicked: root.scanClicked()

                Behavior on opacity { BaseMotion { } }

                NumberAnimation {
                    target: refreshButton
                    property: "iconRotation"
                    from: 0; to: 360
                    duration: root.spinMs
                    loops: Animation.Infinite
                    running: root.scanning && root.powered
                }
            }

            BaseSwitch {
                checked: root.powered
                onToggled: root.toggleClicked()
            }
        }
    }

    BaseSeparator {
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
    }
}
