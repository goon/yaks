import ".."
import QtQuick
import QtQuick.Layouts
import qs

Rectangle {
    id: root

    // ── STANDARD PROPERTIES ───────────────────────────────────────────
    property string text: ""
    property string icon: ""
    property color iconColor: {
        return (root.pressed || root.containsMouse) ? Globals.colors.primary : Globals.colors.text;
    }
    property int size: Globals.typography.icon.md
    property real iconRotation: 0
    property int weight: Globals.typography.weight.normal
    property color hoverColor: "transparent"
    property bool hoverEnabled: true
    // Caller-driven hover box for contexts where this button's MouseArea
    // never sees hover (e.g. the StatusWing); box only, never tints the icon.
    property bool forceHover: false
    property int paddingHorizontal: text !== "" ? Globals.geometry.spacing.lg : Globals.geometry.spacing.sm
    property int paddingVertical: Globals.geometry.spacing.sm

    // ── STATE PROXIES ─────────────────────────────────────────────────
    readonly property bool containsMouse: mouseArea.containsMouse
    readonly property bool pressed: mouseArea.pressed

    // ── SIGNALS ───────────────────────────────────────────────────────
    signal clicked()

    radius: Globals.shape.sm
    color: "transparent"
    
    implicitWidth: childrenLayout.implicitWidth + (root.paddingHorizontal * 2)
    implicitHeight: childrenLayout.implicitHeight + (root.paddingVertical * 2)
    scale: pressed ? 0.98 : 1.0

    Behavior on scale { BaseMotion { duration: Globals.motion.hover } }

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: root.hoverEnabled && (mouseArea.containsMouse || root.forceHover) ? root.hoverColor : "transparent"

        Behavior on color { BaseMotion { duration: Globals.motion.hover } }
    }

    RowLayout {
        id: childrenLayout
        anchors.centerIn: parent
        spacing: root.text !== "" && root.icon !== "" ? Globals.geometry.spacing.sm : 0

        BaseIcon {
            icon: root.icon
            color: root.iconColor
            size: root.size
            rotation: root.iconRotation
            visible: root.icon !== ""
        }

        BaseText {
            text: root.text
            color: root.iconColor
            weight: root.weight
            visible: root.text !== ""
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: (mouse) => {
            if (mouse.button === Qt.LeftButton)
                root.clicked();
        }
    }
}
