BOOK_DOTA = BOOK_DOTA or {}

util.AddNetworkString("BookDota_OpenGameEditor")
util.AddNetworkString("BookDota_GameEditor_Request")
util.AddNetworkString("BookDota_GameEditor_Data")
util.AddNetworkString("BookDota_GameEditor_SetValue")
util.AddNetworkString("BookDota_GameEditor_Generate")
util.AddNetworkString("BookDota_GameConfigSync")

local CONFIG_FILE = "book_dota_game_config.json"
local OVERRIDES = {}

local function IsAdmin(ply)
    return IsValid(ply) and ply:IsPlayer() and (ply:IsAdmin() or ply:IsSuperAdmin())
end

local function ValueKind(value)
    if isvector(value) then return "vector" end
    if isangle(value) then return "angle" end
    if (isfunction(IsColor) and IsColor(value)) or type(value) == "Color" then return "color" end

    local kind = type(value)
    if kind == "number" or kind == "boolean" or kind == "string" then return kind end
    return nil
end

local function FormatValue(value, kind)
    if kind == "boolean" then return value and "true" or "false" end
    if kind == "vector" or kind == "angle" then return tostring(value) end
    if kind == "color" then
        return string.format("%d %d %d %d", value.r or 255, value.g or 255, value.b or 255, value.a or 255)
    end
    return tostring(value)
end

