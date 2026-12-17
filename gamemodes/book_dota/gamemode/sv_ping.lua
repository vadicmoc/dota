BOOK_DOTA = BOOK_DOTA or {}

util.AddNetworkString("BookDota_Ping")

local PING_COOLDOWN = 3

-- [steamid] = CurTime последнего пинга
local pingCooldowns = {}

local function GetData(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return nil end
    return BOOK_DOTA.State.players[ply:SteamID64()]
end

net.Receive("BookDota_Ping", function(_, ply)
    if not IsValid(ply) then return end

    local data = GetData(ply)
    if not data or not data.team or not data.role then return end

    -- Только в фазе подготовки или боя
    local phase = BOOK_DOTA.State.phase
    if phase ~= "battle" and phase ~= "prep" then return end

    -- Не даём пинать мёртвым (по желанию можно убрать)
    if not ply:Alive() then return end

    -- Кулдаун
    local sid = ply:SteamID64()
    local now = CurTime()
    if now - (pingCooldowns[sid] or 0) < PING_COOLDOWN then return end
    pingCooldowns[sid] = now

    -- Читаем позицию (клиент уже сделал рейкаст)
    local pos = net.ReadVector()
    if not isvector(pos) then return end

    -- Защита от спама на другой конец карты
    if ply:GetPos():DistToSqr(pos) > 30000 * 30000 then return end

    -- Рассылаем только союзникам
    for _, p in ipairs(player.GetAll()) do
        if not IsValid(p) then continue end
        local pd = GetData(p)
        if pd and pd.team == data.team then
            net.Start("BookDota_Ping")
                net.WriteVector(pos)
                net.WriteString(sid)
                net.WriteString(ply:Nick())
            net.Send(p)
			if p ~= ply then
            p:EmitSound("dota/ui_ping.ogg", 75, 100) -- <-- НОВОЕ
        end
        end
    end
end)

hook.Add("PlayerDisconnected", "BookDota_PingCleanup", function(ply)
    if not IsValid(ply) then return end
    pingCooldowns[ply:SteamID64()] = nil
end)