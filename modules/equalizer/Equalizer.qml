pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs

/**
 * Equalizer popout: output keyed profiles, ten bands, bass/treble shelves and
 * the device / AutoEQ dropdowns. All state lives in the `Equalizer` singleton;
 * this panel is the view and the keyboard target (`Binds` drives the faders).
 */
BaseContainer {
    id: root

    implicitWidth: 480 * Globals.shellScale
    focus: true

    readonly property var labels: ["31", "62", "125", "250", "500", "1k", "2k", "4k", "8k", "16k"]
    readonly property var presetModel: [
        { label: "Flat",   value: "Flat" },
        { label: "Bass",   value: "Bass" },
        { label: "Vocals", value: "Vocals" },
        { label: "Cinema", value: "Cinema" },
        { label: "Gaming", value: "Gaming" }
    ]
    readonly property var presetOptions: root.presetModel.map(p => ({
        label: p.label + (Equalizer.overridden && Equalizer.current.preset === p.value ? " •" : ""),
        value: p.value
    }))

    property int focusIndex: -1

    // Volume row state: the icon toggles the slider between output and input.
    property string volumeSource: "output"
    readonly property bool volumeInputActive: root.volumeSource === "input"
    readonly property bool volumeMuted: root.volumeInputActive ? Audio.inputMuted : Audio.muted

    function _setActiveVolume(val) {
        if (root.volumeInputActive) Audio.setInputVolume(val);
        else Audio.setVolume(val);
    }

    function _toggleActiveMute() {
        if (root.volumeInputActive) Audio.toggleInputMute();
        else Audio.toggleMute();
    }

    function opening() {
        outputDropdown.open = false;
        inputDropdown.open = false;
        aeqDropdown.open = false;
        root.focusIndex = -1;
    }

    onRightClicked: {
        if (outputDropdown.open || inputDropdown.open || aeqDropdown.open) {
            outputDropdown.open = false;
            inputDropdown.open = false;
            aeqDropdown.open = false;
        } else {
            Modules.closeAll();
        }
    }

    function _restoreFocus() {
        if (!outputDropdown.open && !inputDropdown.open && !aeqDropdown.open)
            Qt.callLater(function() { root.forceActiveFocus(); });
    }

    /** Menus own the arrows while open; otherwise the bands do. */
    function handleKey(event) {
        const dd = outputDropdown.open ? outputDropdown
                 : (inputDropdown.open ? inputDropdown
                 : (aeqDropdown.open ? aeqDropdown : null));
        if (dd) {
            if (event.key === Qt.Key_Escape) {
                dd.close();
                event.accepted = true;
            } else if (event.key === Qt.Key_Up) {
                dd.moveSelection(-1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Down) {
                dd.moveSelection(1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                dd.activate();
                event.accepted = true;
            }
            return;
        }

        if (!Equalizer.enabled) return;

        if (event.key === Qt.Key_Left) {
            root.moveFocus(-1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Right) {
            root.moveFocus(1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Up) {
            root.stepFocused(0.5);
            event.accepted = true;
        } else if (event.key === Qt.Key_Down) {
            root.stepFocused(-0.5);
            event.accepted = true;
        } else if (event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace) {
            root.resetFocused();
            event.accepted = true;
        }
    }

    /** Move band focus by `dir`, wrapping; a fresh focus lands on the first or last band. */
    function moveFocus(dir) {
        root.focusIndex = root.focusIndex < 0 ? (dir > 0 ? 0 : 9)
                                              : (root.focusIndex + dir + 10) % 10;
    }

    /** Nudge the focused band by `db` dB. No-op with no band focused. */
    function stepFocused(db) {
        if (root.focusIndex >= 0 && root.focusIndex < 10)
            Equalizer.setBand(root.focusIndex, (Equalizer.current.bands[root.focusIndex] || 0) + db);
    }

    function resetFocused() {
        if (root.focusIndex >= 0)
            Equalizer.setBand(root.focusIndex, 0);
    }

    component BandFader: Item {
        id: band
        required property int index

        readonly property real db: Equalizer.current.bands[band.index] || 0
        readonly property bool lit: root.focusIndex === band.index || drag.pressed
        readonly property real trackH: 120 * Globals.shellScale
        readonly property real tickY: (1 - (band.db + Equalizer.range) / (2 * Equalizer.range)) * band.trackH

        height: 168 * Globals.shellScale

        HoverHandler {
            onHoveredChanged: {
                if (hovered)
                    root.focusIndex = band.index;
                else if (root.focusIndex === band.index)
                    root.focusIndex = -1;
            }
        }

        BaseText {
            id: dbLabel
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            text: (band.db > 0 ? "+" : "") + (Math.round(band.db * 10) / 10)
            color: band.lit ? Globals.colors.text
                            : (band.db !== 0 ? Globals.colors.muted : Globals.colors.faint)
            pixelSize: Globals.typography.size.sm
            weight: Globals.typography.weight.demi
        }

        Item {
            id: track
            anchors.top: dbLabel.bottom
            anchors.topMargin: Globals.geometry.spacing.xs
            anchors.horizontalCenter: parent.horizontalCenter
            width: 28 * Globals.shellScale
            height: band.trackH

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 3 * Globals.shellScale
                height: parent.height
                radius: width / 2
                color: Globals.colors.well
            }

            Rectangle {
                anchors.centerIn: parent
                width: 12 * Globals.shellScale
                height: Globals.geometry.borderWidth.hair
                color: Globals.colors.border
            }

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 3 * Globals.shellScale
                radius: width / 2
                y: Math.min(band.tickY, band.trackH / 2)
                height: Math.abs(band.tickY - band.trackH / 2)
                color: Globals.colors.primary
                Behavior on y { enabled: !drag.pressed; BaseMotion { } }
                Behavior on height { enabled: !drag.pressed; BaseMotion { } }
            }

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: band.tickY - height / 2
                width: 14 * Globals.shellScale
                height: 3 * Globals.shellScale
                radius: height / 2
                color: Globals.colors.primary
                scale: band.lit ? 1.15 : 1.0
                Behavior on scale { BaseMotion { duration: Globals.motion.hover } }
                Behavior on y { enabled: !drag.pressed; BaseMotion { } }
            }

            MouseArea {
                id: drag
                anchors.fill: parent
                anchors.margins: -Globals.geometry.spacing.sm
                preventStealing: true
                cursorShape: Qt.PointingHandCursor

                function setFromY(my) {
                    const t = Math.max(0, Math.min(1, (my - Globals.geometry.spacing.sm) / band.trackH));
                    Equalizer.setBand(band.index, (1 - 2 * t) * Equalizer.range);
                }

                onPressed: (mouse) => setFromY(mouse.y)
                onPositionChanged: (mouse) => { if (pressed) setFromY(mouse.y); }
                onDoubleClicked: Equalizer.setBand(band.index, 0)
                onWheel: (wheel) => Equalizer.setBand(band.index, band.db + (wheel.angleDelta.y > 0 ? 0.5 : -0.5))
            }
        }

        BaseText {
            anchors.top: track.bottom
            anchors.topMargin: Globals.geometry.spacing.xs
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.labels[band.index]
            color: band.lit ? Globals.colors.text : Globals.colors.faint
            pixelSize: Globals.typography.size.sm
            weight: Globals.typography.weight.demi
        }
    }

    component Shelf: ColumnLayout {
        id: shelf

        property string label: ""
        property real value: 0
        property real from: -Equalizer.range
        property real to: Equalizer.range
        property real stepSize: 0.5
        property bool signed: true
        property string suffix: ""
        signal moved(real v)

        spacing: Globals.geometry.spacing.sm

        RowLayout {
            Layout.fillWidth: true
            spacing: Globals.geometry.spacing.xs

            BaseText {
                Layout.fillWidth: true
                text: shelf.label
                pixelSize: Globals.typography.size.sm
                weight: Globals.typography.weight.demi
                color: Globals.colors.muted
            }

            BaseText {
                text: (shelf.signed && shelf.value > 0 ? "+" : "")
                    + (Math.round(shelf.value * 10) / 10) + shelf.suffix
                pixelSize: Globals.typography.size.sm
                color: Globals.colors.muted
            }
        }

        BaseSlider {
            id: slider

            Layout.fillWidth: true
            from: shelf.from
            to: shelf.to
            stepSize: shelf.stepSize

            Binding on value {
                value: shelf.value
                when: !slider.pressed
                restoreMode: Binding.RestoreBinding
            }
            onValueChangedByUser: shelf.moved(slider.value)
        }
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

    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: Globals.geometry.spacing.sm
        spacing: Globals.geometry.spacing.md

        SourceIcon {
            Layout.alignment: Qt.AlignVCenter
            size: Globals.typography.icon.md
            muted: root.volumeMuted
            secondary: root.volumeInputActive
            primaryIcon: Audio.muted ? "volume-off" : "volume-2"
            secondaryIcon: Audio.inputMuted ? "mic-off" : "mic"
            onClicked: root.volumeSource = root.volumeInputActive ? "output" : "input"
            onRightClicked: root._toggleActiveMute()
        }

        BaseSlider {
            id: volumeSlider

            Layout.fillWidth: true
            stepSize: 0.01
            muted: root.volumeMuted

            Binding on value {
                value: root.volumeInputActive ? Audio.inputVolume : Audio.volume
                when: !volumeSlider.pressed
                restoreMode: Binding.RestoreBinding
            }
            onValueChangedByUser: root._setActiveVolume(value)
            onRightClicked: root._toggleActiveMute()
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Globals.geometry.spacing.md
        z: 21

        BaseText {
            text: "OUTPUT"
            Layout.preferredWidth: 60 * Globals.shellScale
            color: Globals.colors.faint
            pixelSize: Globals.typography.size.xs
            weight: Globals.typography.weight.demi
            font.letterSpacing: 1.6 * Globals.shellScale
        }

        BaseDropdown {
            id: outputDropdown

            Layout.fillWidth: true
            fieldHeight: 34 * Globals.shellScale
            model: Equalizer.outputSinks
            value: Equalizer.sink
            placeholder: "No output"
            onPicked: (node) => Equalizer.setSink(node)
            onOpenChanged: {
                if (open) {
                    inputDropdown.open = false;
                    aeqDropdown.open = false;
                    root.forceActiveFocus();
                }
                root._restoreFocus();
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Globals.geometry.spacing.md
        z: 20

        BaseText {
            text: "INPUT"
            Layout.preferredWidth: 60 * Globals.shellScale
            color: Globals.colors.faint
            pixelSize: Globals.typography.size.xs
            weight: Globals.typography.weight.demi
            font.letterSpacing: 1.6 * Globals.shellScale
        }

        BaseDropdown {
            id: inputDropdown

            Layout.fillWidth: true
            fieldHeight: 34 * Globals.shellScale
            model: Equalizer.inputSources
            value: Equalizer.source
            placeholder: "No input"
            onPicked: (node) => Equalizer.setSource(node)
            onOpenChanged: {
                if (open) {
                    outputDropdown.open = false;
                    aeqDropdown.open = false;
                    root.forceActiveFocus();
                }
                root._restoreFocus();
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Globals.geometry.spacing.md

        BaseIcon {
            Layout.alignment: Qt.AlignVCenter
            icon: Equalizer.enabled ? "audio-lines" : "audio-lines-off"
            size: Globals.typography.icon.md
            color: Globals.colors.muted
        }

        BaseText {
            Layout.fillWidth: true
            text: "EQUALIZER"
            color: Globals.colors.muted
            pixelSize: Globals.typography.size.md
            weight: Globals.typography.weight.demi
            font.letterSpacing: 1.6 * Globals.shellScale
        }

        BaseSwitch {
            checked: Equalizer.enabled
            onToggled: {
                Equalizer.setEnabled(checked);
                if (!checked) {
                    aeqDropdown.open = false;
                    root.focusIndex = -1;
                }
            }
        }
    }

    Item {
        Layout.fillWidth: true
        implicitHeight: eqControls.implicitHeight

        ColumnLayout {
            id: eqControls
            width: parent.width
            spacing: Globals.geometry.spacing.md
            opacity: Equalizer.enabled ? 1 : 0.5
            Behavior on opacity { BaseMotion { } }

            BaseSegmentedControl {
                id: presetControl
                Layout.fillWidth: true
                model: root.presetOptions
                Binding on currentValue {
                    value: Equalizer.current.preset || "Flat"
                    restoreMode: Binding.RestoreBinding
                }
                onActivated: (index, value) => {
                    Equalizer.setPreset(value);
                }
            }

            Item {
                Layout.fillWidth: true
                implicitHeight: bandsRow.height

                Row {
                    id: bandsRow
                    width: parent.width

                    Repeater {
                        model: 10

                        BandFader {
                            width: bandsRow.width / 10
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Globals.geometry.spacing.lg

                Shelf {
                    Layout.fillWidth: true
                    label: "Bass"
                    suffix: " dB"
                    value: Equalizer.current.bass || 0
                    onMoved: (v) => Equalizer.setShelf("bass", v)
                }

                Shelf {
                    Layout.fillWidth: true
                    label: "Treble"
                    suffix: " dB"
                    value: Equalizer.current.treble || 0
                    onMoved: (v) => Equalizer.setShelf("treble", v)
                }

                Shelf {
                    Layout.fillWidth: true
                    label: "Widen"
                    from: 0
                    to: 100
                    stepSize: 1
                    signed: false
                    suffix: "%"
                    value: Equalizer.current.widen || 0
                    onMoved: (v) => Equalizer.setWiden(v)
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Globals.geometry.spacing.md

                BaseText {
                    text: "PROFILE"
                    Layout.preferredWidth: 60 * Globals.shellScale
                    color: Globals.colors.faint
                    pixelSize: Globals.typography.size.xs
                    weight: Globals.typography.weight.demi
                    font.letterSpacing: 1.6 * Globals.shellScale
                }

                BaseDropdown {
                    id: aeqDropdown

                    Layout.fillWidth: true
                    fieldHeight: 34 * Globals.shellScale
                    openUp: true
                    showChevron: false
                    searchable: true
                    placeholder: "Search headphones, e.g. HD 660S"
                    clearable: Equalizer.current.autoeq !== null && Equalizer.current.autoeq !== undefined
                    model: Equalizer.searchAeq(aeqDropdown.query)
                    value: Equalizer.current.autoeq
                    label: function(v) { return v ? v.name : ""; }
                    description: function(v) { return v ? v.by : ""; }
                    emptyText: Equalizer.aeqLoading ? "Loading the headphone list..."
                        : (Equalizer.aeqError ? Equalizer.aeqError
                            : (aeqDropdown.query.length ? "No matches" : ""))
                    onPicked: (entry) => Equalizer.pickAeq(entry)
                    onCleared: Equalizer.clearAeq()
                    onOpenChanged: {
                        if (open) {
                            outputDropdown.open = false;
                            inputDropdown.open = false;
                            Equalizer.loadAeqIndex();
                        }
                        root._restoreFocus();
                    }
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            visible: !Equalizer.enabled
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        }
    }
}
