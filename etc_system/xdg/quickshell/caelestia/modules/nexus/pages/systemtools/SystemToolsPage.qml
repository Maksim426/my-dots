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

    property string pacmanSize: "…"
    property string journalSize: "…"
    property string thumbsSize: "…"
    property string trashSize: "…"
    property string runningAction: ""
    property string lastAction: ""

    title: Tr.tr("System tools")

    function refreshSizes(): void {
        sizesProc.running = false;
        sizesProc.running = true;
    }

    function runAction(name: string, cmd: string): void {
        if (root.runningAction.length > 0)
            return;
        root.runningAction = name;
        root.lastAction = "";
        actionProc.command = ["sh", "-c", cmd];
        actionProc.running = false;
        actionProc.running = true;
    }

    Component.onCompleted: refreshSizes()

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        Process {
            id: sizesProc

            command: ["sh", "-c", "for p in /var/cache/pacman/pkg /var/log/journal \"$HOME/.cache/thumbnails\" \"$HOME/.local/share/Trash\"; do if [ -e \"$p\" ]; then du -sh \"$p\" 2>/dev/null | cut -f1; else echo \"—\"; fi; done"]

            stdout: StdioCollector {
                id: sizesOut
            }

            onExited: (code, status) => {
                const l = (sizesOut.text ?? "").split("\n");
                if (l.length >= 4) {
                    root.pacmanSize = l[0] || "—";
                    root.journalSize = l[1] || "—";
                    root.thumbsSize = l[2] || "—";
                    root.trashSize = l[3] || "—";
                }
            }
        }

        Process {
            id: actionProc

            stderr: StdioCollector {
                id: actionErr
            }

            onExited: (code, status) => {
                root.runningAction = "";
                root.lastAction = code === 0 ? Tr.tr("Done") : ((actionErr.text ?? "").trim() || Tr.tr("Failed"));
                root.refreshSizes();
            }
        }

        SectionHeader {
            first: true
            text: Tr.tr("Disk usage")
        }

        InfoRow {
            first: true
            icon: "inventory_2"
            label: Tr.tr("Pacman cache")
            value: root.pacmanSize
        }

        InfoRow {
            icon: "description"
            label: Tr.tr("System journal")
            value: root.journalSize
        }

        InfoRow {
            icon: "image"
            label: Tr.tr("Thumbnail cache")
            value: root.thumbsSize
        }

        InfoRow {
            last: true
            icon: "delete"
            label: Tr.tr("Trash")
            value: root.trashSize
        }

        SectionHeader {
            text: Tr.tr("Cleanup")
        }

        RowButton {
            icon: "cleaning_services"
            text: Tr.tr("Clean pacman cache")
            subtext: root.runningAction === "pacman" ? Tr.tr("Running…") : Tr.tr("Remove old package versions (paccache -rk1)")
            trailingIcon: "chevron_right"
            disabled: root.runningAction.length > 0
            onClicked: root.runAction("pacman", "sudo -n paccache -rk1")
        }

        RowButton {
            icon: "compress"
            text: Tr.tr("Vacuum journal")
            subtext: root.runningAction === "journal" ? Tr.tr("Running…") : Tr.tr("Keep the last 200 MB (journalctl --vacuum-size=200M)")
            trailingIcon: "chevron_right"
            disabled: root.runningAction.length > 0
            onClicked: root.runAction("journal", "sudo -n journalctl --vacuum-size=200M")
        }

        RowButton {
            icon: "hide_image"
            text: Tr.tr("Clear thumbnail cache")
            subtext: root.runningAction === "thumbs" ? Tr.tr("Running…") : Tr.tr("Delete cached image previews")
            trailingIcon: "chevron_right"
            disabled: root.runningAction.length > 0
            onClicked: root.runAction("thumbs", "rm -rf \"$HOME/.cache/thumbnails\"/*")
        }

        RowButton {
            icon: "delete_sweep"
            text: Tr.tr("Empty trash")
            subtext: root.runningAction === "trash" ? Tr.tr("Running…") : Tr.tr("Permanently delete files in the trash")
            trailingIcon: "chevron_right"
            disabled: root.runningAction.length > 0
            onClicked: root.runAction("trash", "rm -rf \"$HOME/.local/share/Trash/files\"/* \"$HOME/.local/share/Trash/info\"/*")
        }

        SectionHeader {
            text: Tr.tr("Shell")
        }

        RowButton {
            icon: "refresh"
            text: Tr.tr("Reload Hyprland")
            subtext: root.runningAction === "hypr" ? Tr.tr("Running…") : Tr.tr("Reload the Hyprland configuration (hyprctl reload)")
            trailingIcon: "chevron_right"
            disabled: root.runningAction.length > 0
            onClicked: root.runAction("hypr", "hyprctl reload")
        }

        RowButton {
            icon: "restart_alt"
            text: Tr.tr("Restart Caelestia shell")
            subtext: Tr.tr("Restart the desktop shell (caelestia shell -r -d)")
            trailingIcon: "chevron_right"
            onClicked: {
                root.lastAction = Tr.tr("Restarting shell…");
                Quickshell.execDetached(["sh", "-c", "sleep 1; caelestia shell -r -d"]);
            }
        }

        RowButton {
            icon: "folder_open"
            text: Tr.tr("Open Caelestia config folder")
            subtext: "~/.config/caelestia"
            trailingIcon: "open_in_new"
            onClicked: Quickshell.execDetached(["xdg-open", Quickshell.env("HOME") + "/.config/caelestia"])
        }

        InfoRow {
            visible: root.lastAction.length > 0
            label: Tr.tr("Last action")
            value: root.lastAction
        }
    }
}
