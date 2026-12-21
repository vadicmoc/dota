BOOK_DOTA = BOOK_DOTA or {}

-- Independent HUD offsets, saved locally through archived client convars.
-- Offsets are relative to each element's default screen position.
BOOK_DOTA.HUDLayout = BOOK_DOTA.HUDLayout or {}
local HUDLayout = BOOK_DOTA.HUDLayout

HUDLayout.Elements = {
    { id = "health",       name = "Health Bar" },
    { id = "armor",        name = "Armor Bar" },
    { id = "bloodarmor",   name = "Book Blood Armor & Leech" },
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

-- Dark Moon HUD distortion uses sudden, independent position jumps.
local chaosOffsets = {}
local nextChaosUpdate = 0

for _, element in ipairs(HUDLayout.Elements) do
    chaosOffsets[element.id] = { x = 0, y = 0 }
end

hook.Add("Think", "BookDota_DarkMoon_HUDJumps", function()
    if not GetGlobalBool("BookDota_DarkMoon", false) then
        nextChaosUpdate = 0
        for _, element in ipairs(HUDLayout.Elements) do
            chaosOffsets[element.id].x = 0
            chaosOffsets[element.id].y = 0
        end
        return
    end

    local now = CurTime()
    if now < nextChaosUpdate then return end

    -- Every element jumps to a new random position roughly 8-12 times
    -- per second. There is deliberately no interpolation between positions.
    nextChaosUpdate = now + math.Rand(0.08, 0.13)
    local width = ScrW()
    local height = ScrH()

    for _, element in ipairs(HUDLayout.Elements) do
        local offset = chaosOffsets[element.id]
        offset.x = math.Rand(-width * 0.55, width * 0.55)
        offset.y = math.Rand(-height * 0.65, height * 0.65)
    end
end)

function HUDLayout.GetChaosOffset(id)
    if not GetGlobalBool("BookDota_DarkMoon", false) then return 0, 0 end

    local offset = chaosOffsets[id]
    if not offset then return 0, 0 end
    return offset.x, offset.y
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
