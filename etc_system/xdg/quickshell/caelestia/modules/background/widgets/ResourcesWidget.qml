pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Services
import qs.components
import qs.services
import qs.modules.background.widgets

WidgetCard {
    id: root

    ServiceRef {
        service: Cpu
    }

    ServiceRef {
        service: Memory
    }

    ServiceRef {
        service: Storage
    }

    ServiceRef {
        service: NetworkUsage
    }

    component ResourceRow: RowLayout {
        id: row

        required property string icon
        required property string name
        required property string value
        required property color accent

        spacing: Tokens.spacing.medium

        MaterialIcon {
            text: row.icon
            color: row.accent
            fontStyle: Tokens.font.icon.small
        }

        StyledText {
            Layout.fillWidth: true
            text: row.name
            font: Tokens.font.body.small
        }

        StyledText {
            text: row.value
            color: Colours.palette.m3onSurfaceVariant
            font: Tokens.font.label.small
        }
    }

    ResourceRow {
        icon: "memory"
        name: Tr.tr("CPU")
        value: `${Math.round(Cpu.percentage * 100)}%${Cpu.temperature > 0 ? ` · ${Math.round(Cpu.temperature)}°C` : ""}`
        accent: Colours.palette.m3primary
    }

    ResourceRow {
        icon: "developer_board"
        name: Tr.tr("RAM")
        value: `${Math.round(Memory.percentage * 100)}%`
        accent: Colours.palette.m3tertiary
    }

    ResourceRow {
        icon: "hard_disk"
        name: Tr.tr("Disk")
        value: `${Math.round(Storage.percentage * 100)}%`
        accent: Colours.palette.m3secondary
    }

    ResourceRow {
        icon: "swap_vert"
        name: Tr.tr("Network")
        value: `↓ ${Units.formatBytes(NetworkUsage.downloadSpeed)}/s ↑ ${Units.formatBytes(NetworkUsage.uploadSpeed)}/s`
        accent: Colours.palette.m3primary
    }
}
