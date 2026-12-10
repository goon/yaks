import QtQuick
import QtQuick.Layouts
import qs

// Header row both device pages (wifi, bluetooth) open with: a BaseListItem
// whose title/subtitle the caller fills, a scan button that spins
// while a scan runs, and a power switch. Only those bindings and the callbacks
// differ between the pages, so they are the whole API — everything else is
// shared so the two cannot drift apart.
// `powered` is separate from Item.enabled: the switch must stay clickable
// while the radio is off to turn it back on.
BaseListItem {
    id: root

    required property bool powered
    required property bool scanning
    property int spinMs: 1000

    // Controls need only ~72px; the 0.5 default would squeeze the subtitle.
    controlWidthRatio: 0.25

    // Match the device rows' lg inset so title and switch align with them.
    Layout.leftMargin: Globals.geometry.spacing.lg
    Layout.rightMargin: Globals.geometry.spacing.lg

    signal scanClicked()
    signal toggleClicked()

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
