import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Wayland

ShellRoot {
    id: root

    // ---------------------------------------------------------------- palette
    property var c: ({
        bg: "#090909",
        fg: "#e5e5e5",
        muted: "#ababab",
        outline: "#484848",
        accent: "#c6c6c6",
        onAccent: "#404040",
        error: "#d98883"
    })

    function withAlpha(hex, a) {
        const col = Qt.color(hex);
        return Qt.rgba(col.r, col.g, col.b, a);
    }

    FileView {
        id: schemeFile
        path: Quickshell.env("HOME") + "/.local/state/caelestia/scheme.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.readScheme()
    }

    function readScheme() {
        try {
            const s = JSON.parse(schemeFile.text()).colours;
            root.c = {
                bg: "#" + s.surfaceContainerHigh,
                fg: "#" + s.onSurface,
                muted: "#" + s.onSurfaceVariant,
                outline: "#" + s.outlineVariant,
                accent: "#" + s.primary,
                onAccent: "#" + s.onPrimary,
                error: "#" + s.error
            };
        } catch (e) {
            console.warn("action-island: cannot parse scheme.json:", e);
        }
    }

    // ------------------------------------------------------------------ state
    readonly property var players: Mpris.players.values
    readonly property var player: {
        const list = players;
        for (let i = 0; i < list.length; ++i)
            if (list[i].isPlaying)
                return list[i];
        return list.length > 0 ? list[0] : null;
    }
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property bool micMuted: source?.audio?.muted ?? false
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool sinkMuted: sink?.audio?.muted ?? false

    property bool volumeFlash: false
    property string clock: Qt.formatTime(new Date(), "HH:mm")

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.clock = Qt.formatTime(new Date(), "HH:mm")
    }

    Timer {
        id: volumeTimer
        interval: 1600
        onTriggered: root.volumeFlash = false
    }

    Connections {
        target: root.sink?.audio ?? null
        function onVolumeChanged() {
            root.volumeFlash = true;
            volumeTimer.restart();
        }
        function onMutedChanged() {
            root.volumeFlash = true;
            volumeTimer.restart();
        }
    }

    function setVolume(v) {
        if (root.sink?.audio)
            root.sink.audio.volume = Math.max(0, Math.min(1, v));
    }

    // ------------------------------------------------------------------ windows
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win

            required property var modelData

            screen: modelData
            color: "transparent"
            exclusiveZone: 0
            implicitHeight: island.height + 12
            mask: Region {
                item: island
                radius: Math.round(island.radius)
            }

            WlrLayershell.namespace: "action-island"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.exclusionMode: ExclusionMode.Ignore

            anchors {
                top: true
                left: true
                right: true
            }

            Rectangle {
                id: island

                property bool expanded: hover.hovered
                readonly property bool hasMedia: root.player !== null
                readonly property string mediaTitle: root.player ? (root.player.trackTitle || root.player.identity || "Медиа") : ""
                readonly property string mediaArtist: root.player ? (root.player.trackArtist || "") : ""

                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top
                anchors.topMargin: 6
                clip: true

                width: expanded ? Math.min(380, parent.width - 40) : compactRow.implicitWidth + 30
                height: expanded ? expandedCol.implicitHeight + 26 : 34
                radius: expanded ? 18 : height / 2

                color: root.withAlpha(root.c.bg, 0.9)
                border.width: 1
                border.color: root.withAlpha(root.c.outline, expanded ? 0.8 : 0.45)

                Behavior on width {
                    NumberAnimation { duration: 230; easing.type: Easing.OutCubic }
                }
                Behavior on height {
                    NumberAnimation { duration: 230; easing.type: Easing.OutCubic }
                }
                Behavior on radius {
                    NumberAnimation { duration: 230; easing.type: Easing.OutCubic }
                }

                HoverHandler { id: hover }

                WheelHandler {
                    onWheel: event => root.setVolume(root.volume - event.angleDelta.y / 1200)
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton
                    cursorShape: island.hasMedia ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: {
                        if (island.hasMedia)
                            root.player.togglePlaying();
                    }
                }

                // ------------------------------------------------ compact row
                RowLayout {
                    id: compactRow

                    anchors.centerIn: parent
                    spacing: 8
                    opacity: island.expanded ? 0 : 1
                    visible: opacity > 0

                    Behavior on opacity {
                        NumberAnimation { duration: 150 }
                    }

                    EqBars {
                        Layout.alignment: Qt.AlignVCenter
                        barColor: root.c.accent
                        playing: root.player?.isPlaying ?? false
                        visible: island.hasMedia
                    }

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        text: root.volumeFlash
                            ? (root.sinkMuted ? "Без звука" : Math.round(root.volume * 100) + " %")
                            : (island.hasMedia ? island.mediaTitle : root.clock)
                        color: root.c.fg
                        font.family: "sans-serif"
                        font.pixelSize: 13
                        font.weight: island.hasMedia || root.volumeFlash ? Font.Medium : Font.DemiBold
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        Layout.maximumWidth: 230
                    }

                    Icon {
                        Layout.alignment: Qt.AlignVCenter
                        visible: root.micMuted
                        source: "microphone-sensitivity-muted"
                        size: 14
                        tint: root.c.error
                    }
                }

                // ------------------------------------------------ expanded
                ColumnLayout {
                    id: expandedCol

                    anchors {
                        left: parent.left
                        right: parent.right
                        top: parent.top
                        margins: 13
                    }
                    spacing: 9
                    opacity: island.expanded ? 1 : 0
                    visible: opacity > 0

                    Behavior on opacity {
                        NumberAnimation { duration: 180 }
                    }

                    // media line
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Rectangle {
                            Layout.alignment: Qt.AlignVCenter
                            width: 30
                            height: 30
                            radius: 9
                            color: root.withAlpha(root.c.accent, 0.14)

                            EqBars {
                                anchors.centerIn: parent
                                barColor: root.c.accent
                                playing: root.player?.isPlaying ?? false
                                visible: island.hasMedia
                            }

                            Icon {
                                anchors.centerIn: parent
                                visible: !island.hasMedia
                                source: "clock"
                                size: 15
                                tint: root.c.muted
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            Text {
                                Layout.fillWidth: true
                                text: island.hasMedia ? island.mediaTitle : root.clock
                                color: root.c.fg
                                font.family: "sans-serif"
                                font.pixelSize: island.hasMedia ? 13 : 16
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }

                            Text {
                                Layout.fillWidth: true
                                text: island.hasMedia
                                    ? (island.mediaArtist || root.player?.identity || "")
                                    : Qt.formatDate(new Date(), "dddd, d MMMM")
                                color: root.c.muted
                                font.family: "sans-serif"
                                font.pixelSize: 11
                                elide: Text.ElideRight
                                maximumLineCount: 1
                                visible: text.length > 0
                            }
                        }

                        // media controls
                        RowLayout {
                            spacing: 2
                            visible: island.hasMedia

                            IconButton {
                                icon: "media-skip-backward"
                                enabled: root.player?.canGoPrevious ?? false
                                onClicked: root.player.previous()
                            }
                            IconButton {
                                icon: root.player?.isPlaying ? "media-playback-pause" : "media-playback-start"
                                accent: true
                                enabled: root.player?.canTogglePlaying ?? false
                                onClicked: root.player.togglePlaying()
                            }
                            IconButton {
                                icon: "media-skip-forward"
                                enabled: root.player?.canGoNext ?? false
                                onClicked: root.player.next()
                            }
                        }
                    }

                    // volume line
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        IconButton {
                            icon: root.sinkMuted ? "audio-volume-muted" : "audio-volume-high"
                            onClicked: {
                                if (root.sink?.audio)
                                    root.sink.audio.muted = !root.sink.audio.muted;
                            }
                        }

                        VolumeSlider {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            value: root.sinkMuted ? 0 : root.volume
                            trackColor: root.withAlpha(root.c.fg, 0.14)
                            fillColor: root.c.accent
                            onMoved: v => {
                                if (root.sink?.audio)
                                    root.sink.audio.muted = false;
                                root.setVolume(v);
                            }
                        }

                        Text {
                            Layout.alignment: Qt.AlignVCenter
                            Layout.preferredWidth: 34
                            horizontalAlignment: Text.AlignRight
                            text: Math.round(root.volume * 100) + "%"
                            color: root.c.muted
                            font.family: "sans-serif"
                            font.pixelSize: 11
                        }

                        IconButton {
                            icon: root.micMuted ? "microphone-sensitivity-muted" : "microphone-sensitivity-high"
                            tint: root.micMuted ? root.c.error : root.c.fg
                            onClicked: {
                                if (root.source?.audio)
                                    root.source.audio.muted = !root.source.audio.muted;
                            }
                        }
                    }
                }
            }
        }
    }

    // -------------------------------------------------------------- components
    component Icon: Image {
        id: icon

        property string source: ""
        property int size: 16
        property color tint: root.c.fg

        width: size
        height: size
        sourceSize: Qt.size(size, size)
        smooth: true
        opacity: enabled ? 1 : 0.35
        layer.enabled: tint !== root.c.fg
        layer.effect: null

        // tint via color overlay shader is overkill; use opacity/colour name only
        // for themed icons: leave them as-is, but allow a tinted fallback via source null
        source: Quickshell.iconPath(icon.source, true)
    }

    component IconButton: Item {
        id: button

        property string icon: ""
        property bool accent: false
        property color tint: root.c.fg
        signal clicked

        implicitWidth: 26
        implicitHeight: 26
        opacity: enabled ? 1 : 0.35

        Rectangle {
            anchors.fill: parent
            radius: 8
            color: button.accent ? root.withAlpha(root.c.accent, 0.16) : "transparent"
        }

        Icon {
            anchors.centerIn: parent
            source: button.icon
            size: 16
            tint: button.tint
        }

        MouseArea {
            anchors.fill: parent
            enabled: button.enabled
            cursorShape: Qt.PointingHandCursor
            onClicked: button.clicked()
        }
    }

    component EqBars: Row {
        id: eq

        property bool playing: false
        property color barColor: root.c.accent

        height: 14
        spacing: 2

        Repeater {
            model: [0.45, 0.9, 0.6, 0.75]

            Rectangle {
                required property var modelData
                required property int index

                width: 2.5
                radius: 1.25
                anchors.bottom: parent.bottom
                color: eq.barColor
                height: 5
                onPlayingChanged: if (!eq.playing)
                    height = 5

                SequentialAnimation on height {
                    running: eq.playing
                    loops: Animation.Infinite
                    NumberAnimation { to: 4 + modelData * 8; duration: 260 + index * 90; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 4 + (1 - modelData) * 6; duration: 300 + index * 70; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 6 + modelData * 5; duration: 240 + index * 110; easing.type: Easing.InOutSine }
                }
            }
        }
    }

    component VolumeSlider: Item {
        id: slider

        property real value: 0
        property color trackColor: "#333333"
        property color fillColor: "#ffffff"
        signal moved(real value)

        implicitHeight: 20

        function setFromX(x) {
            moved(Math.max(0, Math.min(1, x / width)));
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 4
            radius: 2
            color: slider.trackColor
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width * Math.max(0, Math.min(1, slider.value))
            height: 4
            radius: 2
            color: slider.fillColor
        }

        Rectangle {
            x: Math.max(0, Math.min(parent.width - width, parent.width * slider.value - width / 2))
            anchors.verticalCenter: parent.verticalCenter
            width: 11
            height: 11
            radius: 5.5
            color: slider.fillColor
        }

        MouseArea {
            anchors.fill: parent
            onPressed: m => slider.setFromX(m.x)
            onPositionChanged: m => {
                if (pressed)
                    slider.setFromX(m.x);
            }
        }
    }
}
