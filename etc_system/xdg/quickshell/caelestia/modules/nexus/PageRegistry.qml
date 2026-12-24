pragma Singleton

import QtQuick
import Caelestia.I18n

QtObject {
    id: root

    readonly property list<var> pages: [
        // Appearance
        {
            label: Tr.tr("Wallpaper & style"),
            icon: "palette",
            description: Tr.tr("Wallpaper, fonts, colours"),
            category: "appearance"
        },
        {
            label: Tr.tr("Background"),
            icon: "wallpaper",
            description: Tr.tr("Desktop clock, visualiser"),
            category: "appearance"
        },

        // Connectivity
        // TODO
        // {
        //     label: Tr.tr("Display"),
        //     icon: "monitor",
        //     description: Tr.tr("Output configuration"),
        //     category: "connectivity"
        // },
        {
            label: Tr.tr("Network"),
            icon: "wifi",
            description: Tr.tr("Wi-Fi, ethernet, VPN"),
            category: "connectivity"
        },
        {
            label: Tr.tr("Connected devices"),
            icon: "devices_other",
            description: Tr.tr("Bluetooth, pairing"),
            category: "connectivity",
            noFill: true
        },
        {
            label: Tr.tr("Android devices"),
            icon: "smartphone",
            description: Tr.tr("Scrcpy mirror, profiles, PIN unlock"),
            category: "connectivity"
        },
        {
            label: Tr.tr("Ring remote"),
            icon: "sports_esports",
            description: Tr.tr("TL-X1 buttons, modes, scroll"),
            category: "connectivity"
        },
        {
            label: Tr.tr("Audio"),
            icon: "volume_up",
            description: Tr.tr("App volumes, sound devices"),
            category: "connectivity"
        },

        // System
        {
            label: Tr.tr("Updates"),
            icon: "update",
            description: Tr.tr("System updates"),
            category: "system"
        },
        {
            label: Tr.tr("Power & battery"),
            icon: "battery_charging_full",
            description: Tr.tr("Charge limit, battery status"),
            category: "system"
        },
        {
            label: Tr.tr("Lock screen"),
            icon: "lock",
            description: Tr.tr("Lock screen, fingerprint"),
            category: "system"
        },
        {
            label: Tr.tr("On-screen display"),
            icon: "monitor",
            description: Tr.tr("Volume and brightness popups"),
            category: "system"
        },
        {
            label: Tr.tr("Session menu"),
            icon: "power_settings_new",
            description: Tr.tr("Power menu, drag threshold"),
            category: "system"
        },
        {
            label: Tr.tr("System tools"),
            icon: "build_circle",
            description: Tr.tr("Cleanup, reload, restart shell"),
            category: "system"
        },
        {
            label: Tr.tr("Plugins"),
            icon: "extension",
            description: Tr.tr("Manage plugins"),
            category: "system"
        },

        // Shell
        {
            label: Tr.tr("Panels"),
            icon: "dock_to_bottom",
            description: Tr.tr("Dashboard, taskbar, launcher, sidebar"),
            category: "shell"
        },
        {
            label: Tr.tr("Window modes"),
            icon: "view_in_ar",
            description: Tr.tr("Tiling, floating, fullscreen"),
            category: "shell"
        },
        {
            label: Tr.tr("Apps"),
            icon: "apps",
            description: Tr.tr("Default apps, favourites, hidden apps"),
            category: "shell"
        },
        {
            label: Tr.tr("Services"),
            icon: "build",
            description: Tr.tr("Poll intervals, lyrics backend"),
            category: "shell"
        },
        {
            label: Tr.tr("Language & region"),
            icon: "globe",
            description: Tr.tr("UI language, weather location, display units"),
            category: "shell"
        },

        // About
        {
            label: Tr.tr("About"),
            icon: "info",
            description: Tr.tr("System information, credits"),
            category: "about"
        },
    ]
}
