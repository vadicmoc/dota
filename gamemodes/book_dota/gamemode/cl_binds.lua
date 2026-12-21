BOOK_DOTA = BOOK_DOTA or {}

-- =========================================================
-- НАСТРОЙКИ БИНДОВ (ConVar)
-- По умолчанию: TP = T, Shop = B, Ping = F
-- =========================================================
local defaultTP      = KEY_T
local defaultShop    = KEY_B
local defaultPing    = KEY_F
local defaultMapOverview = KEY_C
local lastActiveUseTime     = 0
local lastActiveCycleTime   = 0
local lastTeleportKeyTime  = 0
local TELEPORT_DOUBLE_TAP_WINDOW = 0.38
local cvTP     = CreateClientConVar("bookdota_bind_tp",   tostring(defaultTP), true, false, "TP")
local cvShop   = CreateClientConVar("bookdota_bind_shop", tostring(defaultShop), true, false, "Shop")
local cvPing   = CreateClientConVar("bookdota_bind_ping", tostring(defaultPing), true, false, "Ping")
local cvMapOverview = CreateClientConVar("bookdota_bind_map_overview", tostring(defaultMapOverview), true, false, "Map Overview")
local cvActive = CreateClientConVar("bookdota_bind_active", tostring(KEY_R), true, false, "Active Item")
local cvActivePrev = CreateClientConVar("bookdota_bind_active_prev", tostring(KEY_Z), true, false, "Previous Active Item")
local cvActiveNext = CreateClientConVar("bookdota_bind_active_next", tostring(KEY_X), true, false, "Next Active Item")

BOOK_DOTA.BindActive     = cvActive
BOOK_DOTA.BindActivePrev = cvActivePrev
BOOK_DOTA.BindActiveNext = cvActiveNext

BOOK_DOTA.BindTP   = cvTP
BOOK_DOTA.BindShop = cvShop
BOOK_DOTA.BindPing = cvPing
BOOK_DOTA.BindMapOverview = cvMapOverview
BOOK_DOTA.BindActive = cvActive

-- =========================================================
-- ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ
-- =========================================================
local function IsChatOpen()
    local focus = vgui.GetKeyboardFocus()
    if not IsValid(focus) then return vgui.CursorVisible() and false or false end
    -- Игнорируем наш shop-фрейм — B должен работать
    if IsValid(_G.BookDotaShopFrame) then
        if focus == _G.BookDotaShopFrame or focus:HasParent(_G.BookDotaShopFrame) then
            return false
        end
    end
    return vgui.CursorVisible() and IsValid(focus)
end

local function IsPlayerInMatch(ply)
    if not IsValid(ply) then return false end
    local t = ply:Team()
    return (t == 2 or t == 3) and not ply:GetNWBool("InLobby", false) and ply:Alive()
end

-- =========================================================
-- ПЕРЕХВАТ КЛАВИШ
-- =========================================================
hook.Add("PlayerButtonDown", "BookDota_CustomBinds", function(ply, button)
    if ply ~= LocalPlayer() then return end
    if IsChatOpen() then return end
    if not IsPlayerInMatch(ply) then return end

    local tpKey   = tonumber(cvTP:GetString())   or defaultTP
    local shopKey = tonumber(cvShop:GetString()) or defaultShop
    local pingKey = tonumber(cvPing:GetString()) or defaultPing
	local activeKey = tonumber(cvActive:GetString()) or KEY_R
    local activePrevKey = tonumber(cvActivePrev:GetString()) or KEY_Z
    local activeNextKey = tonumber(cvActiveNext:GetString()) or KEY_X

    -- =========================================================
    -- ПЕРЕКЛЮЧЕНИЕ АКТИВНОГО ПРЕДМЕТА (prev / next)
    -- =========================================================
    if button == activePrevKey or button == activeNextKey then
        local now = CurTime()
        -- Общий дебаунс на оба направления: не даём «проматывать» быстрее, чем
        -- сервер успевает подтвердить (защита от двойного PlayerButtonDown + RTT).
        if now - lastActiveCycleTime < 0.15 then return end
        lastActiveCycleTime = now

        surface.PlaySound("dota/Ui_buttonrollover.ogg")

        net.Start("Equip_CycleActive")
            net.WriteInt(button == activeNextKey and 1 or -1, 8)
        net.SendToServer()
        return
    end
    if button == activeKey then
        -- ДЕБАУНС: PlayerButtonDown на сетевых клиентах может приходить дважды,
        -- из-за чего сервер получает два запроса и печатает сообщение о КД
        -- дважды (или применяет способность + один раз ругается на КД).
        local now = CurTime()
        if now - lastActiveUseTime < 0.15 then
            return
        end
        lastActiveUseTime = now

        local equipData = BOOK_DOTA.EquipData
        local activeClass = equipData and equipData.equipped
            and equipData.activeSlot and equipData.equipped[equipData.activeSlot]
        if activeClass == "blink_dagger" or activeClass == "euls_scepter_of_divinity" then
            net.Start("BookDota_ActivateSpecialEquipment")
        else
            net.Start("Equip_ActivateActive")
        end
            net.WriteVector(ply:GetAimVector())
        net.SendToServer()
        return
    end
    -- Телепорт: одиночное нажатие открывает выбор на мини-карте,
    -- двойное нажатие отправляет игрока на свой фонтан.
    if button == tpKey then
        local now = CurTime()
        if now - lastTeleportKeyTime < 0.12 then return end

        local isDoubleTap = lastTeleportKeyTime > 0
            and now - lastTeleportKeyTime <= TELEPORT_DOUBLE_TAP_WINDOW
        lastTeleportKeyTime = isDoubleTap and 0 or now

        if isDoubleTap then
            if BOOK_DOTA.CancelTeleportSelection then
                BOOK_DOTA.CancelTeleportSelection()
            end
            net.Start("BookDota_Teleport_Fountain")
            net.SendToServer()
        else
            if BOOK_DOTA.BeginTeleportSelection then
                BOOK_DOTA.BeginTeleportSelection()
            end
        end
        return
    end

    -- Магазин: только ОТКРЫТИЕ.
    -- Закрытие обрабатывает OnKeyCodePressed на самом фрейме
    -- (при MakePopup клавиатура уходит в фрейм, PlayerButtonDown
    -- не вызывается для клавиш). Общий кулдаун _nextShopToggle
    -- защищает от двойного срабатывания того же клика.
    if button == shopKey then
        if CurTime() < (BOOK_DOTA._nextShopToggle or 0) then return end
        if IsValid(_G.BookDotaShopFrame) then return end

        BOOK_DOTA._nextShopToggle = CurTime() + 0.2
        net.Start("BookDota_RequestShop")
        net.SendToServer()
        return
    end
    -- Пинг
    if button == pingKey then
        -- Логика пинга (из cl_ping.lua)
        local S = BOOK_DOTA.State
        if not S or (S.phase ~= "prep" and S.phase ~= "battle") then return end
        if CurTime() - (_G.BookDotaLastPingTime or 0) < 3 then return end

        local eye = ply:EyePos()
        local dir = ply:EyeAngles():Forward()
        local tr = util.TraceLine({
            start  = eye,
            endpos = eye + dir * 20000,
            filter = ply,
            mask   = MASK_SOLID_BRUSHONLY,
        })
        local pos = tr.Hit and tr.HitPos or (eye + dir * 2000)

        _G.BookDotaLastPingTime = CurTime()
        net.Start("BookDota_Ping")
            net.WriteVector(pos)
        net.SendToServer()
        surface.PlaySound("dota/ui_ping.ogg")
        return
    end
end)