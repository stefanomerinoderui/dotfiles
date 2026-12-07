-- =========================================================
-- 💬 DISCORD
-- =========================================================
discord_class = "^(discord|com.discordapp.Discord)$"

hl.window_rule({
    name = "Discord-Main",
    match = {
        class = discord_class,
        initial_title = "Discord",
    },
    opacity = "1.0 override 1.0 override",
})

hl.window_rule({
    name = "Discord-PopUp",
    match = {
        class = discord_class,
        initial_title = "Discord Popout",
    },
    opacity = "1.0 override 1.0 override",
    float = true,
})

hl.window_rule({
    name = "discord",
    match = {
        class = discord_class,
    },
    workspace = "special:discord silent",
    float = false,
})
