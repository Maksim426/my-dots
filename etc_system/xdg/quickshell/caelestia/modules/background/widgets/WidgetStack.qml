pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.services
import qs.modules.background.widgets

ColumnLayout {
    id: root

    required property string pos
    required property var widgetConfig

    readonly property var defaults: ({
        weather: { enabled: true, position: "bottom-left" },
        resources: { enabled: true, position: "top-right" },
        media: { enabled: true, position: "bottom-center" },
        calendar: { enabled: true, position: "middle-left" },
        battery: { enabled: true, position: "top-left" }
    })

    function cfg(name: string): var {
        return (root.widgetConfig && root.widgetConfig[name]) || root.defaults[name];
    }

    function shown(name: string): bool {
        const c = cfg(name);
        return c.enabled === true && c.position === root.pos;
    }

    anchors.margins: Tokens.padding.extraLargeIncreased
    anchors.leftMargin: Tokens.padding.extraLargeIncreased + Tokens.sizes.bar.innerWidth
    anchors.top: pos.startsWith("top") ? parent.top : undefined
    anchors.bottom: pos.startsWith("bottom") ? parent.bottom : undefined
    anchors.verticalCenter: pos.startsWith("middle") ? parent.verticalCenter : undefined
    anchors.left: pos.endsWith("left") ? parent.left : undefined
    anchors.right: pos.endsWith("right") ? parent.right : undefined
    anchors.horizontalCenter: pos.endsWith("center") ? parent.horizontalCenter : undefined
    spacing: Tokens.spacing.large

    Loader {
        visible: root.shown("weather")
        active: visible
        sourceComponent: weatherComp
    }

    Loader {
        visible: root.shown("resources")
        active: visible
        sourceComponent: resourcesComp
    }

    Loader {
        visible: root.shown("media")
        active: visible
        sourceComponent: mediaComp
    }

    Loader {
        visible: root.shown("calendar")
        active: visible
        sourceComponent: calendarComp
    }

    Loader {
        visible: root.shown("battery")
        active: visible
        sourceComponent: batteryComp
    }

    Component {
        id: weatherComp

        WeatherWidget {}
    }

    Component {
        id: resourcesComp

        ResourcesWidget {}
    }

    Component {
        id: mediaComp

        MediaWidget {}
    }

    Component {
        id: calendarComp

        CalendarWidget {}
    }

    Component {
        id: batteryComp

        BatteryWidget {}
    }
}
