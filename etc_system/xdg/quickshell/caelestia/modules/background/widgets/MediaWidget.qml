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

    readonly property var player: Players.active
    readonly property string title: player?.trackTitle ?? ""
    readonly property string artist: player?.trackArtist ?? ""

    visible: root.title.length > 0

    RowLayout {
        spacing: Tokens.spacing.largeIncreased

        MaterialIcon {
            text: "music_note"
            color: Colours.palette.m3primary
            fontStyle: Tokens.font.icon.large
        }

        ColumnLayout {
            spacing: 0

            StyledText {
                Layout.maximumWidth: 300
                text: root.title
                font: Tokens.font.body.medium
                elide: Text.ElideRight
            }

            StyledText {
                Layout.maximumWidth: 300
                visible: root.artist.length > 0
                text: root.artist
                color: Colours.palette.m3outline
                font: Tokens.font.label.small
                elide: Text.ElideRight
            }
        }
    }
}
