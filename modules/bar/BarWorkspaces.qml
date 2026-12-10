import "../../../components"
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs

Item {
    id: root

    readonly property int _waveMs: 2000

    // Bound by Bar's shared 100 ms tick (see Bar.qml).
    property int _stepTick: 0

    // Compositor.workspaces already builds a 1..workspaceCount slot list;
    // it now also reacts to Preferences.bar.workspaceCountChanged via Compositor.qml.
    readonly property var workspaces: Compositor.workspaces || []
    readonly property int activeWorkspaceId: localActiveId !== -1 ? localActiveId : Compositor.activeWorkspaceId
    property int localActiveId: -1

    // Instantly sync local state when the compositor's event arrives
    Connections {
        target: Compositor
        function onActiveWorkspaceIdChanged() {
            if (Compositor.activeWorkspaceId === localActiveId) {
                localActiveId = -1;
            }
        }
    }

    // Timer to reset local state if the event never arrives (safety fallback)
    Timer {
        id: syncTimer
        interval: 1000
        onTriggered: localActiveId = -1
    }

    Layout.fillWidth: false
    implicitHeight: capsuleRoot.itemHeight
    readonly property int _staticWidth: {
        var count = root.workspaces ? root.workspaces.length : 0;
        if (count === 0) return 0;
        return (count - 1) * 16 + 28;
    }
    implicitWidth: _staticWidth

    Item {
        id: layout

        anchors.fill: parent

        readonly property int activeIndex: {
            for (var i = 0; i < root.workspaces.length; i++) {
                var ws = root.workspaces[i];
                if (ws.id === root.activeWorkspaceId || (root.activeWorkspaceId === -1 && ws.isFocused)) {
                    return i;
                }
            }
            return -1;
        }

        Repeater {
            model: root.workspaces

            Item {
                id: indicator

                readonly property bool isActive: index === layout.activeIndex
                readonly property bool hasWindows: modelData.hasWindows

                // The active-indicator wave, stepped by Bar's shared tick
                // instead of two infinite ColorAnimations: at 160 Hz the
                // animations repainted the capsule every vsync forever. A
                // 2000 ms sine sampled at 10 fps is indistinguishable.
                property real _wavePhase: 0
                readonly property color _waveTop: Globals.colors.accentTop
                readonly property color _waveBottom: Globals.colors.accentBottom

                function _applyWave() {
                    const f = 0.5 - 0.5 * Math.cos(2 * Math.PI * _wavePhase);
                    const t = _waveTop, b = _waveBottom;
                    gs1.color = Qt.rgba(t.r + (b.r - t.r) * f, t.g + (b.g - t.g) * f, t.b + (b.b - t.b) * f, 1);
                    gs2.color = Qt.rgba(t.r + (b.r - t.r) * (1 - f), t.g + (b.g - t.g) * (1 - f), t.b + (b.b - t.b) * (1 - f), 1);
                }

                onIsActiveChanged: {
                    if (isActive) { _wavePhase = 0; _applyWave(); }
                    else { fadeGs1.start(); fadeGs2.start(); }
                }

                Connections {
                    target: root
                    function on_StepTickChanged() {
                        if (!indicator.isActive) return;
                        indicator._wavePhase = (indicator._wavePhase + 100 / (2 * root._waveMs)) % 1;
                        indicator._applyWave();
                    }
                }

                readonly property real targetWidth: isActive ? 28 : 8
                readonly property real targetX: (layout.activeIndex !== -1 && index > layout.activeIndex) ? (index * 16 + 20) : (index * 16)

                height: capsuleRoot.itemHeight
                width: targetWidth
                x: targetX
                y: 0

                opacity: isActive ? 1.0 : (mouseArea.containsMouse ? 1.0 : (hasWindows ? 0.6 : 0.2))

                Behavior on width {
                    BaseMotion { }
                }
                Behavior on x {
                    BaseMotion { }
                }
                Behavior on opacity {
                    BaseMotion { }
                }

                MouseArea {
                    id: mouseArea

                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton
                    onClicked: () => {
                        root.localActiveId = modelData.id;
                        syncTimer.restart();
                        Compositor.switchToWorkspace(modelData.id);
                    }
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width
                    height: 8
                    radius: height / 2

                    // Gradient fills the rounded shape — no clipping needed.
                    // Top-lit bevel, same shape as the capsule gradient. Two
                    // stops, not a band: at 8px tall the band is invisible, and
                    // binding a third stop to an animated one warns every frame.
                    gradient: Gradient {
                        orientation: Gradient.Vertical
                        GradientStop { id: gs1; position: 0.0; color: Globals.colors.text }
                        GradientStop { id: gs2; position: 1.0; color: Globals.colors.text }
                    }

                    // Wave driver: gs1 runs accentTop → accentBottom → accentTop
                    // over 2×_waveMs (gs2 opposite phase, see _applyWave),
                    // advanced by the delegate's Connections on root._stepTick.
                    // While the bar face is hidden behind a popout the tick
                    // stops, colours stay mid-wave, and it resumes on return.

                    // Fade back to solid text colour when deactivated
                    ColorAnimation { id: fadeGs1; target: gs1; property: "color"; to: Globals.colors.text; duration: Globals.motion.hover }
                    ColorAnimation { id: fadeGs2; target: gs2; property: "color"; to: Globals.colors.text; duration: Globals.motion.hover }
                }
            }
        }
    }

}
