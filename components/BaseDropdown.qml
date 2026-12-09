pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import qs

/**
 * Single-select field with a floating menu. The menu is an overlay: it never
 * changes the host's height.
 * `searchable` turns the field into a text input whose text feeds the host's
 * model through `query`, so the host owns the filtering (AutoEQ searches an
 * index it already has).
 */
Item {
    id: root

    property var model: []
    property var value: null
    /** The row/field label. Override for plain values or custom records. */
    property var label: function(v) {
        if (v === null || v === undefined)
            return "";
        return v.description || v.nickname || v.name || String(v);
    }
    /** Optional second column, e.g. the AutoEQ source. */
    property var description: null

    property string placeholder: "None"
    property string emptyText: "No options"
    property bool searchable: false
    property alias query: searchInput.text
    property bool clearable: false
    property bool showChevron: true
    /** Open the menu above the field (use for fields near the bottom edge). */
    property bool openUp: false
    property int maxRows: 6
    property real fieldHeight: Globals.dimensions.controlHeightSmall
    property real menuWidth: width
    property bool open: false

    readonly property string currentLabel: root.value !== null && root.value !== undefined
        ? root.label(root.value) : ""
    property int activeIndex: -1

    signal picked(var value)
    signal cleared()

    implicitWidth: 200 * Globals.shellScale
    implicitHeight: field.height
    z: root.open ? 20 : 0

    readonly property int _pad: Math.round(Globals.geometry.spacing.xs)
    readonly property int _rowH: Math.round(30 * Globals.shellScale)
    readonly property int _rows: Math.max(1, Math.min(root.model.length, root.maxRows))
    readonly property int _listH: root._rows * root._rowH
    readonly property int _menuH: root._pad * 2 + root._listH

    function close() {
        root.open = false;
    }

    function moveSelection(dir) {
        if (root.model.length === 0)
            return;
        if (root.activeIndex < 0)
            root.activeIndex = dir > 0 ? 0 : root.model.length - 1;
        else
            root.activeIndex = Math.max(0, Math.min(root.model.length - 1, root.activeIndex + dir));
        menuList.positionViewAtIndex(root.activeIndex, ListView.Contain);
    }

    function activate() {
        if (root.activeIndex < 0 || root.activeIndex >= root.model.length)
            return;
        const v = root.model[root.activeIndex];
        root.picked(v);
        root.close();
    }

    function _same(a, b) {
        return a === b || (a !== null && a !== undefined && b !== null && b !== undefined
                           && root.label(a) === root.label(b));
    }

    function _syncActive() {
        root.activeIndex = 0;
        for (let i = 0; i < root.model.length; i++) {
            if (root._same(root.model[i], root.value)) {
                root.activeIndex = i;
                return;
            }
        }
    }

    onModelChanged: if (root.open) root._syncActive()

    Connections {
        target: root

        function onOpenChanged() {
            if (root.open) {
                if (root.searchable)
                    searchInput.text = "";
                root._syncActive();
                Qt.callLater(function() {
                    if (!root.open)
                        return;
                    if (root.searchable)
                        searchInput.forceActiveFocus();
                    if (root.model.length > 0 && root.activeIndex >= 0)
                        menuList.positionViewAtIndex(root.activeIndex, ListView.Contain);
                });
            }
        }
    }

    Rectangle {
        id: field

        width: parent.width
        height: root.fieldHeight
        radius: Globals.shape.sm
        color: root.open ? Globals.colors.tint
             : (fieldHover.hovered ? Globals.colors.hover : "transparent")
        border.width: Globals.geometry.borderWidth.hair
        border.color: root.open ? Globals.colors.primary : Globals.colors.border
        Behavior on color { ColorAnimation { duration: Globals.motion.hover } }
        Behavior on border.color { ColorAnimation { duration: Globals.motion.hover } }

        HoverHandler {
            id: fieldHover
        }

        BaseText {
            id: fieldLabel

            visible: opacity > 0
            opacity: root.searchable && root.open ? 0 : 1
            Behavior on opacity { BaseMotion { duration: Globals.motion.hover } }
            anchors.left: parent.left
            anchors.leftMargin: Globals.geometry.spacing.md
            anchors.right: clearBox.visible ? clearBox.left
                         : (root.showChevron ? chevron.left : parent.right)
            anchors.rightMargin: Globals.geometry.spacing.sm
            anchors.verticalCenter: parent.verticalCenter
            text: root.currentLabel.length ? root.currentLabel : root.placeholder
            color: root.currentLabel.length ? Globals.colors.text : Globals.colors.faint
            pixelSize: Globals.typography.size.md
            weight: Globals.typography.weight.demi
            elide: Text.ElideRight
            wrapMode: Text.NoWrap
        }

        BaseIcon {
            id: chevron

            visible: root.showChevron
            anchors.right: parent.right
            anchors.rightMargin: Globals.geometry.spacing.md
            anchors.verticalCenter: parent.verticalCenter
            icon: root.open ? "chevron-up" : "chevron-down"
            size: Globals.typography.icon.md
            color: root.open ? Globals.colors.primary : Globals.colors.muted
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.open = !root.open
        }

        BaseInput {
            id: searchInput

            visible: root.searchable && root.open
            leftPadding: Globals.geometry.spacing.md
            anchors.left: parent.left
            anchors.right: clearBox.visible ? clearBox.left
                         : (root.showChevron ? chevron.left : parent.right)
            anchors.verticalCenter: parent.verticalCenter
            onAccepted: root.activate()
            Keys.onEscapePressed: root.close()
            Keys.onUpPressed: root.moveSelection(-1)
            Keys.onDownPressed: root.moveSelection(1)
        }

        Item {
            id: clearBox

            visible: root.clearable && root.currentLabel.length > 0
            anchors.right: root.showChevron ? chevron.left : parent.right
            anchors.rightMargin: root.showChevron ? Globals.geometry.spacing.xs
                                                 : Globals.geometry.spacing.md
            anchors.verticalCenter: parent.verticalCenter
            width: 20 * Globals.shellScale
            height: parent.height

            BaseIcon {
                anchors.centerIn: parent
                icon: "x"
                size: Globals.typography.icon.md
                color: clearHover.hovered ? Globals.colors.text : Globals.colors.muted
            }

            HoverHandler {
                id: clearHover
                cursorShape: Qt.PointingHandCursor
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.cleared();
                    root.close();
                }
            }
        }
    }

    Item {
        id: menu

        visible: root.open && (!root.searchable || root.query.length > 0)
        z: 20
        x: (root.width - width) / 2
        y: root.openUp ? -height - Globals.geometry.spacing.xs
                       : root.height + Globals.geometry.spacing.xs
        width: root.menuWidth
        height: root._menuH

        Rectangle {
            anchors.fill: panel
            radius: panel.radius
            color: Globals.colors.surface
            layer.enabled: Preferences.globals.shadow
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: Globals.alpha(Globals.effects.shadow.color, Globals.effects.shadow.opacity)
                shadowBlur: 0.6
                shadowVerticalOffset: 4 * Globals.shellScale
            }
        }

        Rectangle {
            id: panel

            anchors.fill: parent
            radius: Globals.shape.md
            gradient: Gradient {
                GradientStop { position: 0.0; color: Globals.colors.raised }
                GradientStop { position: 1.0; color: Globals.colors.surface }
            }
            border.width: Globals.geometry.borderWidth.hair
            border.color: Globals.colors.border
            clip: true

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: root._pad
                spacing: 0

                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: root._listH

                    ListView {
                        id: menuList

                        anchors.fill: parent
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        model: root.model

                        delegate: Rectangle {
                            id: row

                            required property int index
                            required property var modelData

                            readonly property bool current: root._same(row.modelData, root.value)
                            readonly property bool active: row.index === root.activeIndex

                            width: ListView.view ? ListView.view.width : 0
                            height: root._rowH
                            radius: Globals.shape.sm
                            color: row.active ? Globals.colors.tint
                                 : (rowHover.hovered ? Globals.colors.hover : "transparent")

                            HoverHandler {
                                id: rowHover
                                onHoveredChanged: if (hovered) root.activeIndex = row.index
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Globals.geometry.spacing.sm
                                anchors.rightMargin: Globals.geometry.spacing.sm
                                spacing: Globals.geometry.spacing.sm

                                BaseText {
                                    Layout.fillWidth: true
                                    text: root.label(row.modelData)
                                    color: row.active || row.current ? Globals.colors.text : Globals.colors.muted
                                    pixelSize: Globals.typography.size.sm
                                    weight: row.current ? Globals.typography.weight.demi
                                                        : Globals.typography.weight.normal
                                    elide: Text.ElideRight
                                    wrapMode: Text.NoWrap
                                }

                                BaseText {
                                    visible: root.description !== null && root.description !== undefined
                                    text: root.description ? root.description(row.modelData) : ""
                                    color: Globals.colors.faint
                                    pixelSize: Globals.typography.size.xs
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.activeIndex = row.index;
                                    root.activate();
                                }
                            }
                        }
                    }

                    BaseText {
                        visible: root.model.length === 0
                        anchors.fill: parent
                        anchors.margins: Globals.geometry.spacing.sm
                        text: root.emptyText
                        color: Globals.colors.faint
                        pixelSize: Globals.typography.size.sm
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
    }
}
