import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs

SettingsPage {
    id: root

    ColumnLayout {
        id: mainLayout
        Layout.fillWidth: true
        spacing: Globals.geometry.spacing.sm

        NetworkHeader {
            title: "Wi-Fi"
            subtitle: !Network.wifiEnabled ? "Off"
                : Network.connected ? "Connected to " + Network.ssid
                : "Not connected"
            powered: Network.wifiEnabled
            scanning: Network.scanning
            onScanClicked: Network.toggleScan()
            onToggleClicked: Network.toggleWifi()
        }

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: visible ? 64 : 0
            visible: Network.wifiEnabled && wifiListSection.allNetworksList.length === 0
            clip: true

            BaseText {
                anchors.centerIn: parent
                text: "Searching networks..."
                muted: true
            }
        }
        Item {
            id: wifiListSection
            Layout.fillWidth: true
            implicitHeight: childCol.implicitHeight
            clip: true
            visible: Network.wifiEnabled && allNetworksList.length > 0

            readonly property var allNetworksList: {
                var list = [];
                for (var i = 0; i < Network.availableNetworks.length; i++) {
                    var net = Network.availableNetworks[i];
                    if (net.known || net.active || net.secured) list.push(net);
                }
                list.sort(function(a, b) {
                    if (a.active && !b.active) return -1;
                    if (!a.active && b.active) return 1;
                    if (a.known && !b.known) return -1;
                    if (!a.known && b.known) return 1;
                    return b.signal - a.signal;
                });
                return list;
            }

            readonly property var connectedList: allNetworksList.filter(function(n) { return n.active })
            readonly property var nearbyList: allNetworksList.filter(function(n) { return !n.active })

            ColumnLayout {
                id: childCol
                anchors.left: parent.left
                anchors.right: parent.right
                spacing: 0
                Layout.fillWidth: true

                Repeater {
                    model: wifiListSection.connectedList
                    delegate: wifiDelegate
                }

                Repeater {
                    id: deviceRepeater
                    model: wifiListSection.nearbyList
                    delegate: wifiDelegate
                }
            }
        }

    }

    Component {
        id: wifiDelegate

        NetworkDevice {
            deviceType: "wifi"
            property bool isPendingConnect: Network.pendingConnectSsid === modelData.ssid
            property bool isPendingDisconnect: Network.pendingDisconnectSsid === modelData.ssid
            property bool isPendingForget: Network.pendingForgetSsid === modelData.ssid

            title: modelData.ssid

            subtitle: {
                if (isPendingConnect) return "Connecting...";
                if (isPendingDisconnect) return "Disconnecting...";
                if (isPendingForget) return "Forgetting...";
                if (modelData.active) return Network.linkDetail;
                return "";
            }

            isSecured: modelData.secured
            isKnown: modelData.known || modelData.active || isPendingConnect
            isConnected: modelData.active || isPendingConnect

            glyph: Component {
                NetworkGlyph {
                    level: modelData.signal / 100
                    on: Network.wifiEnabled
                }
            }

            onConnectClicked: (password) => Network.connect(modelData.ssid, password)
            onDisconnectClicked: Network.disconnect()
            onActionClicked: Network.connect(modelData.ssid, "")
            onForgetClicked: Network.forget(modelData.ssid)
        }
    }
}
