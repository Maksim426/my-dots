pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    property int level: 0
    property string status: ""
    property int limit: 80
    property int start: 40
    property string errorText: ""

    title: Tr.tr("Power & battery")

    function refresh(): void {
        readProc.running = false;
        readProc.running = true;
    }

    function setLimit(v: int): void {
        root.errorText = "";
        writeProc.command = ["sudo", "/usr/local/bin/set-charge-limit", v.toString()];
        writeProc.running = false;
        writeProc.running = true;
    }

    Component.onCompleted: refresh()

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        Process {
            id: readProc

            command: ["sh", "-c", "cat /sys/class/power_supply/BAT0/capacity /sys/class/power_supply/BAT0/status /sys/class/power_supply/BAT0/charge_control_end_threshold /sys/class/power_supply/BAT0/charge_control_start_threshold 2>/dev/null"]

            stdout: StdioCollector {
                id: readOut
            }

            onExited: (code, status) => {
                const lines = (readOut.text ?? "").trim().split("\n");
                if (lines.length >= 4) {
                    root.level = parseInt(lines[0]) || 0;
                    root.status = lines[1] ?? "";
                    root.limit = parseInt(lines[2]) || 80;
                    root.start = parseInt(lines[3]) || 40;
                }
            }
        }

        Process {
            id: writeProc

            stderr: StdioCollector {
                id: writeErr
            }

            onExited: (code, status) => {
                if (code !== 0)
                    root.errorText = (writeErr.text ?? "").trim() || Tr.tr("Failed to set charge limit");
                root.refresh();
            }
        }

        Timer {
            interval: 5000
            running: true
            repeat: true
            onTriggered: root.refresh()
        }

        SectionHeader {
            first: true
            text: Tr.tr("Battery")
        }

        InfoRow {
            first: true
            icon: "battery_full"
            label: Tr.tr("Charge level")
            value: root.level + "%"
        }

        InfoRow {
            label: Tr.tr("Status")
            value: root.status
        }

        InfoRow {
            label: Tr.tr("Charge limit")
            value: root.limit + "%"
        }

        InfoRow {
            last: true
            label: Tr.tr("Start charging below")
            value: root.start + "%"
        }

        SectionHeader {
            text: Tr.tr("Charge limit")
        }

        StepperRow {
            first: true
            last: true
            label: Tr.tr("Stop charging at")
            subtext: Tr.tr("Battery charge limit (%). Applied immediately and saved for boot")
            value: root.limit
            from: 50
            to: 100
            stepSize: 5
            onMoved: v => root.setLimit(v)
        }

        InfoRow {
            visible: root.errorText.length > 0
            label: Tr.tr("Error")
            value: root.errorText
        }

        SectionHeader {
            text: Tr.tr("Power profile")
        }

        InfoRow {
            first: true
            last: true
            icon: "speed"
            label: Tr.tr("Automatic switching")
            value: Tr.tr("AC: performance, battery: balanced")
        }
    }
}
