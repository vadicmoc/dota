BOOK_DOTA = BOOK_DOTA or {}

-- =========================================================
-- ФОРСИРУЕМ СОСТОЯНИЕ lotb-аддона
--   lotb_mana_system  = 1  (мана-система включена)
--   lotb_book_switcher = 0 (переключатель книг выключен)
-- =========================================================
local FORCED_CVARS = {
    ["lotb_mana_system"]  = "1",
    ["lotb_book_switcher"] = "0",
}

local function ApplyOnServer()
    for name, val in pairs(FORCED_CVARS) do
        if ConVarExists and ConVarExists(name) then
            RunConsoleCommand(name, val)
        end
    end
end

-- Клиенту отправляем ту же команду, чтобы у него ConVar был в том же состоянии
local function ApplyOnClient(ply)
    if not IsValid(ply) then return end
    for name, val in pairs(FORCED_CVARS) do
        ply:SendLua(string.format("if ConVarExists and ConVarExists(%q) then RunConsoleCommand(%q, %q) end",
            name, name, val
        ))
    end
end

-- =========================================================
-- ПРИМЕНЕНИЕ
-- =========================================================
hook.Add("InitPostEntity", "BookDota_LotbCompat_Init", function()
    ApplyOnServer()
end)

hook.Add("PlayerInitialSpawn", "BookDota_LotbCompat_PlayerInit", function(ply)
    timer.Simple(1, function()
        if IsValid(ply) then ApplyOnClient(ply) end
    end)
end)

hook.Add("PlayerSpawn", "BookDota_LotbCompat_PlayerSpawn", function(ply)
    timer.Simple(0.5, function()
        if IsValid(ply) then ApplyOnClient(ply) end
    end)
end)

-- Периодическая проверка на сервере — вдруг админ вручную переключил
timer.Create("BookDota_LotbCompat_Enforce", 10, 0, function()
    ApplyOnServer()
end)

-- =========================================================
-- Если админ вручную поменяет ConVar — вернуть обратно
-- =========================================================
hook.Add("OnConVarChanged", "BookDota_LotbCompat_Guard", function(name, old, new)
    local forced = FORCED_CVARS[name]
    if not forced then return end
    if tostring(new) == forced then return end

    timer.Simple(0, function()
        RunConsoleCommand(name, forced)
    end)
end)