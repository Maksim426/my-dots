pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia
import Caelestia.Config
import qs.components
import qs.components.effects
import qs.services
import qs.modules.drawers

MouseArea {
    id: root

    enum Side {
        Top,
        Bottom,
        Left,
        Right
    }

    required property Item attachTo
    property int attachSideX: Menu.Right
    property int attachSideY: Menu.Bottom
    property int thisSideX: Menu.Right
    property int thisSideY: Menu.Top
    property real marginX
    property real marginY

    property list<MenuItem> items
    property MenuItem active: items[0] ?? null
    property bool expanded

    readonly property real edgeMargin: Tokens.padding.medium

    signal itemSelected(item: MenuItem)

    function moveActive(delta: int): void {
        const count = root.items?.length ?? 0;
        if (count === 0)
            return;
        let idx = root.items.indexOf(root.active);
        if (idx < 0)
            idx = 0;
        else
            idx = (idx + delta + count) % count;
        root.active = root.items[idx];
    }

    function activateActive(): void {
        const item = root.active ?? root.items?.[0] ?? null;
        if (!item)
            return;
        root.itemSelected(item);
        root.active = item;
        item.clicked();
        root.expanded = false;
    }

    parent: {
        const win = QsWindow.window;
        const contentWin = win as ContentWindow; // If inside the drawer content window, put it inside the interaction wrapper so hover works
        return contentWin ? contentWin.interactionWrapper : (win as QsWindow).contentItem;
    }
    anchors.fill: parent

    enabled: expanded
    visible: expanded || opacity > 0
    hoverEnabled: expanded
    cursorShape: expanded ? Qt.ArrowCursor : undefined
    focus: expanded
    onClicked: expanded = false

    opacity: expanded ? 1 : 0
    layer.enabled: opacity < 1

    Behavior on opacity {
        Anim {
            type: Anim.DefaultEffects
        }
    }

    Keys.onPressed: event => {
        if (!root.expanded)
            return;
        switch (event.key) {
        case Qt.Key_Up:
            root.moveActive(-1);
            event.accepted = true;
            break;
        case Qt.Key_Down:
            root.moveActive(1);
            event.accepted = true;
            break;
        case Qt.Key_Home:
            if ((root.items?.length ?? 0) > 0)
                root.active = root.items[0];
            event.accepted = true;
            break;
        case Qt.Key_End:
            if ((root.items?.length ?? 0) > 0)
                root.active = root.items[root.items.length - 1];
            event.accepted = true;
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
        case Qt.Key_Space:
            root.activateActive();
            event.accepted = true;
            break;
        case Qt.Key_Escape:
            root.expanded = false;
            event.accepted = true;
            break;
        }
    }

    onExpandedChanged: {
        if (expanded) {
            if (!root.active && (root.items?.length ?? 0) > 0)
                root.active = root.items[0];
            root.forceActiveFocus();
        } else if (root.attachTo) {
            root.attachTo.forceActiveFocus();
        }
    }

    TransformWatcher {
        id: watcher

        a: root.parent
        b: root.attachTo
    }

    Elevation {
        id: menu

        readonly property real parentW: root.parent?.width ?? 0
        readonly property real parentH: root.parent?.height ?? 0

        x: {
            CUtils.dependency(watcher.transform); // mapToItem is not reactive so this forces updates
            const item = root.attachTo;
            let off = root.attachSideX === Menu.Left ? 0 : item.width;
            if (root.thisSideX === Menu.Right)
                off -= width;
            let px = item.mapToItem(root.parent, off, 0).x + root.marginX;
            if (parentW > 0)
                px = Math.max(root.edgeMargin, Math.min(px, parentW - width - root.edgeMargin));
            return px;
        }
        y: {
            CUtils.dependency(watcher.transform); // mapToItem is not reactive so this forces updates
            const item = root.attachTo;
            const off = (root.attachSideY === Menu.Top ? 0 : item.height) - (root.thisSideY === Menu.Bottom ? height : 0);
            let py = item.mapToItem(root.parent, 0, off).y + root.marginY;
            if (parentH > 0) {
                const maxY = parentH - height - root.edgeMargin;
                if (py > maxY && root.attachSideY === Menu.Bottom) {
                    const above = item.mapToItem(root.parent, 0, -height).y - root.marginY;
                    if (above >= root.edgeMargin)
                        py = above;
                } else if (py < root.edgeMargin && root.attachSideY === Menu.Top) {
                    const below = item.mapToItem(root.parent, 0, item.height).y + root.marginY;
                    if (below <= maxY)
                        py = below;
                }
                py = Math.max(root.edgeMargin, Math.min(py, Math.max(root.edgeMargin, maxY)));
            }
            return py;
        }

        radius: Tokens.rounding.large
        level: 2

        implicitWidth: Math.min(Math.max(200, column.implicitWidth + Tokens.padding.extraSmall * 2), parentW > 0 ? parentW - root.edgeMargin * 2 : 9999)
        implicitHeight: Math.min(column.implicitHeight + Tokens.padding.extraSmall * 2, parentH > 0 ? parentH - root.edgeMargin * 2 : 9999)

        transform: Scale {
            yScale: root.expanded ? 1 : 0.1
            origin.y: root.thisSideY === Menu.Bottom ? menu.height : 0

            Behavior on yScale {
                Anim {}
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onWheel: e => e.accepted = true
        }

        StyledRect {
            anchors.fill: parent
            radius: parent.radius
            color: Colours.palette.m3surfaceContainerLow

            Flickable {
                id: flick

                anchors.fill: parent
                anchors.margins: Tokens.padding.extraSmall
                contentWidth: width
                contentHeight: column.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                clip: true
                interactive: contentHeight > height

                ColumnLayout {
                    id: column

                    width: flick.width
                    spacing: 0

                    Repeater {
                        id: repeater

                        model: root.items

                        StyledRect {
                            id: item

                            required property int index
                            required property MenuItem modelData
                            readonly property bool active: modelData === root?.active

                            Layout.fillWidth: true
                            implicitWidth: menuOptionRow.implicitWidth + Tokens.padding.medium * 2
                            implicitHeight: menuOptionRow.implicitHeight + Tokens.padding.medium * 2

                            radius: active ? Tokens.rounding.medium : Tokens.rounding.extraSmall
                            topLeftRadius: index === 0 ? Tokens.rounding.medium : radius
                            topRightRadius: index === 0 ? Tokens.rounding.medium : radius
                            bottomLeftRadius: index === repeater?.count - 1 ? Tokens.rounding.medium : radius
                            bottomRightRadius: index === repeater?.count - 1 ? Tokens.rounding.medium : radius

                            color: Qt.alpha(Colours.palette.m3tertiaryContainer, active ? 1 : 0)

                            Behavior on radius {
                                Anim {}
                            }

                            StateLayer {
                                topLeftRadius: parent.topLeftRadius
                                topRightRadius: parent.topRightRadius
                                bottomLeftRadius: parent.bottomLeftRadius
                                bottomRightRadius: parent.bottomRightRadius

                                color: item.active ? Colours.palette.m3onTertiaryContainer : Colours.palette.m3onSurface
                                disabled: !root.expanded
                                onClicked: {
                                    root.itemSelected(item.modelData);
                                    root.active = item.modelData;
                                    item.modelData.clicked();
                                    root.expanded = false;
                                }
                            }

                            RowLayout {
                                id: menuOptionRow

                                anchors.fill: parent
                                anchors.margins: Tokens.padding.medium
                                spacing: Tokens.spacing.small

                                MaterialIcon {
                                    Layout.alignment: Qt.AlignVCenter
                                    text: item.modelData?.icon ?? ""
                                    color: item.active ? Colours.palette.m3onTertiaryContainer : Colours.palette.m3onSurfaceVariant
                                }

                                StyledText {
                                    Layout.alignment: Qt.AlignVCenter
                                    Layout.fillWidth: true
                                    text: item.modelData?.text ?? ""
                                    color: item.active ? Colours.palette.m3onTertiaryContainer : Colours.palette.m3onSurface
                                }

                                Loader {
                                    asynchronous: true
                                    Layout.alignment: Qt.AlignVCenter
                                    active: item.modelData?.trailingIcon.length > 0
                                    visible: active

                                    sourceComponent: MaterialIcon {
                                        text: item.modelData.trailingIcon
                                        color: item.active ? Colours.palette.m3onTertiaryContainer : Colours.palette.m3onSurfaceVariant
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
