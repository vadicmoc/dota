BOOK_DOTA = BOOK_DOTA or {}
if not CLIENT then return end

-- Клиентская «тень» серверного состояния — нужна для HUD
BOOK_DOTA.DayNight = BOOK_DOTA.DayNight or {}

net.Receive("BookDota_DayNightSync", function()
    local reloadLM = net.ReadBool()
    if reloadLM then
        render.RedownloadAllLightmaps()
        return
    end

    local t = net.ReadFloat()

    local dn = BOOK_DOTA.DayNight
    dn.m_Time         = t
    dn.m_IsBattle     = (BOOK_DOTA.State and BOOK_DOTA.State.phase == "battle")
    -- Время старта баттла и blend клиент не знает — синхронизируем отдельно
end)

-- Сервер шлёт время; но чтобы HUD показывал корректный отсчёт,
-- нужно ещё передать BattleStartedAt и BlendStartTime.
-- Делаем это дополнительным пакетом.
net.Receive("BookDota_DayNightCycle", function()
    local dn = BOOK_DOTA.DayNight
    dn.m_BattleStartedAt = net.ReadFloat()
    dn.m_BlendStartTime  = net.ReadFloat()
    dn.m_BlendFromTime   = net.ReadFloat()
    dn.m_TargetTime      = net.ReadFloat()
end)

hook.Add("InitPostEntity", "BookDota_DayNightInit", function()
    render.RedownloadAllLightmaps()
end)