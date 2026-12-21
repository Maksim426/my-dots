pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.services
import qs.modules.background.widgets

WidgetCard {
    id: root

    Component.onCompleted: Weather.reload()

    RowLayout {
        spacing: Tokens.spacing.largeIncreased

        MaterialIcon {
            text: Weather.icon
            color: Colours.palette.m3primary
            fontStyle: Tokens.font.icon.extraLarge
        }

        ColumnLayout {
            spacing: 0

            StyledText {
                text: Weather.temp
                color: Colours.palette.m3primary
                font: Tokens.font.headline.medium
            }

            StyledText {
                text: Weather.description
                font: Tokens.font.body.small
            }

            StyledText {
                visible: Weather.city.length > 0
                text: Weather.city
                color: Colours.palette.m3outline
                font: Tokens.font.label.small
            }
        }
    }
}
