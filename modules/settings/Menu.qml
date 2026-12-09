import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs

SettingsPage {
    id: root

    function pushPage(name) {
        StackView.view.pushPage(Qt.resolvedUrl(name), name);
    }

    // The SettingsGroup draws its own row indicators; the menu-level
    // indicator only follows the mixer sliders.
    function _hoverPredicate() {
        if (mixerItem.hoveredSlider) return mixerItem.hoveredSlider;
        return null;
    }

    Item {
        Layout.fillWidth: true
        implicitHeight: 0
        BaseIndicator {
            hoverPredicate: root._hoverPredicate
        }
    }

    ColumnLayout {
        id: mainCol
        Layout.fillWidth: true
        // The option group and the mixer below are separate blocks with
        // the separator's margins between them, so the blocks touch.
        spacing: 0

        SettingsGroup {
            Layout.fillWidth: true

            BaseListItem {
                id: shellFontRow
                leftIcon: "type"
                title: "Font"
                clickable: true
                onClicked: root.pushPage("Font.qml")

                BaseText {
                    text: Preferences.globals.shellFont
                    muted: true
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignRight
                }

                BaseIcon {
                    icon: "chevron-right"
                    color: shellFontRow.hovered ? Globals.colors.text : Globals.colors.muted
                    Behavior on color { BaseMotion { } }
                }
            }

            BaseListItem {
                leftIcon: "layout-grid"
                title: "Scale"

                BaseSegmentedControl {
                    Layout.fillWidth: true
                    model: [
                        { "label": "0.9x", "value": 0 },
                        { "label": "1.0x", "value": 1 },
                        { "label": "1.1x", "value": 2 }
                    ]
                    currentValue: Preferences.globals.scale
                    onActivated: (index, value) => {
                        Preferences.globals.scale = value;
                    }
                }
            }

            BaseListItem {
                leftIcon: "spline"
                title: "Rounding"

                BaseSegmentedControl {
                    Layout.fillWidth: true
                    model: [
                        { "label": "Sharp", "value": "sharp" },
                        { "label": "Soft",  "value": "soft" },
                        { "label": "Round", "value": "round" }
                    ]
                    currentValue: Preferences.globals.rounding
                    onActivated: (index, value) => {
                        Preferences.globals.rounding = value;
                    }
                }
            }

            BaseListItem {
                leftIcon: "droplet"
                title: "Opacity"

                BaseSpinBox {
                    from: 50
                    to: 100
                    stepSize: 5
                    value: Math.round(Preferences.globals.backgroundOpacity * 100)
                    suffix: "%"
                    onValueChanged: Preferences.globals.backgroundOpacity = value / 100.0
                }
            }

            BaseListItem {
                leftIcon: "frame"
                title: "Outline"

                BaseSwitch {
                    checked: Preferences.globals.capsuleOutline
                    onToggled: Preferences.globals.capsuleOutline = checked
                }
            }

            BaseListItem {
                leftIcon: "layers"
                title: "Shadow"

                BaseSwitch {
                    checked: Preferences.globals.shadow
                    onToggled: Preferences.globals.shadow = checked
                }
            }

            BaseListItem {
                leftIcon: "swatch-book"
                title: "Hooks"

                BaseSwitch {
                    checked: Preferences.applications.theming
                    onToggled: {
                        Preferences.applications.theming = checked;
                        if (checked) Theme.runHooks("manual");
                    }
                }
            }

            BaseListItem {
                leftIcon: "panel-top"
                title: "Position"

                BaseSegmentedControl {
                    Layout.fillWidth: true
                    model: [{ "label": "Top", "value": "top" }, { "label": "Bottom", "value": "bottom" }]
                    currentValue: Preferences.bar.position
                    onActivated: (index, value) => {
                        Preferences.bar.position = value;
                    }
                }
            }

            BaseListItem {
                leftIcon: "unfold-vertical"
                title: "Height"

                BaseSpinBox {
                    from: 30
                    to: 100
                    value: Preferences.bar.height
                    suffix: "px"
                    onValueChanged: Preferences.bar.height = value
                }
            }

            BaseListItem {
                leftIcon: "grip-horizontal"
                title: "Margin"

                BaseSpinBox {
                    to: 50
                    value: Preferences.bar.marginTop
                    suffix: "px"
                    onValueChanged: Preferences.bar.marginTop = value
                }
            }

            BaseListItem {
                leftIcon: "layout-grid"
                title: "Workspace Count"
                showSeparator: false

                BaseSpinBox {
                    from: 1
                    to: 20
                    value: Preferences.bar.workspaceCount
                    onValueChanged: Preferences.bar.workspaceCount = value
                }
            }
        }

        BaseSeparator {
            Layout.fillWidth: true
            Layout.topMargin: Globals.geometry.spacing.md
            Layout.bottomMargin: Globals.geometry.spacing.md
        }

        Item {
            id: mixerItem

            Layout.fillWidth: true
            implicitHeight: mixerCol.implicitHeight

            property string source: "output"

            readonly property bool inputActive: mixerItem.source === "input"
            readonly property bool activeMuted: mixerItem.inputActive ? Audio.inputMuted : Audio.muted

            readonly property Item hoveredSlider: {
                if (audioSlider.hovered) return audioSlider;
                if (displaySlider.hovered) return displaySlider;
                return null;
            }

            function _setActiveVolume(val) {
                if (mixerItem.inputActive) Audio.setInputVolume(val);
                else Audio.setVolume(val);
            }

            function _toggleActiveMute() {
                if (mixerItem.inputActive) Audio.toggleInputMute();
                else Audio.toggleMute();
            }

            component SourceIcon: Item {
                id: sourceIcon

                property string primaryIcon: ""
                property string secondaryIcon: ""
                property bool secondary: false
                property int size: Globals.typography.icon.md
                property color color: Globals.colors.text
                property bool muted: false

                signal clicked()
                signal rightClicked()

                implicitWidth: size
                implicitHeight: size

                opacity: muted ? 0.6 : 1.0
                Behavior on opacity { BaseMotion { } }

                BaseIcon {
                    anchors.centerIn: parent
                    width: sourceIcon.size
                    height: sourceIcon.size
                    icon: sourceIcon.primaryIcon
                    size: sourceIcon.size
                    color: sourceIcon.color
                    opacity: sourceIcon.secondary ? 0 : 1
                    scale: sourceIcon.secondary ? 0.8 : 1.0
                    Behavior on opacity { BaseMotion { } }
                    Behavior on scale { BaseMotion { } }
                }

                BaseIcon {
                    anchors.centerIn: parent
                    width: sourceIcon.size
                    height: sourceIcon.size
                    icon: sourceIcon.secondaryIcon
                    size: sourceIcon.size
                    color: sourceIcon.color
                    opacity: sourceIcon.secondary ? 1 : 0
                    scale: sourceIcon.secondary ? 1.0 : 0.8
                    Behavior on opacity { BaseMotion { } }
                    Behavior on scale { BaseMotion { } }
                }

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -Globals.geometry.spacing.xs
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: (mouse) => {
                        if (mouse.button === Qt.RightButton)
                            sourceIcon.rightClicked();
                        else
                            sourceIcon.clicked();
                    }
                }
            }

            ColumnLayout {
                id: mixerCol
                anchors.fill: parent
                // The two separators own all the air in this block, so the
                // sliders touch and both get the same step either side. A gap
                // here would only ever land under the top row and push it
                // high against the rule above.
                spacing: 0

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: Globals.geometry.spacing.sm
                    spacing: Globals.geometry.spacing.md

                    SourceIcon {
                        Layout.alignment: Qt.AlignVCenter
                        size: Globals.typography.icon.md
                        muted: mixerItem.activeMuted
                        secondary: mixerItem.inputActive
                        primaryIcon: Audio.muted ? "volume-off" : "volume-2"
                        secondaryIcon: Audio.inputMuted ? "mic-off" : "mic"
                        onClicked: mixerItem.source = mixerItem.inputActive ? "output" : "input"
                        onRightClicked: mixerItem._toggleActiveMute()
                    }

                    BaseSlider {
                        id: audioSlider

                        Layout.fillWidth: true
                        stepSize: 0.01
                        muted: mixerItem.activeMuted

                        Binding on value {
                            value: mixerItem.inputActive ? Audio.inputVolume : Audio.volume
                            when: !audioSlider.pressed
                            restoreMode: Binding.RestoreBinding
                        }
                        onValueChangedByUser: mixerItem._setActiveVolume(value)
                        onRightClicked: mixerItem._toggleActiveMute()
                    }
                }

                BaseSeparator {
                    Layout.fillWidth: true
                    Layout.topMargin: Globals.geometry.spacing.md
                    Layout.bottomMargin: Globals.geometry.spacing.md
                }

                BaseSlider {
                    id: displaySlider

                    Layout.fillWidth: true
                    Layout.leftMargin: Globals.geometry.spacing.sm
                    iconSize: Globals.typography.icon.md
                    iconGap: Globals.geometry.spacing.md
                    icon: "sun"
                    stepSize: 0.01

                    Binding on value {
                        value: Display.brightness
                        when: !displaySlider.pressed
                        restoreMode: Binding.RestoreBinding
                    }
                    onValueChangedByUser: Display.setBrightness(value)
                }
            }
        }

    }
}
