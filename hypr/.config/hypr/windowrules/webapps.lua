-- =========================================================
-- 📱 WEB APPS
-- =========================================================

-- >> YOUTUBE MUSIC (Web App) Chromium
hl.window_rule({
    name = "webapp-ytmusic-chromium",
    match = {
        class = "^(.*-music.youtube.com__-Default)$",
    },
    workspace = "special:ytmusic silent",
    float = false,
})

-- >> WHATSAPP (Web App) Chromium
hl.window_rule({
    name = "webapp-whatsapp-chromium",
    match = {
        class = "^(.*-web.whatsapp.com__-Default)$",
    },
    workspace = "special:whatsapp silent",
    float = false,
})

-- >> YOUTUBE MUSIC (Web App) Firefox
hl.window_rule({
    name = "webapp-ytmusic-firefox",
    match = {
        class = "^(WebApp-YoutubeMusicFirefox9829)$",
    },
    workspace = "special:ytmusic silent",
    float = false,
})

-- >> WHATSAPP (Web App) Firefox
hl.window_rule({
    name = "webapp-whatsapp-firefox",
    match = {
        class = "^(WebApp-WhatsappWebFirefox7350)$",
    },
    workspace = "special:whatsapp silent",
    float = false,
})