local function SplitPath(path)
    local result = {}
    for part in string.gmatch(path or "", "[^|]+") do
        local numeric = tonumber(part)
        result[#result + 1] = numeric and math.floor(numeric) or part
    end
    return result
end

local function ResolvePath(rootName, path)
    local root = rootName == "AUTOGEN" and BOOK_DOTA.AUTOGEN_CONFIG
        or rootName == "CONFIG" and BOOK_DOTA.CONFIG
    if not istable(root) then return nil end

    local parts = SplitPath(path)
    if #parts == 0 then return nil end

    local parent = root
    for i = 1, #parts - 1 do
        if not istable(parent) then return nil end
        parent = parent[parts[i]]
    end

    if not istable(parent) then return nil end
    local key = parts[#parts]
    return parent, key, parent[key]
end

local function ParseValue(raw, current)
    local kind = ValueKind(current)
    raw = tostring(raw or "")

    if kind == "number" then
        local value = tonumber(raw)
        if not value or value ~= value then return nil end
        return math.Clamp(value, -1000000000, 1000000000)
    elseif kind == "boolean" then
        raw = string.lower(string.Trim(raw))
        if raw == "true" or raw == "1" or raw == "yes" then return true end
        if raw == "false" or raw == "0" or raw == "no" then return false end
        return nil
    elseif kind == "string" then
        if #raw > 512 then return nil end
        return raw
    elseif kind == "vector" or kind == "angle" or kind == "color" then
        local nums = {}
        for part in string.gmatch(raw, "[-+]?[%d%.]+") do
            nums[#nums + 1] = tonumber(part)
        end
        if #nums < 3 then return nil end
        if kind == "vector" then
            return Vector(nums[1], nums[2], nums[3])
        elseif kind == "angle" then
            return Angle(nums[1], nums[2], nums[3])
        end
        return Color(
            math.Clamp(math.floor(nums[1]), 0, 255),
            math.Clamp(math.floor(nums[2]), 0, 255),
            math.Clamp(math.floor(nums[3]), 0, 255),
            math.Clamp(math.floor(nums[4] or 255), 0, 255)
        )
    end

    return nil
end

local function ApplyOverride(rootName, path, raw)
    local parent, key, current = ResolvePath(rootName, path)
    if not parent then return false end

    local value = ParseValue(raw, current)
    if value == nil then return false end

    parent[key] = value
    return true
end

local function LoadOverrides()
    if not file.Exists(CONFIG_FILE, "DATA") then return end
    local decoded = util.JSONToTable(file.Read(CONFIG_FILE, "DATA") or "")
    if not istable(decoded) then return end

    for id, raw in pairs(decoded) do
        if not isstring(id) or not istable(raw)
            or not isstring(raw.root) or not isstring(raw.path) or not isstring(raw.value) then
            continue
        end

        -- The autogen table is created by sv_autogen_spawns.lua later.
        -- Keep those records pending until that module publishes the table.
        if raw.root == "AUTOGEN" and not BOOK_DOTA.AUTOGEN_CONFIG then
            OVERRIDES[id] = raw
            continue
        end

        if ApplyOverride(raw.root, raw.path, raw.value) then
            OVERRIDES[id] = raw
        end
    end
end

function BOOK_DOTA.ApplyAutogenEditorOverrides()
    if not istable(BOOK_DOTA.AUTOGEN_CONFIG) then return end

    for id, raw in pairs(OVERRIDES) do
        if raw.root == "AUTOGEN" then
            ApplyOverride("AUTOGEN", raw.path, raw.value)
        end
    end
end

local function SaveOverrides()
    file.Write(CONFIG_FILE, util.TableToJSON(OVERRIDES, true) or "{}")
end

local function Flatten(rootName, source, output, prefix)
    if not istable(source) then return end

    local keys = {}
    for key in pairs(source) do keys[#keys + 1] = key end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)

    for _, key in ipairs(keys) do
        local value = source[key]
        local kind = ValueKind(value)
        local path = prefix == "" and tostring(key) or (prefix .. "|" .. tostring(key))

        if kind then
            output[#output + 1] = {
                root = rootName,
                path = path,
                label = path:gsub("|", "  /  "),
                kind = kind,
                value = FormatValue(value, kind),
            }
        elseif istable(value) then
            Flatten(rootName, value, output, path)
        end
    end
end

local function BuildEditorData()
    local config, autogen = {}, {}
    Flatten("CONFIG", BOOK_DOTA.CONFIG or {}, config, "")
    Flatten("AUTOGEN", BOOK_DOTA.AUTOGEN_CONFIG or {}, autogen, "")

    return {
        config = config,
        autogen = autogen,
        mode = BOOK_DOTA.GAME_MODE == 4 and "Defense" or "Normal",
        maxLines = BOOK_DOTA.GAME_MODE == 4 and 4 or 3,
        defaultLines = BOOK_DOTA.GAME_MODE == 4
            and ((BOOK_DOTA.AUTOGEN_CONFIG and BOOK_DOTA.AUTOGEN_CONFIG.DEFAULT_LANE_COUNT_DEFENSE) or 4)
            or ((BOOK_DOTA.AUTOGEN_CONFIG and BOOK_DOTA.AUTOGEN_CONFIG.DEFAULT_LANE_COUNT_NORMAL) or 3),
    }
end

local function SendEditor(ply)
    if not IsAdmin(ply) then return end
    net.Start("BookDota_GameEditor_Data")
        net.WriteTable(BuildEditorData())
    net.Send(ply)
end

net.Receive("BookDota_GameEditor_Request", function(_, ply)
    SendEditor(ply)
end)

net.Receive("BookDota_GameEditor_SetValue", function(_, ply)
    if not IsAdmin(ply) then return end

    local rootName = net.ReadString()
    local path = net.ReadString()
    local raw = net.ReadString()

    if (rootName ~= "CONFIG" and rootName ~= "AUTOGEN")
        or #path > 256 or #raw > 512 then return end

    if not ApplyOverride(rootName, path, raw) then
        ply:ChatPrint("[Dota] Invalid value or unsupported setting.")
        return
    end

    OVERRIDES[rootName .. "|" .. path] = {
        root = rootName,
        path = path,
        value = raw,
    }
    SaveOverrides()

    -- Shared game settings also need to be updated on clients immediately.
    if rootName == "CONFIG" then
        net.Start("BookDota_GameConfigSync")
            net.WriteTable(BOOK_DOTA.CONFIG)
        net.Broadcast()
    end

    ply:ChatPrint("[Dota] Updated " .. rootName .. ": " .. path:gsub("|", " / "))
end)

net.Receive("BookDota_GameEditor_Generate", function(_, ply)
    if not IsAdmin(ply) then return end

    local lineCount = net.ReadUInt(4)
    local maxLines = BOOK_DOTA.GAME_MODE == 4 and 4 or 3
    if lineCount < 1 or lineCount > maxLines then
        ply:ChatPrint("[Dota] Invalid lane count for the current game mode.")
        return
    end

    -- The existing generator command handles backup checks, cleanup,
    -- DATA serialization, node loading and activating the generated spawns.
    game.ConsoleCommand("bookdota_regen_spawns force " .. tostring(lineCount) .. "\n")
    ply:ChatPrint(string.format("[Dota] Autogen requested: %s mode, %d lane(s).",
        BOOK_DOTA.GAME_MODE == 4 and "Defense" or "Normal", lineCount))
end)

concommand.Add("bookdota_game_editor", function(ply)
    if not IsAdmin(ply) then
        if IsValid(ply) then ply:ChatPrint("[Dota] Admin only.") end
        return
    end
    net.Start("BookDota_OpenGameEditor")
    net.Send(ply)
end)

-- sh_config.lua and sv_autogen_spawns.lua are included before this file.
LoadOverrides()

hook.Add("PlayerInitialSpawn", "BookDota_GameEditor_ConfigSync", function(ply)
    timer.Simple(2, function()
        if not IsValid(ply) then return end
        net.Start("BookDota_GameConfigSync")
            net.WriteTable(BOOK_DOTA.CONFIG or {})
        net.Send(ply)
    end)
end)
