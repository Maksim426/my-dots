hl.window_rule({
    match             = { class = "^scrcpy$" },
    float             = true,
    keep_aspect_ratio = true,
})

hl.config({
    input = {
        kb_layout  = "us,ru",
        kb_options = "grp:alt_shift_toggle",
    },
})
