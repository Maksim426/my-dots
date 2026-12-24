-- Пользовательские бинды Caelestia/Hyprland (этот файл не перезаписывается обновлениями шелла)

-- Ч/б тема иконок (генерируется ~/.local/bin/mono-icons, обновляется mono-icons.timer)
hl.env("QS_ICON_THEME", "Mono-Generated")

-- Две боковые кнопки мыши (BTN_SIDE=275 «назад», BTN_EXTRA=276 «вперёд»):
-- в браузерах — назад/вперёд по истории, в остальных приложениях — Undo/Redo.
-- Логика выбора действия: ~/.local/bin/mouse-side-buttons (нужен ydotoold.service)
hl.bind("mouse:275", hl.dsp.exec_cmd("/home/maksim/.local/bin/mouse-side-buttons back"))
hl.bind("mouse:276", hl.dsp.exec_cmd("/home/maksim/.local/bin/mouse-side-buttons forward"))

-- OpenCode на Super+O (по умолчанию)
hl.bind("SUPER + O", hl.dsp.exec_cmd("/home/maksim/Applications/opencode.AppImage"))

-- DeepSeek Harness на Super+D
hl.bind("SUPER + D", hl.dsp.exec_cmd("/usr/bin/deepseek-harness"))

-- Запись кадров экрана на 8 секунд (разбор запуска по кадрам)
hl.bind("SUPER + SHIFT + R", hl.dsp.exec_cmd("/home/maksim/.local/bin/capture-launch.sh"))

-- Цикл обоев (следующий из списка обоев)
hl.bind("SUPER + W", hl.dsp.exec_cmd("/home/maksim/.local/bin/wallpaper-cycle"))

-- Bionic (AppImage, локальный запуск LLM) — как OpenCode: плавающее окно по центру
hl.window_rule({
    match  = { class = "ai\\.elementlabs\\.bionic" },
    float  = true,
    center = true,
    size   = "1100 750",
})

-- Canon G3030 (печать/сканирование по сети): плавающее окно по центру
hl.window_rule({
    match  = { class = "canon-g3030" },
    float  = true,
    center = true,
    size   = "980 780",
})



-- Окна Android (scrcpy): всегда плавающие, по центру, без рамки/скруглений/тени,
-- чтобы вокруг трансляции не было серых краёв.
local vars = require("variables")

hl.window_rule({
    match = { class = "^scrcpy$" },
    float = true,
    center = true,
    border_size = 0,
    rounding = vars.windowRounding,
    no_shadow = true,
    no_blur = true,
    -- Соотношение сторон видео сохраняется при растягивании окна: без серых полей.
    keep_aspect_ratio = true,
    no_max_size = true,
})

-- Глобальный режим окон сохраняется между запусками: каждое новое окно
-- получает текущий режим (float/tile) из ~/.config/hypr/window-mode
hl.on("window.open", function(w)
    if w and w.address then
        hl.exec_cmd("/home/maksim/.local/bin/wm-mode apply " .. w.address)
    end
end)

hl.config({
    input = {
        kb_layout  = "us,ru",
        kb_options = "grp:alt_shift_toggle",
    },
})

-- Живой фон: при старте сессии применить последние обои (видео -> mpvpaper)
hl.on("hyprland.start", function()
    hl.exec_cmd("sleep 5 && /home/maksim/.config/caelestia/wallpaper-hook.sh")
end)

-- Живые обои ставятся на паузу, пока открыто полноэкранное окно (игры/видео)
hl.on("hyprland.start", function()
    hl.exec_cmd("/home/maksim/.local/bin/mpvpaper-autopause")
end)

-- WaySwitch отключён по просьбе (сервис wayswitch.service disabled)

-- Настройки Caelestia (Nexus) по Super+I
hl.bind("SUPER + I", hl.dsp.exec_cmd("caelestia shell nexus open"))

-- При старте сессии применить сохранённый режим раскладки окон (dwindle/master)
hl.on("hyprland.start", function()
    hl.exec_cmd("/home/maksim/.local/bin/wm-mode layout-apply")
end)

-- Antigravity на Super+A
hl.bind("SUPER + A", hl.dsp.exec_cmd("/home/maksim/.local/bin/antigravity"))
