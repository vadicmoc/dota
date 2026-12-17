BOOK_DOTA = BOOK_DOTA or {}
BOOK_DOTA.GAME_MODE = 1

net.Receive("BookDota_GameMode_Sync", function()
    BOOK_DOTA.GAME_MODE = net.ReadUInt(8)
end)

-- Перехват камеры для 3-го лица
hook.Add("CalcView", "BookDota_ThirdPerson", function(ply, pos, angles, fov)
    if BOOK_DOTA.GAME_MODE ~= 2 then return end
    if ply:GetNWBool("InLobby", false) then return end

    local view = {}
    view.origin = pos - (angles:Forward() * 120) + (angles:Up() * 10)
    view.angles = angles
    view.fov = fov

    -- Проверка, чтобы камера не залезла в стену
    local tr = util.TraceLine({
        start  = pos,
        endpos = view.origin,
        filter = ply,
        mask   = MASK_SOLID
    })

    if tr.Hit then
        view.origin = tr.HitPos + tr.HitNormal * 10
    end

    return view
end)

-- Принудительная отрисовка тела игрока
hook.Add("ShouldDrawLocalPlayer", "BookDota_ThirdPerson_Body", function(ply)
    if BOOK_DOTA.GAME_MODE == 2 then
        return true
    end
end)

-- Скрытие рук (ViewModel), чтобы они не висели в воздухе
hook.Add("PreDrawViewModel", "BookDota_ThirdPerson_NoArms", function(vm, ply, weapon)
    if BOOK_DOTA.GAME_MODE == 2 then
        return true -- Блокирует отрисовку
    end
end)