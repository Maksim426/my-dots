pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    readonly property string helper: Quickshell.env("HOME") + "/.local/bin/wm-mode"
    readonly property var modeOptions: [
        { id: "tile", label: Tr.tr("Tiled") },
        { id: "float", label: Tr.tr("Floating") },
        { id: "fullscreen", label: Tr.tr("Fullscreen") }
    ]
    readonly property var layoutOptions: [
        { id: "dwindle", label: Tr.tr("Dwindle") },
        { id: "master", label: Tr.tr("Master") }
    ]
    readonly property bool hasActive: (root.status.active?.address ?? "").length > 0

    property var status: ({
        default: "tile",
        layout: "dwindle",
        active: { address: "", class: "", title: "", floating: false, fullscreen: 0, mode: "tile" }
    })
    property string actionRunning: ""
    property string errorText: ""

    title: Tr.tr("Window modes")

    function refresh(): void {
        if (statusProc.running)
            return;
        statusProc.running = true;
    }

    function runHelper(args: list<string>): void {
        if (root.actionRunning.length > 0)
            return;
        root.actionRunning = args.join(" ");
        actionProc.command = [root.helper].concat(args);
        actionProc.running = false;
        actionProc.running = true;
    }

    function modeLabel(id: string): string {
        const m = root.modeOptions.find(x => x.id === id);
        return m ? m.label : id;
    }

    Component.onCompleted: refresh()

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        Process {
            id: statusProc

            command: [root.helper, "status"]

            stdout: StdioCollector {
                id: statusOut
            }

            stderr: StdioCollector {
                id: statusErr
            }

            onExited: (code, status) => {
                if (code !== 0) {
                    root.errorText = (statusErr.text ?? "").trim() || Tr.tr("Failed to read window state");
                    return;
                }
                try {
                    const d = JSON.parse(statusOut.text ?? "{}");
                    if (d && typeof d === "object") {
                        root.status = d;
                        root.errorText = "";
                    }
                } catch (e) {
                    root.errorText = String(e);
                }
            }
        }

        Process {
            id: actionProc

            stderr: StdioCollector {
                id: actionErr
            }

            onExited: (code, status) => {
                root.actionRunning = "";
                if (code !== 0)
                    root.errorText = (actionErr.text ?? "").trim() || Tr.tr("Action failed");
                root.refresh();
            }
        }

        Timer {
            interval: 2000
            running: true
            repeat: true
            onTriggered: root.refresh()
        }

        SectionHeader {
            first: true
            text: Tr.tr("Mode for new windows")
        }

        SelectRow {
            label: Tr.tr("Window mode")
            subtext: Tr.tr("Applied automatically when a new app window opens")
            active: defaultVariants.instances.find(i => i.modelData.id === (root.status["default"] ?? "tile")) ?? defaultVariants.instances[0]
            menuItems: defaultVariants.instances
            onSelected: item => root.runHelper(["set-default", item.modelData.id])

            Variants {
                id: defaultVariants

                model: root.modeOptions

                MenuItem {
                    required property var modelData

                    text: modelData.label
                }
            }
        }

        SectionHeader {
            text: Tr.tr("Active window")
        }

        InfoRow {
            first: true
            icon: "window"
            label: Tr.tr("Application")
            value: root.hasActive ? (root.status.active.class || "—") : Tr.tr("None")
        }

        InfoRow {
            icon: "view_in_ar"
            label: Tr.tr("Current state")
            value: root.hasActive ? root.modeLabel(root.status.active.mode ?? "tile") : "—"
        }

        InfoRow {
            last: true
            icon: "info"
            label: Tr.tr("Title")
            value: root.hasActive ? (root.status.active.title || "—") : "—"
        }

        RowButton {
            first: true
            icon: "grid_view"
            text: Tr.tr("Tiled")
            subtext: Tr.tr("Snap the active window into the tiling layout")
            trailingIcon: "chevron_right"
            disabled: root.actionRunning.length > 0 || !root.hasActive
            onClicked: root.runHelper(["active", "tile"])
        }

        RowButton {
            icon: "picture_in_picture_alt"
            text: Tr.tr("Floating")
            subtext: Tr.tr("Make the active window floating and centred")
            trailingIcon: "chevron_right"
            disabled: root.actionRunning.length > 0 || !root.hasActive
            onClicked: root.runHelper(["active", "float"])
        }

        RowButton {
            icon: "fullscreen"
            text: Tr.tr("Fullscreen")
            subtext: Tr.tr("Toggle fullscreen for the active window")
            trailingIcon: "chevron_right"
            disabled: root.actionRunning.length > 0 || !root.hasActive
            onClicked: root.runHelper(["active", "fullscreen"])
        }

        RowButton {
            icon: "center_focus_strong"
            text: Tr.tr("Centre")
            subtext: Tr.tr("Centre the active window on its monitor")
            trailingIcon: "chevron_right"
            disabled: root.actionRunning.length > 0 || !root.hasActive
            onClicked: root.runHelper(["center"])
        }

        RowButton {
            last: true
            icon: "close"
            text: Tr.tr("Close")
            subtext: Tr.tr("Close the active window")
            trailingIcon: "chevron_right"
            disabled: root.actionRunning.length > 0 || !root.hasActive
            onClicked: root.runHelper(["close"])
        }

        SectionHeader {
            text: Tr.tr("Tiling layout")
        }

        SelectRow {
            label: Tr.tr("Layout")
            subtext: Tr.tr("How tiled windows are arranged on screen")
            active: layoutVariants.instances.find(i => i.modelData.id === (root.status.layout ?? "dwindle")) ?? layoutVariants.instances[0]
            menuItems: layoutVariants.instances
            onSelected: item => root.runHelper(["layout", item.modelData.id])

            Variants {
                id: layoutVariants

                model: root.layoutOptions

                MenuItem {
                    required property var modelData

                    text: modelData.label
                }
            }
        }
    }
}
