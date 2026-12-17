BOOK_DOTA = BOOK_DOTA or {}

local PRESET_DIR = "book_dota/spawn_presets/"
local DATA_DIR   = "book_dota_spawns/"

local function GetMapName() return string.lower(game.GetMap()) end
local function GetModeSuffix()
    if BOOK_DOTA.GAME_MODE == 4 then return "_defense" end
    return ""
end

local function GetPresetPath()
    return PRESET_DIR .. GetMapName() .. GetModeSuffix() .. ".lua"
end

local function GetDataPath()
    return DATA_DIR .. GetMapName() .. GetModeSuffix() .. ".txt"
end

local function EnsureDataDir()
    if not file.IsDir(DATA_DIR, "DATA") then
        file.CreateDir(DATA_DIR)
    end
end

-- =========================================================
-- Чтение пресета через CompileString
-- =========================================================
local function ReadPreset()
    local path = GetPresetPath()

    if not file.Exists(path, "LUA") then
        print("[BookDota] Preset not found: " .. path)
        return nil
    end

    local raw = file.Read(path, "LUA")
    if not raw or raw == "" then
        print("[BookDota] Preset file is empty: " .. path)
        return nil
    end

    local fn, err = CompileString(raw, path)
    if not fn then
        print("[BookDota] CompileString failed: " .. tostring(err))
        return nil
    end

    local ok, content = pcall(fn)
    if not ok then
        print("[BookDota] Preset execution failed: " .. tostring(content))
        return nil
    end

    if type(content) ~= "string" or content == "" then
        print("[BookDota] Preset did not return string, got: " .. type(content))
        return nil
    end

    content = content:gsub("^\239\187\191", "")

    local jOk, parsed = pcall(util.JSONToTable, content)
    if not jOk or not parsed or type(parsed) ~= "table" or #parsed == 0 then
        print("[BookDota] Invalid JSON in preset: " .. path)
        return nil
    end

    return content, #parsed
end

-- =========================================================
-- Проверка валидности data-файла
-- =========================================================
local function IsDataFileValid()
    local path = GetDataPath()
    if not file.Exists(path, "DATA") then return false end
    local content = file.Read(path, "DATA")
    if not content or content == "" then return false end
    local ok, parsed = pcall(util.JSONToTable, content)
    return ok and type(parsed) == "table" and #parsed > 0
end

-- =========================================================
-- Копирование пресета в data
-- =========================================================
local function CopyPresetToData(force)
    EnsureDataDir()
    local path = GetDataPath()

    if not force and IsDataFileValid() then
        return false, "exists"
    end

    local content, count = ReadPreset()
    if not content then
        return false, "no_preset"
    end

    file.Write(path, content)
    return true, count
end

-- =========================================================
-- Публичный вход
-- =========================================================
function BOOK_DOTA:EnsureMapSpawnsFromPreset()
    local copied, info = CopyPresetToData(false)

    if copied then
        print(string.format(
            "[BookDota] Loaded preset for '%s' from addon → data (%d nodes)",
            game.GetMap(), info or 0))

        -- ВАРИАНТ B: сразу грузим ноды и ставим флаг,
        -- чтобы sv_spawn_io.lua не загрузил их повторно
        if BOOK_DOTA.LoadSpawns then
            BOOK_DOTA:LoadSpawns()
            BOOK_DOTA._spawnsAlreadyLoaded = true
        end

        return true
    end

    if info == "exists" then
        -- data-файл уже был — его загрузит sv_spawn_io.lua
        return false
    end

    if info == "no_preset" then
        if BOOK_DOTA.EnsureMapSpawns then
            BOOK_DOTA:EnsureMapSpawns()
        end
    end

    return false
end

-- =========================================================
-- Хук
-- =========================================================
hook.Add("InitPostEntity", "BookDota_LoadPresets", function()
    timer.Simple(0, function()
        BOOK_DOTA:EnsureMapSpawnsFromPreset()
    end)
end)

-- =========================================================
-- Команды
-- =========================================================
concommand.Add("bookdota_load_preset", function(ply, cmd, args)
    if IsValid(ply) and not ply:IsSuperAdmin() then
        ply:ChatPrint("[Dota] Superadmin only.")
        return
    end

    local force = (args[1] or ""):lower() == "force"
    local copied, info = CopyPresetToData(force)

    local msg
    if copied then
        msg = string.format("[Dota] Preset '%s' copied to data (%d nodes).", game.GetMap(), info or 0)
    elseif info == "exists" then
        msg = "[Dota] Data file already exists. Use 'bookdota_load_preset force' to overwrite."
    else
        msg = "[Dota] No preset in addon for this map."
    end

    if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end

    if copied then
        if BOOK_DOTA.ClearSpawnNodes then BOOK_DOTA:ClearSpawnNodes() end
        if BOOK_DOTA.LoadSpawns then BOOK_DOTA:LoadSpawns() end
    end
end)

concommand.Add("bookdota_preset_info", function(ply)
    if IsValid(ply) and not ply:IsSuperAdmin() then return end

    local presetPath = GetPresetPath()
    local dataPath   = GetDataPath()

    local lines = {
        "[BookDota] Preset info for '" .. game.GetMap() .. "':",
        "  addon preset: " .. presetPath ..
            " → " .. (file.Exists(presetPath, "LUA") and "EXISTS" or "missing"),
        "  data file:    " .. dataPath ..
            " → " .. (file.Exists(dataPath, "DATA") and "EXISTS" or "missing"),
        "  data valid:   " .. tostring(IsDataFileValid()),
    }

    for _, line in ipairs(lines) do
        if IsValid(ply) then ply:ChatPrint(line) else print(line) end
    end
end)