pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Config
import qs.services
import qs.utils
import qs.modules.background.widgets

Item {
    id: root

    readonly property var defaults: ({
        weather: { enabled: true, position: "bottom-left" },
        resources: { enabled: true, position: "top-right" },
        media: { enabled: true, position: "bottom-center" },
        calendar: { enabled: true, position: "middle-left" },
        battery: { enabled: true, position: "top-left" }
    })
    readonly property var positions: ["top-left", "top-center", "top-right", "middle-left", "middle-center", "middle-right", "bottom-left", "bottom-center", "bottom-right"]

    property var widgetConfig: defaults

    FileView {
        id: configFile

        path: `${Paths.config}/widgets.json`
        watchChanges: true
        printErrors: false

        onLoaded: {
            try {
                const data = JSON.parse(text());
                if (data && typeof data === "object")
                    root.widgetConfig = data;
            } catch (error) {
                console.warn("widgets.json: invalid JSON", error);
            }
        }

        onFileChanged: reload()

        onLoadFailed: err => {
            root.widgetConfig = root.defaults;
        }
    }

    Repeater {
        model: root.positions

        WidgetStack {
            required property string modelData

            pos: modelData
            widgetConfig: root.widgetConfig
        }
    }
}
