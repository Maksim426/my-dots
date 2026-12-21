pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.services

StyledRect {
    id: root

    default property alias content: layout.data
    property alias spacing: layout.spacing

    implicitWidth: layout.implicitWidth + Tokens.padding.largeIncreased * 2
    implicitHeight: layout.implicitHeight + Tokens.padding.largeIncreased * 2
    radius: Tokens.rounding.extraLarge
    color: Qt.alpha(Colours.palette.m3surface, 0.72)

    ColumnLayout {
        id: layout

        anchors.centerIn: parent
        spacing: Tokens.spacing.small
    }
}
