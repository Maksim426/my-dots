pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.modules.nexus.common

ColumnLayout {
    id: root

    required property string widgetName
    required property bool widgetEnabled
    required property string widgetPosition

    readonly property var positions: [
        { id: "top-left", label: Tr.tr("Top left") },
        { id: "top-center", label: Tr.tr("Top centre") },
        { id: "top-right", label: Tr.tr("Top right") },
        { id: "middle-left", label: Tr.tr("Middle left") },
        { id: "middle-center", label: Tr.tr("Middle centre") },
        { id: "middle-right", label: Tr.tr("Middle right") },
        { id: "bottom-left", label: Tr.tr("Bottom left") },
        { id: "bottom-center", label: Tr.tr("Bottom centre") },
        { id: "bottom-right", label: Tr.tr("Bottom right") }
    ]

    signal enabledToggled(bool value)
    signal positionSelected(string value)

    Layout.fillWidth: true
    spacing: Tokens.spacing.extraSmall / 2

    ToggleRow {
        id: toggleRow

        first: true
        text: root.widgetName
        checked: root.widgetEnabled
        onToggled: root.enabledToggled(checked)
    }

    Binding {
        target: toggleRow
        property: "checked"
        value: root.widgetEnabled
        restoreMode: Binding.RestoreBindingOrValue
    }

    SelectRow {
        last: true
        label: Tr.tr("Position")
        active: posVariants.instances.find(i => i.modelData.id === root.widgetPosition) ?? posVariants.instances[0]
        menuItems: posVariants.instances
        onSelected: item => root.positionSelected(item.modelData.id)

        Variants {
            id: posVariants

            model: root.positions

            MenuItem {
                required property var modelData

                text: modelData.label
            }
        }
    }
}
