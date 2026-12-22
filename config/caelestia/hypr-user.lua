-- Пользовательские бинды Caelestia/Hyprland (этот файл не перезаписывается обновлениями шелла)

-- Две боковые кнопки мыши (BTN_SIDE=275 «назад», BTN_EXTRA=276 «вперёд»):
-- в браузерах — назад/вперёд по истории, в остальных приложениях — Undo/Redo.
-- Логика выбора действия: ~/.local/bin/mouse-side-buttons (нужен ydotoold.service)
hl.bind("mouse:275", hl.dsp.exec_cmd("/home/maksim/.local/bin/mouse-side-buttons back"))
hl.bind("mouse:276", hl.dsp.exec_cmd("/home/maksim/.local/bin/mouse-side-buttons forward"))

-- OpenCode (AppImage) в плавающем окне на Super+O: фокус/запуск
hl.bind("SUPER + O", hl.dsp.exec_cmd("/home/maksim/.local/bin/opencode-window"))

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



-- Окна Android (scrcpy) по умолчанию тайлятся; плавающий режим включает
-- команда android-float (см. ~/.local/bin/android-mode)

-- Окна Android (scrcpy) открываются невидимыми и проявляются, когда приложение
-- отрисовалось (см. android-app-launch). Так нет мелькания рабочего стола.
hl.window_rule({
    match = { class = "^scrcpy$" },
    workspace = "special:egloading silent",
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
