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

    readonly property string helper: Quickshell.env("HOME") + "/.local/bin/ring-nexus"
    readonly property var activeMode: {
        if (!root.modes || root.modes.length === 0)
            return null;
        return root.modes.find(m => m.id === (root.state.mode_id ?? "")) ?? root.modes[0];
    }
    readonly property var modeOptions: (root.modes ?? []).map(m => ({ id: m.id, label: m.name ?? m.id }))
    readonly property var modeButtonOptions: {
        const res = [{ id: "", label: Tr.tr("Disabled") }];
        for (const s of (root.slots ?? []))
            res.push({ id: s.keycode, label: s.label });
        return res;
    }

    property var settings: ({})
    property var modes: []
    property var slots: []
    property var presets: []
    property var state: ({})
    property string errorText: ""
    property string actionRunning: ""

    title: Tr.tr("Ring remote")

    function refresh(): void {
        if (getProc.running)
            return;
        getProc.running = true;
    }

    function runHelper(args: list<string>): void {
        if (root.actionRunning.length > 0)
            return;
        root.actionRunning = args.join(" ");
        actionProc.command = [root.helper].concat(args);
        actionProc.running = false;
        actionProc.running = true;
    }

    function setSetting(key: string, value: var): void {
        root.runHelper(["set", key, String(value)]);
    }

    function setAction(info: var, preset: string, param: string): void {
        if (!root.activeMode)
            return;
        root.runHelper(["set-action-built", root.activeMode.id, info.keycode, preset, param ?? ""]);
    }

    function presetParam(presetId: string): var {
        const p = (root.presets ?? []).find(x => x.id === presetId);
        return p ? p.param : null;
    }

    function hasParam(presetId: string): bool {
        const p = root.presetParam(presetId);
        return p !== null && p !== undefined && p !== "";
    }

    function paramPlaceholder(presetId: string): string {
        const p = root.presetParam(presetId);
        switch (p) {
        case "command":
            return "kitty -e htop";
        case "app":
            return "foot";
        case "url":
            return "https://example.com";
        case "key":
            return "KEY_ENTER или SUPER + L";
        case "text":
            return "Текст";
        case "scroll_amount":
            return "3";
        case "workspace_num":
            return "1";
        case "mode_id":
            return "id режима";
        default:
            return "";
        }
    }

    Component.onCompleted: refresh()

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        Process {
            id: getProc

            command: [root.helper, "get"]

            stdout: StdioCollector {
                id: getOut
            }

            stderr: StdioCollector {
                id: getErr
            }

            onExited: (code, status) => {
                if (code !== 0) {
                    root.errorText = (getErr.text ?? "").trim() || Tr.tr("Failed to read ring-remote config");
                    return;
                }
                try {
                    const d = JSON.parse(getOut.text ?? "{}");
                    root.settings = d.settings ?? ({});
                    root.modes = d.modes ?? [];
                    root.slots = d.slots ?? [];
                    root.presets = d.presets ?? [];
                    root.state = d.state ?? ({});
                    root.errorText = d.error ?? "";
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
            text: Tr.tr("Remote")
        }

        InfoRow {
            first: true
            label: Tr.tr("Status")
            value: root.state.learning ? Tr.tr("Waiting for a button press…") : (root.state.connected ? Tr.tr("Connected") : Tr.tr("Not connected"))
        }

        InfoRow {
            label: Tr.tr("Current mode")
            value: root.state.mode_name || "—"
        }

        InfoRow {
            last: true
            label: Tr.tr("Last event")
            value: root.state.last_event || "—"
        }

        SectionHeader {
            text: Tr.tr("Mode")
        }

        SelectRow {
            label: Tr.tr("Active mode")
            subtext: root.activeMode?.name ?? ""
            active: modeVariants.instances.find(i => i.modelData.id === (root.state.mode_id ?? "")) ?? modeVariants.instances[0]
            menuItems: modeVariants.instances
            onSelected: item => root.runHelper(["set-mode", item.modelData.id])

            Variants {
                id: modeVariants

                model: root.modeOptions

                MenuItem {
                    required property var modelData

                    text: modelData.label
                }
            }
        }

        SelectRow {
            label: Tr.tr("Mode button")
            subtext: Tr.tr("Button that switches modes")
            active: modeButtonVariants.instances.find(i => i.modelData.id === (root.settings.mode_button ?? "")) ?? modeButtonVariants.instances[0]
            menuItems: modeButtonVariants.instances
            onSelected: item => root.setSetting("mode_button", item.modelData.id)

            Variants {
                id: modeButtonVariants

                model: root.modeButtonOptions

                MenuItem {
                    required property var modelData

                    text: modelData.label
                }
            }
        }

        SelectRow {
            label: Tr.tr("Default mode")
            subtext: Tr.tr("Mode used after the remote reconnects")
            active: defaultModeVariants.instances.find(i => i.modelData.id === (root.settings.default_mode ?? "")) ?? defaultModeVariants.instances[0]
            menuItems: defaultModeVariants.instances
            onSelected: item => root.setSetting("default_mode", item.modelData.id)

            Variants {
                id: defaultModeVariants

                model: root.modeOptions

                MenuItem {
                    required property var modelData

                    text: modelData.label
                }
            }
        }

        SectionHeader {
            visible: root.activeMode !== null
            text: Tr.tr("Buttons")
        }

        Repeater {
            model: root.activeMode?.button_infos ?? []

            delegate: ColumnLayout {
                id: bindRow

                required property var modelData
                required property int index

                readonly property bool hasParam: root.hasParam(modelData.preset)

                Layout.fillWidth: true
                spacing: Tokens.spacing.extraSmall / 2

                SelectRow {
                    Layout.fillWidth: true
                    label: bindRow.modelData.label
                    subtext: bindRow.modelData.action
                    active: presetVariants.instances.find(i => i.modelData.id === bindRow.modelData.preset) ?? presetVariants.instances[0]
                    menuItems: presetVariants.instances
                    onSelected: item => root.setAction(bindRow.modelData, item.modelData.id, bindRow.hasParam ? (bindRow.modelData.param ?? "") : "")

                    Variants {
                        id: presetVariants

                        model: root.presets

                        MenuItem {
                            required property var modelData

                            text: modelData.label
                        }
                    }
                }

                TextFieldRow {
                    visible: bindRow.hasParam
                    label: Tr.tr("Value")
                    placeholderText: root.paramPlaceholder(bindRow.modelData.preset)
                    value: bindRow.modelData.param !== null && bindRow.modelData.param !== undefined ? String(bindRow.modelData.param) : ""
                    onEditingFinished: v => root.setAction(bindRow.modelData, bindRow.modelData.preset, v)
                }
            }
        }

        SectionHeader {
            text: Tr.tr("Settings")
        }

        ToggleRow {
            first: true
            text: Tr.tr("Scroll invert")
            checked: root.settings.scroll_invert ?? false
            onToggled: root.setSetting("scroll_invert", checked)
        }

        ToggleRow {
            text: Tr.tr("Scroll focused window")
            checked: root.settings.scroll_focused ?? false
            onToggled: root.setSetting("scroll_focused", checked)
        }

        ToggleRow {
            text: Tr.tr("Notifications")
            checked: root.settings.notify ?? true
            onToggled: root.setSetting("notify", checked)
        }

        ToggleRow {
            text: Tr.tr("Invert X")
            checked: root.settings.hid_invert_x ?? false
            onToggled: root.setSetting("hid_invert_x", checked)
        }

        ToggleRow {
            text: Tr.tr("Invert Y")
            checked: root.settings.hid_invert_y ?? false
            onToggled: root.setSetting("hid_invert_y", checked)
        }

        StepperRow {
            label: Tr.tr("Hold time")
            value: root.settings.hold_ms ?? 700
            from: 250
            to: 3000
            stepSize: 50
            onMoved: v => root.setSetting("hold_ms", v)
        }

        StepperRow {
            last: true
            label: Tr.tr("HID threshold")
            value: root.settings.hid_threshold ?? 50
            from: 5
            to: 2000
            stepSize: 5
            onMoved: v => root.setSetting("hid_threshold", v)
        }

        SectionHeader {
            text: Tr.tr("More")
        }

        RowButton {
            text: Tr.tr("Open Ring Remote app")
            subtext: Tr.tr("Advanced mapping and profiles")
            trailingIcon: "chevron_right"
            onClicked: Quickshell.execDetached(["ring-remote"])
        }

        RowButton {
            text: Tr.tr("Reload config")
            trailingIcon: "chevron_right"
            disabled: root.actionRunning.length > 0
            onClicked: root.runHelper(["reload"])
        }

        InfoRow {
            visible: root.errorText.length > 0
            label: Tr.tr("Error")
            value: root.errorText
        }
    }
}
