pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Caelestia.Blobs
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services
import qs.modules.nexus

Item {
    id: root

    readonly property NexusState nState: NexusState {
        id: nState

        onClose: root.close()
    }
    property color blobColour: Colours.tPalette.m3surfaceContainerLow

    property var navItems: []
    property int navIndex: -1
    readonly property var navCurrent: root.navIndex >= 0 && root.navIndex < root.navItems.length ? root.navItems[root.navIndex] : null

    signal close

    implicitWidth: Math.round(implicitHeight * Tokens.sizes.nexus.ratio)
    implicitHeight: Math.round(nState.screen.height * Tokens.sizes.nexus.heightMult)

    focus: true

    Behavior on blobColour {
        CAnim {}
    }

    Component.onCompleted: root.forceActiveFocus()

    function isNavEnabled(item: var): bool {
        if (!item)
            return false;
        if (item.visible === false || item.enabled === false || item.disabled === true)
            return false;
        return (item.width ?? 0) > 0 && (item.height ?? 0) > 0;
    }

    function collectNavItems(item: var, out: var, seen: var): void {
        if (!item || seen.indexOf(item) >= 0)
            return;
        seen.push(item);
        if (item.navItem === true && root.isNavEnabled(item))
            out.push(item);
        if (item.currentItem && item.currentItem !== item)
            root.collectNavItems(item.currentItem, out, seen);
        if (item.contentItem && item.contentItem !== item)
            root.collectNavItems(item.contentItem, out, seen);
        const children = item.children;
        if (children) {
            for (let i = 0; i < children.length; i++)
                root.collectNavItems(children[i], out, seen);
        }
        const resources = item.resources;
        if (resources) {
            for (let i = 0; i < resources.length; i++) {
                const r = resources[i];
                if (r && r.navItem === true)
                    root.collectNavItems(r, out, seen);
            }
        }
    }

    function refreshNav(preserve: var): void {
        const keep = preserve !== false;
        const prev = keep ? root.navCurrent : null;
        const items = [];
        root.collectNavItems(root.nState.currentPageItem, items, []);
        items.sort((a, b) => {
            try {
                const pa = a.mapToItem(root, 0, 0);
                const pb = b.mapToItem(root, 0, 0);
                return Math.abs(pa.y - pb.y) > 2 ? pa.y - pb.y : pa.x - pb.x;
            } catch (e) {
                return 0;
            }
        });
        root.navItems = items;
        if (prev && items.indexOf(prev) >= 0)
            root.navIndex = items.indexOf(prev);
        else if (root.navIndex >= items.length)
            root.navIndex = items.length - 1;
    }

    function resetNav(): void {
        root.navItems = [];
        root.navIndex = -1;
        navRing.visible = false;
    }

    function updateRing(): void {
        const item = root.navCurrent;
        if (!item) {
            navRing.visible = false;
            return;
        }
        try {
            const pt = item.mapToItem(root, 0, 0);
            navRing.x = pt.x - 3;
            navRing.y = pt.y - 3;
            navRing.width = item.width + 6;
            navRing.height = item.height + 6;
            navRing.visible = true;
        } catch (e) {
            navRing.visible = false;
        }
    }

    function revealNav(): void {
        const item = root.navCurrent;
        if (!item) {
            navRing.visible = false;
            return;
        }
        let p = item.parent;
        while (p) {
            if (p.contentY !== undefined && p.contentHeight !== undefined && p.height !== undefined && p.contentItem !== undefined) {
                try {
                    const pt = item.mapToItem(p.contentItem, 0, 0);
                    const margin = Tokens.padding.large;
                    const maxY = Math.max(0, p.contentHeight - p.height);
                    let cy = p.contentY;
                    if (pt.y < cy + margin)
                        cy = Math.max(0, pt.y - margin);
                    else if (pt.y + item.height > cy + p.height - margin)
                        cy = Math.min(maxY, pt.y + item.height - p.height + margin);
                    if (cy !== p.contentY)
                        p.contentY = cy;
                } catch (e) {}
                break;
            }
            p = p.parent;
        }
        root.updateRing();
    }

    function moveNav(delta: int): void {
        root.refreshNav();
        const count = root.navItems.length;
        if (count === 0)
            return;
        if (root.navIndex < 0)
            root.navIndex = delta > 0 ? 0 : count - 1;
        else
            root.navIndex = (root.navIndex + delta + count) % count;
        root.revealNav();
    }

    function activateNav(): void {
        if (root.navIndex < 0) {
            root.moveNav(1);
            return;
        }
        const item = root.navCurrent;
        if (item && typeof item.navActivate === "function")
            item.navActivate();
        Qt.callLater(() => {
            root.refreshNav();
            root.revealNav();
        });
    }

    function adjustNav(delta: int): void {
        const item = root.navCurrent;
        if (item) {
            if (delta < 0 && typeof item.navLeft === "function") {
                item.navLeft();
                Qt.callLater(() => root.revealNav());
                return;
            }
            if (delta > 0 && typeof item.navRight === "function") {
                item.navRight();
                Qt.callLater(() => root.revealNav());
                return;
            }
        }
        const count = PageRegistry.pages.length;
        if (count === 0)
            return;
        const next = (root.nState.currentPageIdx + delta + count) % count;
        if (next !== root.nState.currentPageIdx)
            root.nState.currentPageIdx = next;
    }

    function isTyping(): bool {
        const fi = QsWindow.window?.activeFocusItem;
        return fi && fi !== root && fi.text !== undefined && fi.cursorPosition !== undefined;
    }

    Keys.onPressed: event => {
        if (root.isTyping()) {
            if (event.key === Qt.Key_Escape) {
                QsWindow.window.activeFocusItem.focus = false;
                root.forceActiveFocus();
                event.accepted = true;
            }
            return;
        }
        switch (event.key) {
        case Qt.Key_Down:
            root.moveNav(1);
            event.accepted = true;
            break;
        case Qt.Key_Up:
            root.moveNav(-1);
            event.accepted = true;
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
        case Qt.Key_Space:
            root.activateNav();
            event.accepted = true;
            break;
        case Qt.Key_Left:
            root.adjustNav(-1);
            event.accepted = true;
            break;
        case Qt.Key_Right:
            root.adjustNav(1);
            event.accepted = true;
            break;
        case Qt.Key_Escape:
            if (root.nState.subPageIdxStack.length > 0)
                root.nState.closeSubPage();
            else
                root.nState.close();
            event.accepted = true;
            break;
        }
    }

    Connections {
        target: root.nState

        function onCurrentPageItemChanged(): void {
            root.resetNav();
        }

        function onCurrentPageIdxChanged(): void {
            root.resetNav();
        }
    }

    TapHandler {
        onTapped: root.forceActiveFocus()
    }

    BlobGroup {
        id: blobGroup

        smoothing: root.Tokens.rounding.medium
        color: root.blobColour
    }

    BlobInvertedRect {
        anchors.fill: parent
        group: blobGroup
        opacity: root.blobColour.a
        radius: Tokens.rounding.large

        borderLeft: navPane.width + navPane.anchors.margins * 2
        borderRight: Tokens.padding.medium
        borderTop: Tokens.padding.medium
        borderBottom: Tokens.padding.medium
    }

    BlobRect {
        id: windowBtnRect

        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: root.nState.isWindow ? 0 : Tokens.padding.extraSmall

        group: blobGroup
        opacity: root.blobColour.a
        radius: Tokens.rounding.medium

        implicitWidth: windowBtn.implicitWidth + (root.nState.isWindow ? Tokens.padding.extraSmall : Tokens.padding.small) * 2
        implicitHeight: windowBtn.implicitHeight + (root.nState.isWindow ? Tokens.padding.extraSmall : Tokens.padding.small)
    }

    IconButton {
        id: windowBtn

        anchors.centerIn: windowBtnRect
        icon: nState.isWindow ? "close" : "pip"
        type: IconButton.Text
        label.fill: 0
        inactiveOnColour: hovered ? nState.isWindow ? Colours.palette.m3error : Colours.palette.m3primary : Colours.palette.m3onSurfaceVariant
        stateLayer.opacity: 0
        onClicked: {
            if (!nState.isWindow)
                WindowFactory.create();
            root.close();
        }

        label.scale: pressed ? 0.8 : 1
        label.renderType: Text.QtRendering

        Behavior on label.scale {
            Anim {}
        }
    }

    NavPane {
        id: navPane

        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.margins: Tokens.padding.large

        nState: nState
        width: Math.min(Tokens.sizes.nexus.maxNavWidth, Math.round(root.width / 3))
    }

    Pages {
        anchors.left: navPane.right
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.leftMargin: navPane.anchors.margins + anchors.margins
        anchors.margins: Tokens.padding.extraLarge

        nState: nState
    }

    Rectangle {
        id: navRing

        z: 1000
        visible: false
        color: "transparent"
        border.color: Colours.palette.m3primary
        border.width: 2
        radius: Tokens.rounding.large
    }
}
