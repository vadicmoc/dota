BOOK_DOTA = BOOK_DOTA or {}
BOOK_DOTA.Chat = BOOK_DOTA.Chat or {}

local CVAR_FLAGS = bit.bor(FCVAR_ARCHIVE, FCVAR_REPLICATED)

BOOK_DOTA.Chat.Enabled = CreateConVar(
    "bookdota_chat_enabled", "1", CVAR_FLAGS,
    "Включить кастомный чат Book Dota (1 = да, 0 = стандартный GMod)"
)

BOOK_DOTA.Chat.ShowAchTags = CreateConVar(
    "bookdota_chat_show_ach", "1", CVAR_FLAGS,
    "Показывать иконки ачивок перед ником в чате"
)

BOOK_DOTA.Chat.Tags = {
    ["ach_fb"]       = "ach/fb.png",
    ["ach_rampage"]  = "ach/rampage.png",
    ["ach_op"]       = "ach/op.png",
    ["ach_time"]     = "ach/time.png",
    ["ach_und"]      = "ach/und.png",
    ["ach_gol"]      = "ach/gol.png",
    ["ach_ovl"]      = "ach/ovl.png",
    ["ach_tycoon"]   = "ach/tycoon.png",
    ["ach_untouch"]  = "ach/untouchable.png",
    ["ach_last"]     = "ach/last_stand.png",
    ["ach_grave"]    = "ach/gravedigger.png",
    ["ach_pac"]      = "ach/pac.png",
    ["ach_rat"]      = "ach/rat.png",
		    ["ach_def_10"]   = "ach/def_10png",
	    ["ach_def_25"]   = "ach/def_25.png",
    ["ach_def_50"]   = "ach/def_50.png",
    ["ach_def_100"]  = "ach/def_100.png",
}

BOOK_DOTA.Chat.HistoryLimit = 150

BOOK_DOTA.Chat.Colors = {
    system   = Color(220, 220, 220), -- Ярче
    ally     = Color(120, 255, 120), -- Ярче
    enemy    = Color(255, 120, 120), -- Ярче
    spectator= Color(200, 200, 255),
    default  = Color(255, 255, 255),
    error    = Color(255, 100, 100),
}

if CLIENT then
    surface.CreateFont("BookDota_Chat", {
        font = "Segoe UI", size = 21, weight = 600, antialias = true -- Было 16
    })
    surface.CreateFont("BookDota_ChatBold", {
        font = "Segoe UI", size = 21, weight = 800, antialias = true -- Было 16
    })
    surface.CreateFont("BookDota_ChatInput", {
        font = "Segoe UI", size = 23, weight = 500, antialias = true -- Было 18
    })
    surface.CreateFont("BookDota_ChatSmall", {
        font = "Segoe UI", size = 18, weight = 700, antialias = true -- Было 13
    })
end