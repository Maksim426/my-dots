pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    readonly property int maxShown: 30
    readonly property int shownCount: Math.min(updates.length, maxShown)

    property list<string> updates: []
    property bool checking: false
    property string lastChecked: ""
    property string errorText: ""

    title: Tr.tr("Updates")

    function checkUpdates(): void {
        if (root.checking)
            return;
        root.checking = true;
        root.errorText = "";
        checkProc.running = true;
    }

    function pkgName(line: string): string {
        return line.split(" ")[0] ?? line;
    }

    function pkgVersions(line: string): string {
        const parts = line.split(" ");
        return parts.length >= 4 ? `${parts[1]} → ${parts[3]}` : "";
    }

    Component.onCompleted: checkUpdates()


    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        Process {
            id: checkProc

            command: ["checkupdates"]

            stdout: StdioCollector {
                id: out
            }

            stderr: StdioCollector {
                id: err
            }

            onExited: (code, status) => {
                const lines = (out.text ?? "").split("\n").filter(l => l.trim().length > 0);
                root.updates = lines;
                if (code !== 0 && lines.length === 0 && (err.text ?? "").trim().length > 0)
                    root.errorText = err.text.trim();
                root.lastChecked = Qt.formatDateTime(new Date(), "HH:mm:ss");
                root.checking = false;
            }
        }

        SectionHeader {
            first: true
            text: Tr.tr("System updates")
        }

        InfoRow {
            first: true
            icon: "update"
            label: Tr.tr("Available updates")
            value: root.checking ? "…" : root.updates.length.toString()
        }

        InfoRow {
            label: Tr.tr("Last checked")
            value: root.lastChecked || "—"
        }

        InfoRow {
            last: true
            label: Tr.tr("Package manager")
            value: "pacman"
        }

        RowButton {
            icon: "refresh"
            text: Tr.tr("Check for updates")
            subtext: root.checking ? Tr.tr("Checking…") : Tr.tr("Run checkupdates")
            trailingIcon: "chevron_right"
            disabled: root.checking
            onClicked: root.checkUpdates()
        }

        RowButton {
            icon: "system_update"
            text: Tr.tr("Update system")
            subtext: Tr.tr("Open terminal and run sudo pacman -Syu")
            trailingIcon: "open_in_new"
            onClicked: Quickshell.execDetached(["kitty", "-e", "sudo", "pacman", "-Syu"])
        }

        InfoRow {
            visible: root.errorText.length > 0
            label: Tr.tr("Error")
            value: root.errorText
        }

        SectionHeader {
            visible: root.updates.length > 0
            text: Tr.tr("Pending updates")
        }

        Repeater {
            model: root.updates.slice(0, root.maxShown)

            delegate: InfoRow {
                required property string modelData
                required property int index

                first: index === 0
                last: root.updates.length <= root.maxShown && index === root.shownCount - 1
                label: root.pkgName(modelData)
                value: root.pkgVersions(modelData)
            }
        }

        InfoRow {
            visible: root.updates.length > root.maxShown
            first: false
            last: true
            label: "…"
            value: Tr.tr("and %1 more").arg(root.updates.length - root.maxShown)
        }
    }
}
