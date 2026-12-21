BOOK_DOTA = BOOK_DOTA or {}

-- =========================================================
-- PREGAME CONFIG: чтение/запись/применение
-- Хранится в data/book_dota/pregame_config.txt (JSON)
-- =========================================================

local PREGAME_PATH = "book_dota/pregame_config.txt"

-- =========================================================
-- СПИСОК ПОЛЕЙ
--   tab    — вкладка в окне
--   key    — путь в таблице (для вложенных: "CONFIG.MATCH_TIME")
--   label  — заголовок
--   type   — "int" | "float" | "bool" | "string" | "combo"
--   min, max, step — для чисел
--   choices — для combo: { {label=, value=}, ... }
--   default — значение по умолчанию
-- =========================================================

BOOK_DOTA.PREGAME_FIELDS = {
    -- =========================================================
    -- GENERAL
    -- =========================================================
    {
        tab   = "General",
        key   = "GAME_MODE",
        label = "Game mode",
        type  = "combo",
        default = 1,
        choices = {
            { label = "Default",        value = 1 },
            { label = "Third Person",   value = 2 },
            { label = "Rich Mode",      value = 3 },
            { label = "Defense (PvE)",  value = 4 },
            { label = "Shared Gold",     value = 5 },
        },
    },
    {
        tab   = "General",
        key   = "CONFIG.TEAM_BALANCE_MAX_DIFF",
        label = "Team balance max diff",
        type  = "int", min = 0, max = 10, step = 1, default = 1,
    },
    {
        tab   = "General",
        key   = "CONFIG.ROUNDS_PER_MAP",
        label = "Rounds per map",
        type  = "int", min = 1, max = 10, step = 1, default = 2,
    },
    {
        tab   = "General",
        key   = "CONFIG.END_ACTION",
        label = "End action",
        type  = "combo",
        default = "next_round",
        choices = {
            { label = "Next round",     value = "next_round" },
            { label = "Random map",     value = "random_map" },
            { label = "Vote",           value = "vote" },
        },
    },

    -- =========================================================
    -- MATCH
    -- =========================================================
    {
        tab   = "Match",
        key   = "CONFIG.MATCH_TIME",
        label = "Match time (sec)",
        type  = "int", min = 60, max = 3600, step = 30, default = 35 * 60,
    },
    {
        tab   = "Match",
        key   = "CONFIG.PREP_TIME",
        label = "Prep time (sec)",
        type  = "int", min = 1, max = 300, step = 1, default = 5,
    },
    {
        tab   = "Match",
        key   = "CONFIG.KILLS_TO_WIN",
        label = "Kills to win",
        type  = "int", min = 1, max = 500, step = 1, default = 75,
    },
    {
        tab   = "Match",
        key   = "CONFIG.RESPAWN_TIME",
        label = "Respawn time (sec)",
        type  = "int", min = 1, max = 120, step = 1, default = 10,
    },

    -- =========================================================
    -- ECONOMY
    -- =========================================================
    {
        tab   = "Economy",
        key   = "CONFIG.START_GOLD_BASE",
        label = "Starting gold",
        type  = "int", min = 0, max = 5000, step = 25, default = 200,
    },
    {
        tab   = "Economy",
        key   = "CONFIG.FOUNTAIN_SHOP_RADIUS",
        label = "Fountain shop radius",
        type  = "int", min = 100, max = 2000, step = 50, default = 400,
    },

    -- =========================================================
    -- INVENTORY
    -- =========================================================
    {
        tab   = "Inventory",
        key   = "CONFIG.MAX_WEAPONS",
        label = "Max weapons",
        type  = "int", min = 1, max = 20, step = 1, default = 5,
    },

    -- =========================================================
    -- BOUNDARY
    -- =========================================================
    {
        tab   = "Boundary",
        key   = "CONFIG.BOUNDARY_ENABLED",
        label = "Boundary system enabled",
        type  = "bool", default = false,
    },
    {
        tab   = "Boundary",
        key   = "CONFIG.BOUNDARY_MAX_DISTANCE",
        label = "Max distance from anchor",
        type  = "int", min = 100, max = 20000, step = 100, default = 1600,
    },

    -- =========================================================
    -- CREEP SCALING
    -- =========================================================
    {
        tab   = "Creeps",
        key   = "CREEP_SCALING.MAX_MULT",
        label = "Creep scaling max mult",
        type  = "float", min = 1.0, max = 20.0, step = 0.1, default = 4.0,
    },

    -- =========================================================
    -- DEFENSE
    -- =========================================================
    {
        tab   = "Defense",
        key   = "DEFENSE.PREP_TIME",
        label = "Defense prep time (sec)",
        type  = "int", min = 1, max = 300, step = 1, default = 45,
    },
    {
        tab   = "Defense",
        key   = "DEFENSE.WAVE_INTERVAL",
        label = "Wave interval (sec)",
        type  = "int", min = 5, max = 300, step = 5, default = 30,
    },
    {
        tab   = "Defense",
        key   = "DEFENSE.FIRST_WAVE_DELAY",
        label = "First wave delay (sec)",
        type  = "int", min = 1, max = 120, step = 1, default = 10,
    },
    {
        tab   = "Defense",
        key   = "DEFENSE.WAVE_BASE_COUNT",
        label = "Creeps per wave (base)",
        type  = "int", min = 1, max = 50, step = 1, default = 4,
    },
    {
        tab   = "Defense",
        key   = "DEFENSE.WAVE_GROWTH_EVERY",
        label = "Growth: +1 creep every N waves",
        type  = "int", min = 1, max = 20, step = 1, default = 3,
    },
    {
        tab   = "Defense",
        key   = "DEFENSE.WAVE_MAX_COUNT",
        label = "Max creeps per wave",
        type  = "int", min = 1, max = 100, step = 1, default = 16,
    },
}

