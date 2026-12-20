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

function HUDLayout.GetPosition(id, defaultX, defaultY)
    local offsetX, offsetY = HUDLayout.GetOffset(id)
    return math.floor(defaultX + offsetX), math.floor(defaultY + offsetY)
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
    local sw, sh = ScrW(), ScrH()
    local barW, barH = 270, 20
    local centerX = math.floor(sw / 2)
    local barX = centerX - math.floor(barW / 2)
    local healthY = sh - 20 - barH
    local armorY = healthY - 42
    local bloodY = armorY - 42

    local portraitX = barX - 112
    local portraitY = sh - 109
    local teleportX = barX + barW + 16
    local teleportY = sh - 90
    local activeX = teleportX + 68
    local activeY = teleportY
    local manaX = portraitX - 20
    local manaY = portraitY + 5

    local defaults = {
        health = { x = 20, y = healthY },
        armor = { x = 20, y = healthY - 52 },
        bloodarmor = { x = 20, y = healthY - 104 },
        portrait = { x = 20 + barW + 16, y = sh - 20 - 96 },
        teleport = { x = 20 + barW + 16 + 96 + 16, y = sh - 20 - 96 + 16 },
        activeitem = { x = 20 + barW + 16 + 96 + 16 + 64 + 40, y = sh - 20 - 96 + 16 },
        mana = { x = 20 + barW + 16 + 96 + 16 - 10 - 15, y = sh - 20 - 96 + 16 },
    }

    local targets = {
        health = { x = barX, y = healthY },
        armor = { x = barX, y = armorY },
        bloodarmor = { x = barX, y = bloodY },
        portrait = { x = portraitX, y = portraitY },
        teleport = { x = teleportX, y = teleportY },
        activeitem = { x = activeX, y = activeY },
        mana = { x = manaX, y = manaY },
    }

    local offsets = {}
    for id, target in pairs(targets) do
        local base = defaults[id]
        offsets[id] = { x = target.x - base.x, y = target.y - base.y }
    end
    offsets.weaponselect = { x = 0, y = 0 }
    offsets.target = { x = 0, y = 0 }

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
