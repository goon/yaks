import QtQuick
import QtQuick.VectorImage
import QtQuick.Layouts
import Quickshell
import qs

// The weather half of the clock block: one fixed animated icon for every
// condition (the per-condition set was tried and reverted) plus the temperature.
// A vendored Meteocons SVG; the bob is replayed by _bobPhase above, not SMIL.
// Clicking opens the forecast popout; per-condition glyphs live there, not here.
BaseContainer {
    id: root

    Layout.alignment: Qt.AlignVCenter
    Layout.fillWidth: false
    padding: Globals.geometry.spacing.sm
    clickable: true
    onClicked: Modules.toggleModule("forecast")

    property real iconSize: 38 * Globals.shellScale

    // The animated SVG's SMIL bob re-tessellates at every vsync forever.
    // weather-static.svg is the same art with the animateTransform nodes
    // stripped; this Timer replays the motion as a whole-icon shift. The
    // original per-cloud travel is 3 SVG units × iconSize/128 ≈ 0.9 px, so
    // the whole-icon version (= centre of that range) is subpixel-identical.
    property real _bobPhase: 0
    readonly property real _bobAmp: iconSize * 3 / 128

    // Driven by Bar's shared 100 ms tick (see Bar.qml).
    property int _stepTick: 0
    on_StepTickChanged: {
        if (!Weather.ready) return;
        _bobPhase = (_bobPhase + 100 / 3000) % 1;
        bobShift.y = -_bobAmp * (0.5 - 0.5 * Math.cos(2 * Math.PI * _bobPhase));
    }

    RowLayout {
        spacing: Globals.geometry.spacing.xs

        Item {
            id: weatherIcon

            visible: Weather.ready
            Layout.alignment: Qt.AlignVCenter

            opacity: Weather.ready ? 1 : 0
            Behavior on opacity { BaseMotion {} }

            implicitWidth: root.iconSize

            VectorImage {
                width: root.iconSize
                height: root.iconSize
                fillMode: VectorImage.Stretch
                anchors.centerIn: parent
                opacity: 0.85
                preferredRendererType: VectorImage.CurveRenderer
                transform: Translate { id: bobShift; y: 0 }

                source: Weather.ready ? Qt.resolvedUrl("../../assets/weather-static.svg") : ""
            }
        }

        BaseText {
            visible: Weather.ready
            text: Weather.temp + " °"
            pixelSize: Globals.typography.size.xl
            font.letterSpacing: 0
            renderType: Text.NativeRendering
            font.features: ({ "tnum": 1 })
            Layout.alignment: Qt.AlignVCenter
        }
    }
}