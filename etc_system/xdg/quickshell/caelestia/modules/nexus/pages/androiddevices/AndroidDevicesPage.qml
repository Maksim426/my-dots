pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    readonly property string helper: Quickshell.env("HOME") + "/.local/bin/android-devices"
    readonly property var connOptions: [
        { id: "usb", label: "USB" },
        { id: "tcp", label: "Wi-Fi / TCP" }
    ]
    readonly property var qualityOptions: [
        { id: "high", label: "High · 1920px, 60 fps, 8 Mbit/s" },
        { id: "med", label: "Medium · 1280px, 60 fps, 4 Mbit/s" },
        { id: "low", label: "Low · 960px, 30 fps, 2 Mbit/s" }
    ]
    readonly property var audioOptions: [
        { id: "on", label: Tr.tr("On") },
        { id: "off", label: Tr.tr("Off") }
    ]
    readonly property var unlockOptions: [
        { id: "none", label: Tr.tr("None") },
        { id: "manual", label: Tr.tr("Manual") },
        { id: "preset", label: Tr.tr("Text / PIN") },
        { id: "swipe-pin", label: Tr.tr("Swipe + PIN") },
        { id: "taps-pin", label: Tr.tr("PIN taps (numeric keypad)") },
        { id: "cmd", label: Tr.tr("Custom ADB command") }
    ]

    property var profiles: []
    property var adbDevices: []
    property var mdns: []
    property bool scanning: false
    property bool dirty: false
    property int selectedIndex: -1
    property string actionRunning: ""
    property string errorText: ""
    property string statusText: ""

    property string editName: ""
    property string editTarget: "auto"
    property string editConn: "tcp"
    property string editAudio: "off"
    property string editQuality: "med"
    property string editUnlock: "taps-pin"
    property string editSecret: ""
    property string editPairAddr: ""
    property string editPairCode: ""
    property bool showPairing: false

    readonly property bool busy: root.actionRunning.length > 0
    readonly property bool hasSavedSelection: root.profiles.some(p => p.name === root.editName)
    readonly property string secretPlaceholder: {
        switch (root.editUnlock) {
        case "preset":
        case "swipe-pin":
            return "PIN или пароль";
        case "taps-pin":
            return "PIN (цифры)";
        case "cmd":
            return "shell input swipe 500 1500 500 500";
        default:
            return "не требуется";
        }
    }
    readonly property string secretSubtext: {
        switch (root.editUnlock) {
        case "preset":
            return Tr.tr("Текст, который будет введён после пробуждения экрана");
        case "swipe-pin":
            return Tr.tr("Свайп вверх, затем ввод PIN/пароля");
        case "taps-pin":
            return Tr.tr("Нажатия по цифрам на экране блокировки; координаты масштабируются под экран");
        case "cmd":
            return Tr.tr("Команда для adb shell (без adb -s <device>)");
        case "manual":
            return Tr.tr("Пароль вводится вручную при каждом подключении");
        default:
            return Tr.tr("Разблокировка не выполняется");
        }
    }

    title: Tr.tr("Android devices")

    function scan(): void {
        if (scanProc.running)
            return;
        root.scanning = true;
        scanProc.command = [root.helper, "scan"];
        scanProc.running = false;
        scanProc.running = true;
    }

    function runAction(args: list<string>, label: string): void {
        if (root.busy)
            return;
        root.errorText = "";
        root.actionRunning = label;
        actionProc.command = [root.helper].concat(args);
        actionProc.running = false;
        actionProc.running = true;
    }

    function selectProfile(name: string): void {
        const p = root.profiles.find(x => x.name === name);
        if (!p)
            return;
        root.selectedIndex = root.profiles.indexOf(p);
        root.editName = p.name ?? "";
        root.editTarget = p.target ?? "";
        root.editConn = p.conn ?? "usb";
        root.editAudio = p.audio ?? "on";
        root.editQuality = p.quality ?? "high";
        root.editUnlock = p.unlock ?? "none";
        root.editSecret = p.secret ?? "";
        root.dirty = false;
        root.errorText = "";
        root.statusText = "";
    }

    function newProfile(): void {
        root.selectedIndex = -1;
        root.editName = "";
        root.editTarget = "auto";
        root.editConn = "tcp";
        root.editAudio = "off";
        root.editQuality = "med";
        root.editUnlock = "none";
        root.editSecret = "";
        root.dirty = false;
        root.errorText = "";
        root.statusText = "";
    }

    function applyLoaded(data: var): void {
        const prevSelected = root.editName;
        root.profiles = data.profiles ?? [];
        root.adbDevices = data.adbDevices ?? [];
        root.mdns = data.mdns ?? [];
        const pairSvc = root.mdns.find(x => x.kind === "pairing");
        if (pairSvc) {
            root.editPairAddr = pairSvc.addr;
            root.showPairing = true;
        }
        if (root.selectedIndex < 0 && root.profiles.length > 0 && !root.dirty) {
            root.selectProfile(root.profiles[0].name);
        } else if (root.selectedIndex >= 0 && !root.dirty) {
            const still = root.profiles.find(x => x.name === prevSelected);
            if (still)
                root.selectProfile(prevSelected);
            else if (root.profiles.length > 0)
                root.selectProfile(root.profiles[0].name);
            else
                root.newProfile();
        } else if (root.profiles.length === 0 && !root.dirty) {
            root.newProfile();
        }
    }

    function validateEditor(): bool {
        if (root.editName.trim().length === 0) {
            root.errorText = Tr.tr("Укажите имя устройства");
            return false;
        }
        return true;
    }

    function saveArguments(): list<string> {
        return [
            "save",
            root.editName.trim(),
            root.editTarget.trim().length > 0 ? root.editTarget.trim() : "auto",
            root.editConn,
            root.editAudio,
            root.editQuality,
            root.editUnlock,
            root.editSecret
        ];
    }

    function saveProfile(): void {
        if (!root.validateEditor())
            return;
        root.runAction(root.saveArguments(), "save");
    }

    function afterSave(nextLabel: string): void {
        if (!root.validateEditor())
            return;
        root.runAction(root.saveArguments(), nextLabel);
    }

    function mirrorProfile(): void {
        root.afterSave("save_mirror");
    }

    function unlockProfile(): void {
        root.afterSave("save_unlock");
    }

    function deleteProfile(): void {
        if (!root.hasSavedSelection) {
            root.newProfile();
            return;
        }
        root.runAction(["delete", root.editName], "delete");
    }

    function pairDevice(): void {
        if (root.editPairAddr.trim().length === 0 || root.editPairCode.trim().length === 0) {
            root.errorText = Tr.tr("Укажите адрес сопряжения и код из настроек телефона");
            return;
        }
        root.runAction(["pair", root.editPairAddr.trim(), root.editPairCode.trim()], "pair");
    }

    function mirrorAddress(addr: string): void {
        root.runAction(["mirror-addr", addr], "mirror");
    }

    function mirrorSerial(serial: string): void {
        root.runAction(["mirror-serial", serial], "mirror");
    }

    Component.onCompleted: scan()

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        Process {
            id: scanProc

            stdout: StdioCollector {
                id: scanOut
            }

            stderr: StdioCollector {
                id: scanErr
            }

            onExited: (code, status) => {
                root.scanning = false;
                if (code !== 0) {
                    root.errorText = (scanErr.text ?? "").trim() || Tr.tr("Не удалось получить список устройств");
                    return;
                }
                try {
                    root.applyLoaded(JSON.parse(scanOut.text ?? "{}"));
                } catch (e) {
                    root.errorText = String(e);
                }
            }
        }

        Process {
            id: actionProc

            stdout: StdioCollector {
                id: actionOut
            }

            stderr: StdioCollector {
                id: actionErr
            }

            onExited: (code, status) => {
                const label = root.actionRunning;
                root.actionRunning = "";
                if (code !== 0) {
                    let msg = (actionErr.text ?? "").trim() || (actionOut.text ?? "").trim();
                    if (label === "pair") {
                        root.showPairing = true;
                        try {
                            const j = JSON.parse(actionOut.text ?? "{}");
                            if (j.output)
                                msg = String(j.output).trim();
                        } catch (e) {}
                    }
                    root.errorText = msg || Tr.tr("Действие не выполнено");
                    root.scan();
                    return;
                }
                root.errorText = "";
                const name = root.editName.trim();
                if (label === "save_mirror") {
                    root.dirty = false;
                    root.runAction(["mirror", name], "mirror");
                    return;
                }
                if (label === "save_unlock") {
                    root.dirty = false;
                    root.runAction(["unlock", name], "unlock");
                    return;
                }
                switch (label) {
                case "pair":
                    root.statusText = Tr.tr("Сопряжение выполнено — теперь можно подключаться");
                    root.editPairCode = "";
                    break;
                case "save":
                    root.dirty = false;
                    root.statusText = Tr.tr("Профиль сохранён");
                    break;
                case "delete":
                    root.statusText = Tr.tr("Профиль удалён");
                    root.newProfile();
                    break;
                case "mirror":
                    root.statusText = Tr.tr("Зеркалирование запущено");
                    break;
                case "unlock":
                    root.statusText = Tr.tr("Команда разблокировки отправлена");
                    break;
                default:
                    root.statusText = Tr.tr("Готово");
                }
                root.scan();
            }
        }

        Timer {
            interval: 7000
            running: true
            repeat: true
            onTriggered: {
                if (!root.busy && !root.scanning)
                    root.scan();
            }
        }

        InfoRow {
            first: true
            visible: root.errorText.length > 0 || root.statusText.length > 0
            label: root.errorText.length > 0 ? Tr.tr("Ошибка") : Tr.tr("Статус")
            subtext: root.errorText.length > 0 ? root.errorText : root.statusText
            value: ""
            icon: root.errorText.length > 0 ? "error" : "info"
            iconColour: root.errorText.length > 0 ? Colours.palette.m3error : Colours.palette.m3primary
        }

        SectionHeader {
            first: true
            text: Tr.tr("Найденные устройства")
        }

        InfoRow {
            first: true
            visible: root.mdns.length === 0 && root.adbDevices.length === 0
            label: root.scanning ? Tr.tr("Поиск устройств…") : Tr.tr("Устройства не найдены")
            subtext: root.scanning ? "" : Tr.tr("Включите Wi-Fi / беспроводную отладку или подключите телефон по USB")
            value: ""
        }

        Repeater {
            model: root.mdns

            delegate: RowButton {
                id: mdnsRow

                required property var modelData
                required property int index

                readonly property bool pairing: mdnsRow.modelData.kind === "pairing"

                first: index === 0
                icon: mdnsRow.pairing ? "link" : "cast"
                text: mdnsRow.pairing ? Tr.tr("Сопряжение · %1").arg(mdnsRow.modelData.service || "Android") : (mdnsRow.modelData.model || mdnsRow.modelData.service || mdnsRow.modelData.addr)
                subtext: mdnsRow.pairing ? Tr.tr("%1 · введите код сопряжения ниже").arg(mdnsRow.modelData.addr) : Tr.tr("Wi-Fi ADB · %1 · нажмите, чтобы подключить и зеркалировать").arg(mdnsRow.modelData.addr)
                trailingIcon: root.busy ? "hourglass_top" : (mdnsRow.pairing ? "edit" : "play_arrow")
                disabled: root.busy
                onClicked: {
                    if (mdnsRow.pairing) {
                        root.editPairAddr = mdnsRow.modelData.addr;
                        root.statusText = Tr.tr("Введите код сопряжения с телефона");
                    } else {
                        root.mirrorAddress(mdnsRow.modelData.addr);
                    }
                }
            }
        }

        Repeater {
            model: root.adbDevices

            delegate: RowButton {
                id: adbRow

                required property var modelData
                required property int index

                first: root.mdns.length === 0 && index === 0
                last: index === root.adbDevices.length - 1
                icon: "smartphone"
                text: adbRow.modelData.model || adbRow.modelData.serial
                subtext: "%1 · %2 · %3".arg(adbRow.modelData.serial).arg(adbRow.modelData.state).arg(Tr.tr("нажмите, чтобы зеркалировать"))
                trailingIcon: root.busy ? "hourglass_top" : "play_arrow"
                disabled: root.busy || adbRow.modelData.state !== "device"
                onClicked: root.mirrorSerial(adbRow.modelData.serial)
            }
        }

        RowButton {
            icon: root.scanning ? "hourglass_top" : "sync"
            text: root.scanning ? Tr.tr("Поиск устройств…") : Tr.tr("Обновить список")
            subtext: Tr.tr("mDNS, ADB и сохранённые профили")
            trailingIcon: "refresh"
            disabled: root.scanning || root.busy
            onClicked: root.scan()
        }

        SectionHeader {
            text: Tr.tr("Сопряжение по коду")
        }

        RowButton {
            first: true
            last: !root.showPairing
            icon: root.showPairing ? "expand_less" : "expand_more"
            text: root.showPairing ? Tr.tr("Скрыть сопряжение") : Tr.tr("Сопряжение по коду")
            subtext: Tr.tr("Обычно не требуется — телефон подключается автоматически")
            trailingIcon: root.showPairing ? "expand_less" : "expand_more"
            disabled: root.busy
            onClicked: root.showPairing = !root.showPairing
        }

        InfoRow {
            visible: root.showPairing
            first: true
            label: Tr.tr("Если подключение не проходит")
            subtext: Tr.tr("На телефоне: Настройки → Для разработчиков → Беспроводная отладка → «Подключить устройство с помощью кода». Введите адрес и код ниже.")
            value: ""
            icon: "info"
        }

        TextFieldRow {
            visible: root.showPairing
            label: Tr.tr("Адрес сопряжения")
            subtext: Tr.tr("IP:PORT из окна сопряжения на телефоне")
            placeholderText: "192.168.1.105:37000"
            value: root.editPairAddr
            onValueEdited: v => root.editPairAddr = v
        }

        TextFieldRow {
            visible: root.showPairing
            label: Tr.tr("Код сопряжения")
            subtext: Tr.tr("6-значный код из окна на телефоне")
            placeholderText: "123456"
            value: root.editPairCode
            onValueEdited: v => root.editPairCode = v
        }

        RowButton {
            visible: root.showPairing
            last: true
            icon: "link"
            text: Tr.tr("Сопрячь устройство")
            subtext: Tr.tr("Разрешить этому компьютеру беспроводную отладку телефона")
            trailingIcon: root.busy ? "hourglass_top" : "chevron_right"
            disabled: root.busy
            onClicked: root.pairDevice()
        }

        SectionHeader {
            text: Tr.tr("Профиль устройства")
        }

        SelectRow {
            label: Tr.tr("Сохранённый профиль")
            subtext: root.profiles.length === 0 ? Tr.tr("Профилей пока нет — создайте новый") : Tr.tr("Выберите устройство для настройки")
            fallbackText: root.editName.length > 0 ? root.editName : Tr.tr("Новый профиль")
            active: profileVariants.instances.find(i => i.modelData.id === root.editName) ?? null
            menuItems: profileVariants.instances
            onSelected: item => root.selectProfile(item.modelData.id)

            Variants {
                id: profileVariants

                model: root.profiles.map(p => ({ id: p.name, label: p.name }))

                MenuItem {
                    required property var modelData

                    text: modelData.label
                }
            }
        }

        RowButton {
            first: true
            icon: "add"
            text: Tr.tr("Новый профиль")
            subtext: Tr.tr("Заполните поля ниже и нажмите «Сохранить профиль»")
            trailingIcon: "chevron_right"
            disabled: root.busy
            onClicked: root.newProfile()
        }

        TextFieldRow {
            label: Tr.tr("Имя устройства")
            subtext: Tr.tr("Используется для сопоставления с моделью телефона")
            placeholderText: "Infinix X6873"
            value: root.editName
            onValueEdited: v => {
                root.editName = v;
                root.dirty = true;
            }
        }

        TextFieldRow {
            label: Tr.tr("Адрес или серийник")
            subtext: Tr.tr("auto — искать по mDNS; также можно указать IP:PORT или serial")
            placeholderText: "auto / 192.168.1.50:5555 / serial"
            value: root.editTarget
            onValueEdited: v => {
                root.editTarget = v;
                root.dirty = true;
            }
        }

        SelectRow {
            label: Tr.tr("Тип подключения")
            subtext: root.editConn === "tcp" ? Tr.tr("Wi-Fi / TCP") : "USB"
            active: connVariants.instances.find(i => i.modelData.id === root.editConn) ?? connVariants.instances[0]
            menuItems: connVariants.instances
            onSelected: item => {
                root.editConn = item.modelData.id;
                root.dirty = true;
            }

            Variants {
                id: connVariants

                model: root.connOptions

                MenuItem {
                    required property var modelData

                    text: modelData.label
                }
            }
        }

        SelectRow {
            label: Tr.tr("Качество видео")
            subtext: qualityVariants.instances.find(i => i.modelData.id === root.editQuality)?.modelData.label ?? ""
            active: qualityVariants.instances.find(i => i.modelData.id === root.editQuality) ?? qualityVariants.instances[0]
            menuItems: qualityVariants.instances
            onSelected: item => {
                root.editQuality = item.modelData.id;
                root.dirty = true;
            }

            Variants {
                id: qualityVariants

                model: root.qualityOptions

                MenuItem {
                    required property var modelData

                    text: modelData.label
                }
            }
        }

        SelectRow {
            label: Tr.tr("Звук")
            subtext: root.editAudio === "off" ? Tr.tr("Без передачи звука") : Tr.tr("Передавать звук телефона")
            active: audioVariants.instances.find(i => i.modelData.id === root.editAudio) ?? audioVariants.instances[0]
            menuItems: audioVariants.instances
            onSelected: item => {
                root.editAudio = item.modelData.id;
                root.dirty = true;
            }

            Variants {
                id: audioVariants

                model: root.audioOptions

                MenuItem {
                    required property var modelData

                    text: modelData.label
                }
            }
        }

        SelectRow {
            label: Tr.tr("Разблокировка")
            subtext: unlockVariants.instances.find(i => i.modelData.id === root.editUnlock)?.modelData.label ?? ""
            active: unlockVariants.instances.find(i => i.modelData.id === root.editUnlock) ?? unlockVariants.instances[0]
            menuItems: unlockVariants.instances
            onSelected: item => {
                root.editUnlock = item.modelData.id;
                root.dirty = true;
            }

            Variants {
                id: unlockVariants

                model: root.unlockOptions

                MenuItem {
                    required property var modelData

                    text: modelData.label
                }
            }
        }

        TextFieldRow {
            label: root.editUnlock === "cmd" ? Tr.tr("Команда ADB") : Tr.tr("PIN / пароль")
            subtext: root.secretSubtext
            placeholderText: root.secretPlaceholder
            value: root.editSecret
            onValueEdited: v => {
                root.editSecret = v;
                root.dirty = true;
            }
        }

        RowButton {
            first: true
            icon: "save"
            text: Tr.tr("Сохранить профиль")
            subtext: Tr.tr("Создать новый или обновить выбранный профиль")
            trailingIcon: root.busy ? "hourglass_top" : "chevron_right"
            disabled: root.busy
            onClicked: root.saveProfile()
        }

        RowButton {
            icon: "cast"
            text: Tr.tr("Подключить и зеркалировать")
            subtext: Tr.tr("Сохранить настройки, подключиться по ADB и запустить scrcpy")
            trailingIcon: root.busy ? "hourglass_top" : "play_arrow"
            disabled: root.busy
            onClicked: root.mirrorProfile()
        }

        RowButton {
            icon: "lock_open"
            text: Tr.tr("Разблокировать сейчас")
            subtext: Tr.tr("Применить выбранный способ разблокировки к подключённому телефону")
            trailingIcon: root.busy ? "hourglass_top" : "chevron_right"
            disabled: root.busy
            onClicked: root.unlockProfile()
        }

        RowButton {
            last: true
            icon: "delete"
            text: Tr.tr("Удалить профиль")
            subtext: root.hasSavedSelection ? Tr.tr("Удалить «%1» из списка").arg(root.editName) : Tr.tr("Профиль ещё не сохранён")
            trailingIcon: "chevron_right"
            disabled: root.busy || !root.hasSavedSelection
            onClicked: root.deleteProfile()
        }
    }
}
