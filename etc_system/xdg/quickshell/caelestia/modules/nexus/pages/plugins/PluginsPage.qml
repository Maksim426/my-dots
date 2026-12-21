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

    readonly property string pluginsDir: Quickshell.env("HOME") + "/.config/caelestia/plugins"

    property list<string> plugins: []
    property bool scanning: false
    property string scanError: ""

    title: Tr.tr("Plugins")

    function scanPlugins(): void {
        if (root.scanning)
            return;
        root.scanning = true;
        root.scanError = "";
        scanProc.running = true;
    }

    function pluginName(path: string): string {
        return path.split("/").pop() ?? path;
    }

    function pluginDir(path: string): string {
        const parts = path.split("/");
        parts.pop();
        return parts.join("/").replace(Quickshell.env("HOME"), "~");
    }

    function openPluginsDir(): void {
        Quickshell.execDetached(["sh", "-c", `mkdir -p "$HOME/.config/caelestia/plugins" && xdg-open "$HOME/.config/caelestia/plugins"`]);
    }

    Component.onCompleted: scanPlugins()


    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        Process {
            id: scanProc

            command: ["sh", "-c", 'find "$HOME/.config/caelestia/plugins" "$HOME/.local/share/caelestia/plugins" /usr/share/caelestia/plugins -maxdepth 2 -type f \\( -name "*.qml" -o -name "plugin.json" \\) 2>/dev/null | sort']

            stdout: StdioCollector {
                id: scanOut
            }

            stderr: StdioCollector {
                id: scanErr
            }

            onExited: (code, status) => {
                root.plugins = (scanOut.text ?? "").split("\n").filter(l => l.trim().length > 0);
                if ((scanErr.text ?? "").trim().length > 0)
                    root.scanError = scanErr.text.trim();
                root.scanning = false;
            }
        }

        SectionHeader {
            first: true
            text: Tr.tr("User plugins")
        }

        InfoRow {
            first: true
            icon: "extension"
            label: Tr.tr("Installed plugins")
            value: root.scanning ? "…" : root.plugins.length.toString()
        }

        InfoRow {
            last: true
            label: Tr.tr("Plugins folder")
            value: "~/.config/caelestia/plugins"
        }

        RowButton {
            icon: "refresh"
            text: Tr.tr("Rescan")
            subtext: root.scanning ? Tr.tr("Scanning…") : Tr.tr("Look for plugins in standard folders")
            trailingIcon: "chevron_right"
            disabled: root.scanning
            onClicked: root.scanPlugins()
        }

        RowButton {
            icon: "folder_open"
            text: Tr.tr("Open plugins folder")
            subtext: Tr.tr("Create it if missing and open in file manager")
            trailingIcon: "open_in_new"
            onClicked: root.openPluginsDir()
        }

        SectionHeader {
            visible: root.plugins.length > 0
            text: Tr.tr("Installed")
        }

        Repeater {
            model: root.plugins

            delegate: InfoRow {
                required property string modelData
                required property int index

                first: index === 0
                last: index === root.plugins.length - 1
                icon: modelData.endsWith(".qml") ? "code" : "description"
                label: root.pluginName(modelData)
                value: root.pluginDir(modelData)
            }
        }

        ConnectedRect {
            visible: !root.scanning && root.plugins.length === 0
            first: true
            last: true
            Layout.fillWidth: true
            implicitHeight: emptyCol.implicitHeight + Tokens.padding.extraLarge * 2

            ColumnLayout {
                id: emptyCol

                anchors.centerIn: parent
                width: parent.width - Tokens.padding.largeIncreased * 2
                spacing: Tokens.spacing.small

                MaterialIcon {
                    Layout.alignment: Qt.AlignHCenter
                    text: "extension_off"
                    color: Colours.palette.m3outlineVariant
                    fontStyle: Tokens.font.icon.extraLarge
                }

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: Tr.tr("No plugins installed")
                    color: Colours.palette.m3onSurfaceVariant
                    font: Tokens.font.title.medium
                }

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: Tr.tr("Place .qml files or plugin folders into ~/.config/caelestia/plugins")
                    color: Colours.palette.m3outline
                    font: Tokens.font.body.small
                    wrapMode: Text.Wrap
                }
            }
        }

        InfoRow {
            visible: root.scanError.length > 0
            label: Tr.tr("Error")
            value: root.scanError
        }
    }
}
