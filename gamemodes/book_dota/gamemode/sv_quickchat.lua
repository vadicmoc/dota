BOOK_DOTA = BOOK_DOTA or {}

util.AddNetworkString("BookDota_QuickChat")
util.AddNetworkString("BookDota_QuickChat_Message")

net.Receive("BookDota_QuickChat", function(_, ply)
    if not IsValid(ply) then return end
    if not ply:Alive() then return end

    local text = net.ReadString()
    local r = net.ReadUInt(8)
    local g = net.ReadUInt(8)
    local b = net.ReadUInt(8)

    -- Защита от спама (кулдаун 2 сек)
    ply._nextQuickChat = ply._nextQuickChat or 0
    if CurTime() < ply._nextQuickChat then return end
    ply._nextQuickChat = CurTime() + 2.0

    local team = ply:Team()
    
    -- Определяем цвет префикса команды
    local teamR = (team == 2) and 200 or 60
    local teamG = (team == 2) and 40 or 200
    local teamB = (team == 2) and 40 or 80

    -- Функция для отправки пакета конкретному игроку
    local function SendMessage(target)
        net.Start("BookDota_QuickChat_Message")
            net.WriteString(ply:Nick())
            net.WriteUInt(team, 8)
            net.WriteUInt(teamR, 8)
            net.WriteUInt(teamG, 8)
            net.WriteUInt(teamB, 8)
            net.WriteString(text)
            net.WriteUInt(r, 8)
            net.WriteUInt(g, 8)
            net.WriteUInt(b, 8)
        net.Send(target)
        
        target:EmitSound("dota/ui_ping.ogg", 50, 130)
    end

    -- Если это "GG WP" — шлём всем
    if text == "GG WP" then
        for _, p in ipairs(player.GetAll()) do
            if IsValid(p) then
                SendMessage(p)
            end
        end
    else
        -- Любое другое сообщение — только союзникам
        for _, p in ipairs(player.GetAll()) do
            if IsValid(p) and p:Team() == team then
                SendMessage(p)
            end
        end
    end
end)