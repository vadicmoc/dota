BOOK_DOTA = BOOK_DOTA or {}

if not SERVER then return end

-- =========================================================
-- Применение настроек из меню "Start New Game"
--   ConVars создаются движком из book_dota.txt
--   (имена: bookdota_gamemode, bookdota_match_time, ...).
--   Здесь мы читаем их и применяем к BOOK_DOTA.CONFIG / .DEFENSE / .CREEP_SCALING
-- =========================================================

local function GetInt(name, default)
    local cv = GetConVar(name)
    if not cv then return default end
    return cv:GetInt()
end

local function GetBool(name, default)
    local cv = GetConVar(name)
    if not cv then return default end
    return cv:GetBool()
end

local function ApplyPregameFromConVars()
    -- =========================================================
    -- GAME MODE
    -- =========================================================
    local mode = GetInt("bookdota_gamemode", nil)
    if mode and mode >= 1 and mode <= 4 then
        BOOK_DOTA.GAME_MODE = mode
    end

    -- =========================================================
    -- CONFIG
    -- =========================================================
    BOOK_DOTA.CONFIG = BOOK_DOTA.CONFIG or {}

    local mt = GetInt("bookdota_match_time", nil)
    if mt and mt > 0 then BOOK_DOTA.CONFIG.MATCH_TIME = mt end

    local pt = GetInt("bookdota_prep_time", nil)
    if pt and pt > 0 then BOOK_DOTA.CONFIG.PREP_TIME = pt end

    local ktw = GetInt("bookdota_kills_to_win", nil)
    if ktw and ktw > 0 then BOOK_DOTA.CONFIG.KILLS_TO_WIN = ktw end

    local rt = GetInt("bookdota_respawn_time", nil)
    if rt and rt > 0 then BOOK_DOTA.CONFIG.RESPAWN_TIME = rt end

    local sg = GetInt("bookdota_start_gold", nil)
    if sg and sg >= 0 then BOOK_DOTA.CONFIG.START_GOLD_BASE = sg end

    local mw = GetInt("bookdota_max_weapons", nil)
    if mw and mw > 0 then BOOK_DOTA.CONFIG.MAX_WEAPONS = mw end

    local rpm = GetInt("bookdota_rounds_per_map", nil)
    if rpm and rpm > 0 then BOOK_DOTA.CONFIG.ROUNDS_PER_MAP = rpm end

    local be = GetConVar("bookdota_boundary_enabled")
    if be then
        BOOK_DOTA.CONFIG.BOUNDARY_ENABLED = be:GetBool()
    end

    local bmd = GetInt("bookdota_boundary_max_dist", nil)
    if bmd and bmd > 0 then BOOK_DOTA.CONFIG.BOUNDARY_MAX_DISTANCE = bmd end

    -- =========================================================
    -- CREEP SCALING
    -- =========================================================
    BOOK_DOTA.CREEP_SCALING = BOOK_DOTA.CREEP_SCALING or {}
    local csm = GetInt("bookdota_creep_scale_max", nil)
    if csm and csm > 0 then BOOK_DOTA.CREEP_SCALING.MAX_MULT = csm end

    -- =========================================================
    -- DEFENSE
    -- =========================================================
    BOOK_DOTA.DEFENSE = BOOK_DOTA.DEFENSE or {}
    local dwi = GetInt("bookdota_def_wave_interval", nil)
    if dwi and dwi > 0 then BOOK_DOTA.DEFENSE.WAVE_INTERVAL = dwi end

    local dfwd = GetInt("bookdota_def_first_wave", nil)
    if dfwd and dfwd > 0 then BOOK_DOTA.DEFENSE.FIRST_WAVE_DELAY = dfwd end


    print(string.format(
        "[BookDota] Pregame from ConVars: GAME_MODE=%s MATCH_TIME=%s PREP_TIME=%s MAX_WEAPONS=%s DEFENSE.WAVE_INTERVAL=%s",
        tostring(BOOK_DOTA.GAME_MODE),
        tostring(BOOK_DOTA.CONFIG.MATCH_TIME),
        tostring(BOOK_DOTA.CONFIG.PREP_TIME),
        tostring(BOOK_DOTA.CONFIG.MAX_WEAPONS),
        tostring(BOOK_DOTA.DEFENSE and BOOK_DOTA.DEFENSE.WAVE_INTERVAL)
    ))
end

-- =========================================================
-- Применение при инициализации сервера
--   LoadGameInfo вызывается движком на выделенном сервере
--   до InitPostEntity — ConVars из меню уже установлены.
--   На listen-сервере LoadGameInfo может не вызываться,
--   поэтому дублируем в InitPostEntity.
-- =========================================================
function GM:LoadGameInfo()
    ApplyPregameFromConVars()
end

hook.Add("InitPostEntity", "BookDota_ApplyPregameConVars", function()
    ApplyPregameFromConVars()
end)