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

    RowLayout {
        spacing: Tokens.spacing.largeIncreased

        StyledText {
            text: Time.format("dd")
            color: Colours.palette.m3primary
            font: Tokens.font.headline.medium
            Layout.alignment: Qt.AlignVCenter
        }

        ColumnLayout {
            spacing: 0

            StyledText {
                text: Time.format("dddd")
                font: Tokens.font.label.medium
            }

            StyledText {
                text: Time.format("MMMM yyyy")
                color: Colours.palette.m3outline
                font: Tokens.font.label.small
            }
        }
    }
}
