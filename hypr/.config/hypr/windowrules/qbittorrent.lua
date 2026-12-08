--    "class": "org.qbittorrent.qBittorrent",
--    "title": "Woo.Una.Abogada.Extraordinaria.S01E07.2022.WEB-DL.1080p-Dual-Lat",
--    "initialClass": "org.qbittorrent.qBittorrent",
--    "initialTitle": "Woo.Una.Abogada.Extraordinaria.S01E07.2022.WEB-DL.1080p-Dual-Lat",

--    "class": "org.qbittorrent.qBittorrent",
--    "title": "qBittorrent v5.3.1",
--    "initialClass": "org.qbittorrent.qBittorrent",
--    "initialTitle": "qBittorrent v5.3.1",

-- =========================================================
-- 🌐 Bitqtorrent
-- =========================================================

local qBittorrentClass = "^(org.qbittorrent.qBittorrent)$"

hl.window_rule({
    name = "qBittorrent",
    match = {
        initial_class = bitqtorrentClass,
        initial_title = "qBittorrent v5.3.1",
    },
    no_blur = true,
    opacity = "1 override 1 override",
    float = true,
})
