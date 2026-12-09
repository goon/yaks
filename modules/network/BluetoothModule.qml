import QtQuick
import QtQuick.Layouts
import Quickshell
import qs

// Standalone host for the Bluetooth page: the same scroll/clamp shell
// Settings gives its stack pages, without the stack. Opened from the strip icon.
FocusScope {
    id: root

    readonly property var popupWindow: Window.window

    implicitWidth: 400

    readonly property real maxHeight: (root.popupWindow && root.popupWindow.screen)
        ? Math.min(860, root.popupWindow.screen.height * 0.9 - 40)
        : 760

    implicitHeight: Math.min(maxHeight, mainCol.implicitHeight)

    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_Escape) {
            Modules.closeAll();
            event.accepted = true;
        }
    }

    BaseContainer {
        id: mainCol
        anchors.fill: parent

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            implicitHeight: pageHost.implicitHeight

            Item {
                anchors.fill: parent

                BaseScrolling {
                    id: contentScroller

                    anchors.fill: parent
                    clip: true
                    implicitHeight: 0

                    Item {
                        id: pageHost

                        width: contentScroller.availableWidth
                        implicitHeight: pageLoader.item ? pageLoader.item.implicitHeight : 0

                        Loader {
                            id: pageLoader

                            anchors.fill: parent
                            source: Qt.resolvedUrl("NetworkBluetooth.qml")
                        }
                    }
                }
            }
        }
    }
}
