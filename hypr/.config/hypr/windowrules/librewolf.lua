-- =========================================================
-- 🌐 LIBREWOLF BROWSER
-- =========================================================

local librewolfClass = "^(librewolf)$"

hl.window_rule({
    name = "librewolf-browser",
    match = {
        initial_class = librewolfClass,
    },
    no_blur = true,
    opacity = "1 override 1 override",
    --border_color = "rgb(d05d0e)",
})

hl.window_rule({
    name = "librewolf-browser-pinned",
    match = {
        initial_class = librewolfClass,
	pin = true,
    },
    no_blur = true,
    opacity = "1 override 1 override 1 override",
})

hl.window_rule({
    name = "librewolf-picture-in-picture",
    match = {
        initial_class = librewolfClass,
	initial_tittle = "Picture-in-Picture",
    },
    no_blur = true,
    opacity = "1 override 1 override 1 override",
})
