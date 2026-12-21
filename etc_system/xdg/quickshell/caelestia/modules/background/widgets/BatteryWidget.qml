pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.services
import qs.utils
import qs.modules.background.widgets

WidgetCard {
    id: root

    readonly property var device: UPower.displayDevice
    readonly property bool charging: [UPowerDeviceState.Charging, UPowerDeviceState.FullyCharged, UPowerDeviceState.PendingCharge].includes(root.device.state)

    function formatSeconds(s: int): string {
        if (s <= 0)
            return "";
        const hr = Math.floor(s / 3600);
        const min = Math.floor((s % 3600) / 60);
        return hr > 0 ? `${hr}h ${min}m` : `${min}m`;
    }

    readonly property string detail: {
        const d = root.device;
        if (d.state === UPowerDeviceState.FullyCharged)
            return Tr.trCtx("Full", "battery state");
        if (root.charging)
            return root.formatSeconds(d.timeToFull).length > 0 ? Tr.tr("Time until charged: %1").arg(root.formatSeconds(d.timeToFull)) : Tr.trCtx("Charging", "battery state");
        const left = root.formatSeconds(d.timeToEmpty);
        return left.length > 0 ? Tr.trCtx("%1 left", "battery time remaining").arg(left) : Tr.trCtx("Discharging", "battery state");
    }

    visible: root.device.isLaptopBattery

    RowLayout {
        spacing: Tokens.spacing.largeIncreased

        MaterialIcon {
            text: Icons.getBatteryIcon(root.device.percentage, root.charging)
            color: root.device.percentage > 0.2 || root.charging ? Colours.palette.m3primary : Colours.palette.m3error
            fontStyle: Tokens.font.icon.extraLarge
        }

        ColumnLayout {
            spacing: 0

            StyledText {
                text: Strings.percentOne(root.device.percentage)
                font: Tokens.font.headline.medium
            }

            StyledText {
                text: root.detail
                color: Colours.palette.m3outline
                font: Tokens.font.label.small
            }
        }
    }
}