-- =========================================================
-- ПОРЯДОК ВКЛАДОК
-- =========================================================
BOOK_DOTA.PREGAME_TABS = {
    "General", "Match", "Economy", "Inventory",
    "Boundary", "Creeps", "Defense",
}

-- =========================================================
-- ХЕЛПЕРЫ: доступ к вложенным ключам
-- =========================================================
local function SplitKey(key)
    local parts = {}
    for p in string.gmatch(key, "[^%.]+") do
        parts[#parts + 1] = p
    end
    return parts
end

function BOOK_DOTA.PregameGet(cfg, key)
    local parts = SplitKey(key)
    local cur = cfg
    for i = 1, #parts - 1 do
        if type(cur[parts[i]]) ~= "table" then return nil end
        cur = cur[parts[i]]
    end
    return cur[parts[#parts]]
end

function BOOK_DOTA.PregameSet(cfg, key, value)
    local parts = SplitKey(key)
    local cur = cfg
    for i = 1, #parts - 1 do
        local k = parts[i]
        if type(cur[k]) ~= "table" then cur[k] = {} end
        cur = cur[k]
    end
    cur[parts[#parts]] = value
end

-- =========================================================
-- ДЕФОЛТЫ: собираем из sh_config (или из PREGAME_FIELDS)
-- =========================================================
function BOOK_DOTA.PregameDefaultCfg()
    local cfg = {}
    for _, field in ipairs(BOOK_DOTA.PREGAME_FIELDS) do
        BOOK_DOTA.PregameSet(cfg, field.key, field.default)
    end
    return cfg
end

-- =========================================================
-- ЧТЕНИЕ / ЗАПИСЬ JSON
-- =========================================================
function BOOK_DOTA.PregameLoad()
    if not file.Exists(PREGAME_PATH, "DATA") then
        return nil
    end
    local raw = file.Read(PREGAME_PATH, "DATA")
    if not raw or raw == "" then return nil end

    local ok, parsed = pcall(util.JSONToTable, raw)
    if not ok or type(parsed) ~= "table" then
        print("[BookDota] Pregame: failed to parse " .. PREGAME_PATH)
        return nil
    end
    return parsed
end

function BOOK_DOTA.PregameSave(cfg)
    local dir = "book_dota"
    if not file.IsDir(dir, "DATA") then
        file.CreateDir(dir)
    end
    local ok, json = pcall(util.TableToJSON, cfg, true)
    if not ok or not json then
        print("[BookDota] Pregame: failed to serialize config")
        return false
    end
    file.Write(PREGAME_PATH, json)
    return true
end

-- =========================================================
-- ПРИМЕНЕНИЕ К BOOK_DOTA
--   Вызывается на сервере в LoadGameInfo.
-- =========================================================
function BOOK_DOTA.PregameApply(cfg)
    if type(cfg) ~= "table" then return end

    -- GAME_MODE — специально, отдельным полем
    if cfg.GAME_MODE ~= nil then
        BOOK_DOTA.GAME_MODE = tonumber(cfg.GAME_MODE) or 1
    end

    -- CONFIG.*
    if type(cfg.CONFIG) == "table" then
        BOOK_DOTA.CONFIG = BOOK_DOTA.CONFIG or {}
        for k, v in pairs(cfg.CONFIG) do
            BOOK_DOTA.CONFIG[k] = v
        end
    end

    -- DEFENSE.*
    if type(cfg.DEFENSE) == "table" then
        BOOK_DOTA.DEFENSE = BOOK_DOTA.DEFENSE or {}
        for k, v in pairs(cfg.DEFENSE) do
            BOOK_DOTA.DEFENSE[k] = v
        end
    end

    -- CREEP_SCALING.*
    if type(cfg.CREEP_SCALING) == "table" then
        BOOK_DOTA.CREEP_SCALING = BOOK_DOTA.CREEP_SCALING or {}
        for k, v in pairs(cfg.CREEP_SCALING) do
            BOOK_DOTA.CREEP_SCALING[k] = v
        end
    end

    print(string.format(
        "[BookDota] Pregame applied: GAME_MODE=%s MATCH_TIME=%s PREP_TIME=%s WAVE_INTERVAL=%s",
        tostring(BOOK_DOTA.GAME_MODE),
        tostring(BOOK_DOTA.CONFIG.MATCH_TIME),
        tostring(BOOK_DOTA.CONFIG.PREP_TIME),
        tostring(BOOK_DOTA.DEFENSE and BOOK_DOTA.DEFENSE.WAVE_INTERVAL)
    ))
end