import QtQuick
import QtQuick.Layouts
import Quickshell
import qs

// The island's default face — what the capsule shows when nothing else is
// open. It measures and hosts the three bar components; it draws nothing itself
// and it is never loaded or evicted, unlike every registry module. Lives here,
// beside the components it names, so the bare filenames in resolveComponentSource
// resolve against this folder.
Item {
    id: bar

    // The capsule inset, owned by Capsule and passed in so the bar lines up
    // with every other module without reaching into Globals for it.
    required property real capsulePad

    implicitHeight: Preferences.bar.height
    implicitWidth: (contentLayout.implicitWidth || 0) + (capsulePad * 2)

    readonly property real horizontalSpacing: Globals.geometry.spacing.lg

    // One shared 10 fps tick for the bar's ambient motion (weather bob,
    // workspace wave), bound into each component below. A single Timer means
    // both dirty the same frame — one commit per tick instead of two — and
    // it stops outright while the capsule shows a popout (opacity 0).
    property int _stepTick: 0

    Timer {
        interval: 100
        repeat: true
        running: bar.opacity > 0.01
        onTriggered: bar._stepTick++
    }

    // Fixed left-to-right order of the bar components. Not user-reorderable.
    readonly property var componentOrder: ["weather", "workspaces", "clock"]

    function resolveComponentSource(name) {
        const map = {
            "workspaces": Qt.resolvedUrl("BarWorkspaces.qml"),
            "clock": Qt.resolvedUrl("BarClock.qml"),
            "weather": Qt.resolvedUrl("BarWeather.qml"),
        };
        return map[name] || "";
    }

    // Below the layout so component clicks win; empty gaps land here.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        onClicked: Modules.toggleSettings()
    }

    RowLayout {
        id: contentLayout

        anchors.verticalCenter: parent.verticalCenter
        anchors.horizontalCenter: parent.horizontalCenter
        height: implicitHeight
        width: mainContent.implicitWidth
        spacing: horizontalSpacing

        RowLayout {
            id: mainContent
            Layout.alignment: Qt.AlignCenter | Qt.AlignVCenter
            spacing: horizontalSpacing

            Repeater {
                model: bar.componentOrder

                RowLayout {
                    id: componentLayout
                    Layout.alignment: Qt.AlignVCenter
                    spacing: horizontalSpacing

                    BaseSeparator {
                        visible: index > 0
                        orientation: BaseSeparator.Vertical
                        Layout.fillHeight: false
                        Layout.preferredHeight: 22
                        Layout.preferredWidth: 1
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Loader {
                        id: componentLoader

                        Layout.alignment: Qt.AlignVCenter
                        source: bar.resolveComponentSource(modelData)

                        Binding {
                            target: componentLoader.item
                            property: "_stepTick"
                            value: bar._stepTick
                            when: componentLoader.item !== null
                        }
                    }
                }
            }
        }
    }
}
