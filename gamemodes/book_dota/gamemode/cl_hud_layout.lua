BOOK_DOTA = BOOK_DOTA or {}

-- Independent HUD offsets, saved locally through archived client convars.
-- Offsets are relative to each element's default screen position.
BOOK_DOTA.HUDLayout = BOOK_DOTA.HUDLayout or {}
local HUDLayout = BOOK_DOTA.HUDLayout

HUDLayout.Elements = {
    { id = "health",       name = "Полоса здоровья" },
    { id = "armor",        name = "Полоса брони" },
    { id = "bloodarmor",   name = "Полоса кровавой брони" },
    { id = "portrait",     name = "Портрет и уровень" },
    { id = "teleport",     name = "Телепорт и бинд" },
    { id = "activeitem",   name = "Активный предмет и переключатели" },
    { id = "mana",         name = "Полоса маны" },
    { id = "weaponselect", name = "Окно выбора оружия" },
    { id = "target",       name = "Target HUD" },
}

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
