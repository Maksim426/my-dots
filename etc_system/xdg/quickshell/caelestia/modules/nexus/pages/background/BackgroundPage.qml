pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.modules.nexus.common
import qs.services
import qs.utils

PageBase {
    id: root

    readonly property var widgetDefaults: ({
        weather: { enabled: true, position: "bottom-left" },
        resources: { enabled: true, position: "top-right" },
        media: { enabled: true, position: "bottom-center" },
        calendar: { enabled: true, position: "middle-left" },
        battery: { enabled: true, position: "top-left" }
    })
    readonly property var widgetList: [
        { id: "weather", name: Tr.tr("Weather") },
        { id: "resources", name: Tr.tr("System resources") },
        { id: "media", name: Tr.tr("Media player") },
        { id: "calendar", name: Tr.tr("Calendar") },
        { id: "battery", name: Tr.tr("Battery") }
    ]

    property var widgets: widgetDefaults

    title: Tr.tr("Background")

    function widgetSetting(name: string, key: string): var {
        const w = root.widgets[name] ?? root.widgetDefaults[name];
        return w[key];
    }

    function setWidget(name: string, key: string, value: var): void {
        const next = JSON.parse(JSON.stringify(root.widgets ?? root.widgetDefaults));
        next[name] = Object.assign({}, next[name] ?? root.widgetDefaults[name]);
        next[name][key] = value;
        root.widgets = next;
        widgetsFile.setText(JSON.stringify(next, null, 2));
    }

    function resetWidgets(): void {
        root.widgets = root.widgetDefaults;
        widgetsFile.setText(JSON.stringify(root.widgetDefaults, null, 2));
    }

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        FileView {
            id: widgetsFile

            path: `${Paths.config}/widgets.json`
            watchChanges: true
            atomicWrites: true
            printErrors: false

            onLoaded: {
                try {
                    const data = JSON.parse(text());
                    if (data && typeof data === "object")
                        root.widgets = data;
                } catch (error) {
                    console.warn("widgets.json: invalid JSON", error);
                }
            }

            onLoadFailed: err => {
                if (err === FileViewError.FileNotFound)
                    Qt.callLater(() => widgetsFile.setText(JSON.stringify(root.widgetDefaults, null, 2)));
            }
        }

        SectionHeader {
            first: true
            text: Tr.tr("Wallpaper")
        }

        ToggleRow {
            first: true
            last: true
            text: Tr.tr("Show wallpaper")
            subtext: Tr.tr("Display the wallpaper behind windows")
            checked: Config.background.wallpaperEnabled
            onToggled: GlobalConfig.background.wallpaperEnabled = checked
        }

        SectionHeader {
            text: Tr.tr("Desktop clock")
        }

        ToggleRow {
            first: true
            text: Tr.trCtx("Enabled", "toggle label")
            checked: Config.background.desktopClock.enabled
            onToggled: GlobalConfig.background.desktopClock.enabled = checked
        }

        ToggleRow {
            text: Tr.tr("Invert colours")
            checked: Config.background.desktopClock.invertColors
            onToggled: GlobalConfig.background.desktopClock.invertColors = checked
        }

        ToggleRow {
            text: Tr.tr("Background")
            subtext: Tr.tr("Draw a surface behind the clock")
            checked: Config.background.desktopClock.background.enabled
            onToggled: GlobalConfig.background.desktopClock.background.enabled = checked
        }

        ToggleRow {
            text: Tr.tr("Background blur")
            checked: Config.background.desktopClock.background.blur
            onToggled: GlobalConfig.background.desktopClock.background.blur = checked
        }

        ToggleRow {
            last: true
            text: Tr.tr("Shadow")
            checked: Config.background.desktopClock.shadow.enabled
            onToggled: GlobalConfig.background.desktopClock.shadow.enabled = checked
        }

        SectionHeader {
            text: Tr.tr("Audio visualiser")
        }

        ToggleRow {
            first: true
            text: Tr.trCtx("Enabled", "toggle label")
            checked: Config.background.visualiser.enabled
            onToggled: GlobalConfig.background.visualiser.enabled = checked
        }

        ToggleRow {
            text: Tr.tr("Auto hide")
            subtext: Tr.tr("Hide when a window covers the screen")
            checked: Config.background.visualiser.autoHide
            onToggled: GlobalConfig.background.visualiser.autoHide = checked
        }

        ToggleRow {
            last: true
            text: Tr.tr("Blur")
            checked: Config.background.visualiser.blur
            onToggled: GlobalConfig.background.visualiser.blur = checked
        }

        SectionHeader {
            text: Tr.tr("Desktop widgets")
        }

        Repeater {
            model: root.widgetList

            WidgetRow {
                required property var modelData
                required property int index

                widgetName: modelData.name
                widgetEnabled: root.widgetSetting(modelData.id, "enabled") ?? true
                widgetPosition: root.widgetSetting(modelData.id, "position") ?? "bottom-left"
                onEnabledToggled: v => root.setWidget(modelData.id, "enabled", v)
                onPositionSelected: v => root.setWidget(modelData.id, "position", v)
            }
        }

        RowButton {
            icon: "restart_alt"
            text: Tr.tr("Reset desktop widgets")
            subtext: Tr.tr("Restore the default widgets and positions")
            trailingIcon: "chevron_right"
            onClicked: root.resetWidgets()
        }
    }
}
