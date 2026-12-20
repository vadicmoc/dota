BOOK_DOTA = BOOK_DOTA or {}

-- Independent HUD offsets, saved locally through archived client convars.
-- Offsets are relative to each element's default screen position.
BOOK_DOTA.HUDLayout = BOOK_DOTA.HUDLayout or {}
local HUDLayout = BOOK_DOTA.HUDLayout

HUDLayout.Elements = {
    { id = "health",       name = "Health Bar" },
    { id = "armor",        name = "Armor Bar" },
    { id = "bloodarmor",   name = "Blood Armor Bar" },
    { id = "portrait",     name = "Character Portrait & Level" },
    { id = "teleport",     name = "Teleport & Keybind" },
    { id = "activeitem",   name = "Active Item & Switch Buttons" },
    { id = "mana",         name = "Mana Bar" },
    { id = "weaponselect", name = "Weapon Select" },
    { id = "target",       name = "Target HUD" },
    { id = "minimap",      name = "Minimap" },
}

HUDLayout.PresetFile = "bookdota/hud_presets.json"

local function ConVarName(id, axis)
    return "bookdota_hud_" .. id .. "_" .. axis
end

for _, element in ipairs(HUDLayout.Elements) do
    CreateClientConVar(ConVarName(element.id, "x"), "0", true, false,
        "HUD X offset: " .. element.name)
    CreateClientConVar(ConVarName(element.id, "y"), "0", true, false,
        "HUD Y offset: " .. element.name)
end

function HUDLayout.GetOffset(id)
    local x = GetConVar(ConVarName(id, "x"))
    local y = GetConVar(ConVarName(id, "y"))
    return x and x:GetInt() or 0, y and y:GetInt() or 0
end

-- Dark Moon HUD distortion: each HUD element drifts independently
-- across the screen using smooth, out-of-phase oscillations.
local chaosPhases = {
    health = 0.2, armor = 1.1, bloodarmor = 2.0, portrait = 2.8,
    teleport = 3.7, activeitem = 4.5, mana = 5.3,
    weaponselect = 0.8, target = 2.6, minimap = 4.1
}

function HUDLayout.GetChaosOffset(id)
    if not GetGlobalBool("BookDota_DarkMoon", false) then return 0, 0 end

    -- Faster, less predictable drift with a much wider vertical spread.
    local t = CurTime() * 2.65
    local phase = chaosPhases[id] or 0
    local width = ScrW()
    local height = ScrH()

    local x = math.sin(t * 1.00 + phase) * width * 0.34
        + math.sin(t * 1.73 + phase * 2.1) * width * 0.20
        + math.cos(t * 2.31 + phase * 0.63) * width * 0.10
    local y = math.cos(t * 1.19 + phase * 1.37) * height * 0.42
        + math.sin(t * 1.91 + phase * 0.73) * height * 0.22
        + math.cos(t * 2.57 + phase * 1.83) * height * 0.12

    return x, y
end

function HUDLayout.GetPosition(id, defaultX, defaultY)
    local offsetX, offsetY = HUDLayout.GetOffset(id)
    local chaosX, chaosY = HUDLayout.GetChaosOffset(id)
    return math.floor(defaultX + offsetX + chaosX),
        math.floor(defaultY + offsetY + chaosY)
end

function HUDLayout.GetOffsets()
    local result = {}
    for _, element in ipairs(HUDLayout.Elements) do
        local x, y = HUDLayout.GetOffset(element.id)
        result[element.id] = { x = x, y = y }
    end
    return result
end

function HUDLayout.ApplyOffsets(offsets)
    offsets = istable(offsets) and offsets or {}
    for _, element in ipairs(HUDLayout.Elements) do
        local value = offsets[element.id] or {}
        RunConsoleCommand(ConVarName(element.id, "x"), tostring(math.floor(tonumber(value.x) or 0)))
        RunConsoleCommand(ConVarName(element.id, "y"), tostring(math.floor(tonumber(value.y) or 0)))
    end
end

function HUDLayout.Reset(id)
    if id then
        RunConsoleCommand(ConVarName(id, "x"), "0")
        RunConsoleCommand(ConVarName(id, "y"), "0")
        return
    end

    for _, element in ipairs(HUDLayout.Elements) do
        RunConsoleCommand(ConVarName(element.id, "x"), "0")
        RunConsoleCommand(ConVarName(element.id, "y"), "0")
    end
end

-- Built-in layouts. Dota 2 uses screen-relative anchors converted to
-- offsets from each HUD element's existing default position.
function HUDLayout.GetBuiltinPresets()
    local offsets = {
        health = { x = 805, y = 10 },
        armor = { x = 805, y = 25 },
        bloodarmor = { x = 805, y = 40 },
        portrait = { x = 405, y = 0 },
        teleport = { x = 670, y = 0 },
        activeitem = { x = 665, y = 0 },
        mana = { x = 270, y = 0 },
        weaponselect = { x = 0, y = 0 },
        target = { x = 0, y = 0 },
        -- Shift the right-anchored default minimap to the lower-left corner.
        minimap = { x = 280 + 48 - ScrW(), y = 0 },
    }

    return {
        default = { name = "Default", builtin = true, offsets = {} },
        dota2 = { name = "Dota 2", builtin = true, offsets = offsets },
    }
end

local function ReadSavedPresets()
    if not file.Exists("bookdota", "DATA") then file.CreateDir("bookdota") end
    if not file.Exists(HUDLayout.PresetFile, "DATA") then return {} end

    local decoded = util.JSONToTable(file.Read(HUDLayout.PresetFile, "DATA") or "")
    if not istable(decoded) then return {} end
    return decoded
end

local function WriteSavedPresets(presets)
    if not file.Exists("bookdota", "DATA") then file.CreateDir("bookdota") end
    file.Write(HUDLayout.PresetFile, util.TableToJSON(presets, true) or "{}")
end

function HUDLayout.GetCustomPresets()
    return ReadSavedPresets()
end

function HUDLayout.SavePreset(name)
    name = string.Trim(tostring(name or ""))
    name = string.sub(name, 1, 32)
    if name == "" then return false, "Enter a preset name." end
    local lowerName = string.lower(name)
    if lowerName == "default" or lowerName == "dota 2" then
        return false, "This name is reserved for a built-in preset."
    end

    local presets = ReadSavedPresets()
    presets[name] = HUDLayout.GetOffsets()
    WriteSavedPresets(presets)
    return true
end

function HUDLayout.DeletePreset(name)
    if not isstring(name) or name == "" then return false end
    local presets = ReadSavedPresets()
    if not presets[name] then return false end
    presets[name] = nil
    WriteSavedPresets(presets)
    return true
end

function HUDLayout.ApplyPreset(id)
    local builtins = HUDLayout.GetBuiltinPresets()
    local preset = builtins[id]
    if preset then
        if id == "default" then
            HUDLayout.Reset()
        else
            HUDLayout.ApplyOffsets(preset.offsets)
        end
        return true
    end

    local custom = ReadSavedPresets()
    if not custom[id] then return false end
    HUDLayout.ApplyOffsets(custom[id])
    return true
end
