BOOK_DOTA = BOOK_DOTA or {}

-- =========================================================
-- ШРИФТЫ
-- =========================================================
surface.CreateFont("BookDota_Target_Name", {
    font = "Roboto", size = 18, weight = 800, antialias = true
})
surface.CreateFont("BookDota_Target_HP", {
    font = "Roboto", size = 14, weight = 700, antialias = true
})
surface.CreateFont("BookDota_DamageNum", {
    font = "Roboto", size = 38, weight = 900, antialias = true
})
surface.CreateFont("BookDota_DamageNumBig", {
    font = "Roboto", size = 56, weight = 900, antialias = true
})
surface.CreateFont("BookDota_HealNum", {
    font = "Roboto", size = 32, weight = 900, antialias = true
})
surface.CreateFont("BookDota_HealNumBig", {
    font = "Roboto", size = 46, weight = 900, antialias = true
})
surface.CreateFont("BookDota_DamageTag", {
    font = "Roboto", size = 15, weight = 900, antialias = true
})
surface.CreateFont("BookDota_DamageTagBig", {
    font = "Roboto", size = 20, weight = 900, antialias = true
})

-- =========================================================
-- ЦВЕТА
-- =========================================================
local COL_BG        = Color(10, 6, 18, 220)
local COL_BORDER    = Color(110, 70, 140)
local COL_HP_BG     = Color(35, 35, 35, 220)
local COL_TEXT      = Color(255, 255, 255, 240)
local COL_TEXT_DIM  = Color(180, 180, 180, 220)

local COL_ALLY      = Color(60, 200, 80)
local COL_ENEMY     = Color(200, 40, 40)
local COL_NEUTRAL   = Color(200, 200, 200)

-- =========================================================
-- ХЕЛПЕРЫ ДЛЯ ЦЕЛИ
-- =========================================================
local GoldFloaters = {}
local GoldIconMat  = nil
local GoldIconTried = false
local function GetGoldIcon()
    if GoldIconTried then return GoldIconMat end
    GoldIconTried = true
    if not file.Exists("materials/dota/gold.png", "GAME") then
        GoldIconMat = false
        return false
    end
    local mat = Material("dota/gold.png", "noclamp smooth mips")
    if not mat or mat:IsError() then
        GoldIconMat = false
        return false
    end
    GoldIconMat = mat
    return mat
end

local function GetTargetName(ent)
    if not IsValid(ent) then return "Unknown" end
    if ent:IsPlayer() then return ent:Nick() end
    if ent.PrintName and ent.PrintName ~= "" then return ent.PrintName end

    if ent.CreepClass and BOOK_DOTA.CREEPS and BOOK_DOTA.CREEPS[ent.CreepClass] then
        return BOOK_DOTA.CREEPS[ent.CreepClass].name or ent.CreepClass
    end

    return ent:GetClass()
end

local function GetTargetHP(ent)
    if not IsValid(ent) or not ent.Health then return 0, 0 end

    local hp = ent:Health() or 0
    if hp < 0 then hp = 0 end

    -- =========================================================
    -- Крипы: maxHP считаем через общий геттер (сервер + клиент).
    -- =========================================================
    -- =========================================================
    -- Крипы: читаем HP и MaxHP из NWInt (сервер шлёт их
    -- через SetNWInt, они гарантированно доходят до клиента).
    -- Если NWInt ещё не пришли — fallback на ent:Health() и
    -- BOOK_DOTA.GetCreepMaxHP.
    -- =========================================================
    if ent.CreepClass then
        local nwHP    = ent:GetNWInt("BookDota_HP", 0)
        local nwMaxHP = ent:GetNWInt("BookDota_MaxHP", 0)

        if nwHP > 0 and nwMaxHP > 0 then
            if nwHP > nwMaxHP then nwHP = nwMaxHP end
            return nwHP, nwMaxHP
        end

        -- Fallback (сервер ещё не успел прислать NWInt)
        if BOOK_DOTA.GetCreepMaxHP then
            local maxHp = BOOK_DOTA.GetCreepMaxHP(ent.CreepClass)
            if maxHp > 0 then
                if hp <= 0 or hp > maxHp then hp = maxHp end
                return hp, maxHp
            end
        end
    end

    -- Не-крипы: стандартные пути
    local maxHp = nil
    if ent.MaxHealth and ent.MaxHealth > 0 then maxHp = ent.MaxHealth end
    if not maxHp and ent.GetMaxHealth then
        local m = ent.GetMaxHealth(ent)
        if m and m > 0 then maxHp = m end
    end
    if not maxHp or maxHp <= 0 then maxHp = math.max(hp, 1) end
    if hp > maxHp then maxHp = hp end
    return hp, maxHp
end


local function GetTargetColor(ent, lp)
    if not IsValid(ent) or not IsValid(lp) then return COL_NEUTRAL end

    local myTeam = lp:Team()
    if myTeam ~= 2 and myTeam ~= 3 then return COL_NEUTRAL end

    if ent:IsPlayer() then
        if ent:Team() == myTeam then return COL_ALLY end
        if ent:Team() == 2 or ent:Team() == 3 then return COL_ENEMY end
    end

    if ent.TeamIdAssign then
        if ent.TeamIdAssign == myTeam then return COL_ALLY end
        if ent.TeamIdAssign == 2 or ent.TeamIdAssign == 3 then return COL_ENEMY end
    end

    if ent.GetTeamId then
        local t = ent:GetTeamId()
        if t == myTeam then return COL_ALLY end
        if t == 2 or t == 3 then return COL_ENEMY end
    end

    return COL_NEUTRAL
end

-- =========================================================
-- СИСТЕМА ВСПЛЫВАЮЩИХ ЦИФР
-- (должны быть ОБЪЯВЛЕНЫ ДО net.Receive, иначе внутри
--  обработчиков они будут nil из-за области видимости local)
-- =========================================================
local FloatingTexts     = {}
local TargetHealthCache = {}
local PendingTags       = {}

local MAX_FLOATERS = 10

local function AddFloater(ent, amount, ftype, isReceived)
    if amount <= 0 then return end
    if not IsValid(ent) then return end

    -- Ограничение: не более MAX_FLOATERS одновременно
    if #FloatingTexts >= MAX_FLOATERS then
        table.remove(FloatingTexts, 1)
    end

    local pos = ent:WorldSpaceCenter()
    pos = pos + Vector(math.Rand(-15, 15), math.Rand(-15, 15), math.Rand(20, 40))

    local isBig  = (amount >= 50) or (ftype == "lethal")
    local isHeal = (ftype == "heal")

    table.insert(FloatingTexts, {
        pos        = pos,
        amount     = amount,
        life       = CurTime() + 1.2,
        startTime  = CurTime(),
        isBig      = isBig,
        isLethal   = (ftype == "lethal"),
        isHeal     = isHeal,
        isReceived = isReceived,
        xOffset    = math.Rand(-20, 20),
        yOffset    = math.Rand(-10, 10),
        entIndex   = ent:EntIndex(),
        tag        = nil,
    })
end

-- =========================================================
-- УРОН, ПРИШЕДШИЙ ОТ СЕРВЕРА
-- Сервер шлёт финальный урон (после всех модификаторов) и флаг
-- "был ли это удар по LocalPlayer". Мы создаём флоатер сразу,
-- не полагаясь на HP-дифф (который для крипов/построек на клиенте
-- отстаёт из-за репликации).
-- =========================================================
net.Receive("BookDota_DamageHit", function()
    local target   = net.ReadEntity()
    local attacker = net.ReadEntity()
    local amount   = net.ReadUInt(16)
    local isRecv   = net.ReadBool()

    if not IsValid(target) then return end
    if amount <= 0 then return end

    local lp = LocalPlayer()
    if not IsValid(lp) then return end

    -- Нас интересуют только удары, где одна из сторон — LocalPlayer.
    local isLocalAttacker = IsValid(attacker) and attacker == lp
    local isLocalTarget   = (target == lp)

    if not isLocalAttacker and not isLocalTarget then return end

    -- Тег (CRIT!/PIERCE!/...) приходит ОТДЕЛЬНЫМ пакетом.
    -- Пробуем подхватить его из PendingTags.
    local tag = nil
    local entIdx = target:EntIndex()
    local tagData = PendingTags[entIdx]
    if tagData and CurTime() < tagData.expireAt then
        tag = tagData.tag
        PendingTags[entIdx] = nil
    end

    -- Признак "летально": цель — игрок, который уже мёртв/умирает.
    -- (Если HP уже 0 или ниже — показываем крупнее.)
    local lethal = target:IsPlayer() and (target:Health() <= 0)

    AddFloater(
        target,
        amount,
        lethal and "lethal" or "damage",
        isLocalTarget and isRecv or isLocalTarget
    )

    if tag then
        local last = FloatingTexts[#FloatingTexts]
        if last then
            last.tag = tag
            if tag == "CRIT!" then last.isCrit = true end
        end
    end
end)

-- =========================================================
-- ТЕГИ (CRIT!/PIERCE!/SOULBURN!/BASH!)
-- =========================================================
net.Receive("BookDota_DamageFloater", function()
    local ent = net.ReadEntity()
    local tag = net.ReadString()
    if not IsValid(ent) or not tag or tag == "" then return end

    local entIdx = ent:EntIndex()
    local now = CurTime()

    -- Пробуем прицепить к свежему флоутеру этой же цели
    for i = #FloatingTexts, 1, -1 do
        local f = FloatingTexts[i]
        if f.entIndex == entIdx and not f.tag and (now - f.startTime) < 0.6 then
            f.tag = tag
            if tag == "CRIT!" then
                f.isCrit = true
            end
            return
        end
    end

    -- Не успели — запомним, вдруг следующий DamageHit по этой же цели
    -- придёт в течение 0.5 сек.
    PendingTags[entIdx] = { tag = tag, expireAt = now + 0.5 }
end)

-- =========================================================
-- ЗОЛОТО
-- =========================================================
net.Receive("BookDota_GoldGain", function()
    local amount = net.ReadUInt(16)
    if amount <= 0 then return end

    local lp = LocalPlayer()
    if not IsValid(lp) then return end

    local pos = lp:WorldSpaceCenter()
    pos = pos + Vector(math.Rand(-20, 20), math.Rand(-20, 20), math.Rand(40, 60))

    table.insert(GoldFloaters, {
        pos        = pos,
        amount     = amount,
        startTime  = CurTime(),
        life       = CurTime() + 1.4,
        xOffset    = math.Rand(-20, 20),
        yOffset    = math.Rand(-10, 10),
    })

    if amount >= 50 and lp.EmitSound then
        lp:EmitSound("dota/ui_coins.ogg", 75, 100)
    end
end)

-- =========================================================
-- THINK: чистка и лечение
-- Урон больше НЕ обрабатываем по HP-диффу — только серверный
-- пакет BookDota_DamageHit. Здесь оставляем только:
--   * лечение LocalPlayer (diff > 0),
--   * очистку истёкших флоатеров,
--   * очистку устаревших PendingTags.
-- =========================================================
hook.Add("Think", "BookDota_TrackHealthChanges", function()
    local now = CurTime()
    local lp = LocalPlayer()

    for _, ent in ipairs(ents.GetAll()) do
        if not IsValid(ent) then
            TargetHealthCache[ent] = nil
            continue
        end

        if not ent.Health or not ent:Health() then continue end
        if not (ent:IsPlayer() or ent:IsNPC() or ent:IsNextBot() or ent.GetTeamId or ent.CreepClass) then continue end
        if ent:IsWorld() then continue end

        local hp     = ent:Health()
        local lastHp = TargetHealthCache[ent]

        if lastHp then
            local diff = hp - lastHp

            if diff > 0 then
                -- Лечение показываем только для LocalPlayer
                if diff < 500 and ent == lp then
                    AddFloater(ent, diff, "heal", true)
                end
            end
            -- Урон (diff < 0) НЕ обрабатываем: он приходит через net
        end

        TargetHealthCache[ent] = hp
    end

    -- Чистим старые флоатеры
    for i = #FloatingTexts, 1, -1 do
        if now > FloatingTexts[i].life then
            table.remove(FloatingTexts, i)
        end
    end

    -- Чистим золотые флоатеры
    for i = #GoldFloaters, 1, -1 do
        if now > GoldFloaters[i].life then
            table.remove(GoldFloaters, i)
        end
    end

    -- Чистим просроченные теги
    for idx, tagData in pairs(PendingTags) do
        if now > tagData.expireAt then
            PendingTags[idx] = nil
        end
    end
end)

-- =========================================================
-- Отрисовка цифр
-- =========================================================
hook.Add("HUDPaint", "BookDota_DrawFloaters", function()
    local lp = LocalPlayer()
    if not IsValid(lp) then return end

    local now = CurTime()

    for _, f in ipairs(FloatingTexts) do
        local timePassed = now - f.startTime
        local frac = timePassed / 1.2

        local zMove = 50
        if f.isLethal then zMove = 80 end
        if f.isHeal   then zMove = 60 end

        local curPos = f.pos + Vector(f.xOffset * frac, f.yOffset * frac, zMove * frac)
        local scr = curPos:ToScreen()

        if scr.visible then
            local alpha = 255
            if frac > 0.5 then
                alpha = math.floor(255 * (1 - (frac - 0.5) / 0.5))
            end
            alpha = math.Clamp(alpha, 0, 255)

            local col, shadowCol, outlineSize, font
            local text = tostring(f.amount)

            if f.isHeal then
                col = Color(100, 255, 100, alpha)
                shadowCol = Color(0, 50, 0, alpha)
                outlineSize = 2
                font = f.isBig and "BookDota_HealNumBig" or "BookDota_HealNum"
                text = "+" .. text
            elseif f.tag == "CRIT!" then
                col = Color(255, 40, 40, alpha)
                shadowCol = Color(40, 0, 0, alpha)
                outlineSize = 3
                font = "BookDota_DamageNumBig"
            elseif f.tag == "PIERCE!" then
                col = Color(255, 190, 70, alpha)
                shadowCol = Color(50, 25, 0, alpha)
                outlineSize = 2
                font = f.isBig and "BookDota_DamageNumBig" or "BookDota_DamageNum"
            elseif f.tag == "SOULBURN!" then
                col = Color(210, 110, 255, alpha)
                shadowCol = Color(40, 0, 60, alpha)
                outlineSize = 2
                font = f.isBig and "BookDota_DamageNumBig" or "BookDota_DamageNum"
            elseif f.tag == "BASH!" then
                col = Color(255, 150, 30, alpha)
                shadowCol = Color(50, 20, 0, alpha)
                outlineSize = 2
                font = f.isBig and "BookDota_DamageNumBig" or "BookDota_DamageNum"
				            elseif f.tag == "MISS!" then
                col = Color(180, 180, 200, alpha)
                shadowCol = Color(30, 30, 40, alpha)
                outlineSize = 2
                font = f.isBig and "BookDota_DamageNumBig" or "BookDota_DamageNum"
            elseif f.isLethal then
                col = Color(255, 20, 20, alpha)
                shadowCol = Color(40, 0, 0, alpha)
                outlineSize = 3
                font = "BookDota_DamageNumBig"
            elseif f.isBig then
                if f.isReceived then
                    col = Color(255, 50, 50, alpha)
                else
                    col = Color(255, 80, 40, alpha)
                end
                shadowCol = Color(0, 0, 0, alpha)
                outlineSize = 2
                font = "BookDota_DamageNumBig"
            else
                if f.isReceived then
                    col = Color(255, 100, 100, alpha)
                else
                    col = Color(255, 230, 180, alpha)
                end
                shadowCol = Color(0, 0, 0, alpha)
                outlineSize = 2
                font = "BookDota_DamageNum"
            end

            draw.SimpleTextOutlined(
                text,
                font,
                scr.x, scr.y,
                col,
                TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
                outlineSize, shadowCol
            )

            if f.tag then
                local tagFont = f.isCrit and "BookDota_DamageTagBig" or "BookDota_DamageTag"
                draw.SimpleTextOutlined(
                    f.tag,
                    tagFont,
                    scr.x, scr.y - (f.isCrit and 32 or 26),
                    col,
                    TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
                    2, shadowCol
                )
            end
        end
    end

    -- =========================================================
    -- ЗОЛОТЫЕ ФЛОУТЕРЫ
    -- =========================================================
    local goldMat = GetGoldIcon()

    for _, g in ipairs(GoldFloaters) do
        local timePassed = CurTime() - g.startTime
        local frac = timePassed / 1.4
        if frac > 1 then continue end

        local curPos = g.pos + Vector(g.xOffset * frac, g.yOffset * frac, 60 * frac)
        local scr = curPos:ToScreen()
        if not scr.visible then continue end

        local alpha = 255
        if frac > 0.6 then
            alpha = math.floor(255 * (1 - (frac - 0.6) / 0.4))
        end
        alpha = math.Clamp(alpha, 0, 255)

        local text = "+" .. g.amount .. "g"
        local col      = Color(255, 220, 120, alpha)
        local shadowCol = Color(40, 25, 0, alpha)

        local textW = 0
        surface.SetFont("BookDota_DamageTagBig")
        textW = surface.GetTextSize(text)

        local iconSize = 18
        local gap = 4
        local totalW = textW + gap + iconSize
        local startX = scr.x - totalW / 2

        draw.SimpleTextOutlined(
            text,
            "BookDota_DamageTagBig",
            startX, scr.y,
            col,
            TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER,
            2, shadowCol
        )

        if goldMat then
            surface.SetMaterial(goldMat)
            surface.SetDrawColor(255, 255, 255, alpha)
            surface.DrawTexturedRect(startX + textW + gap, scr.y - iconSize / 2, iconSize, iconSize)
        end
    end
end)

-- =========================================================
-- HUD: Отрисовка информации о цели
-- =========================================================
hook.Add("HUDPaint", "BookDota_TargetInfoHUD", function()
    local lp = LocalPlayer()
    if not IsValid(lp) then return end

    -- Сбрасываем флаг: если ниже выйдем раньше — панель не рисуется,
    -- и phasehud не будет сдвигаться.
    BOOK_DOTA._TargetInfoDrawnAt = nil

    if lp:GetNWBool("InLobby", false) then return end

    local t = lp:Team()
    if t ~= 2 and t ~= 3 then return end

    if vgui.CursorVisible() and IsValid(vgui.GetKeyboardFocus()) then return end

    local tr = lp:GetEyeTrace()
    local target = tr.Entity
    if not IsValid(target) then return end
    if target == lp then return end
    if target:IsWorld() then return end

    local isValidTarget = target:IsPlayer()
                        or target:IsNextBot()
                        or target:IsNPC()
                        or target.GetTeamId
                        or target.CreepClass

    if not isValidTarget then return end

    if lp:GetPos():DistToSqr(target:GetPos()) > 2000 * 2000 then return end

    -- =========================================================
    -- NEW: панель реально будет нарисована — запоминаем её низ,
    -- чтобы cl_phasehud.lua сдвинул day/night-индикатор ниже.
    -- panelY = 80, panelH = 48  →  низ = 128
    -- =========================================================
    BOOK_DOTA._TargetInfoDrawnAt  = CurTime()
    BOOK_DOTA._TargetInfoBottomY  = 80 + 48
    -- =========================================================

    local name = GetTargetName(target)
    local hp, maxHp = GetTargetHP(target)

    local t = lp:Team()
    if t ~= 2 and t ~= 3 then return end

    if vgui.CursorVisible() and IsValid(vgui.GetKeyboardFocus()) then return end

    local tr = lp:GetEyeTrace()
    local target = tr.Entity
    if not IsValid(target) then return end
    if target == lp then return end
    if target:IsWorld() then return end

    local isValidTarget = target:IsPlayer()
                        or target:IsNextBot()
                        or target:IsNPC()
                        or target.GetTeamId
                        or target.CreepClass

    if not isValidTarget then return end

    if lp:GetPos():DistToSqr(target:GetPos()) > 2000 * 2000 then return end

    local name = GetTargetName(target)
    local hp, maxHp = GetTargetHP(target)
    local col = GetTargetColor(target, lp)
    local hpFrac = math.Clamp(hp / maxHp, 0, 1)

    local cx = ScrW() / 2
    local panelW = 220
    local panelH = 48
    local panelX = cx - panelW / 2
    local panelY = 80

    draw.RoundedBox(6, panelX, panelY, panelW, panelH, COL_BG)
    surface.SetDrawColor(COL_BORDER)
    surface.DrawOutlinedRect(panelX, panelY, panelW, panelH, 1)

    draw.SimpleTextOutlined(
        name,
        "BookDota_Target_Name",
        cx, panelY + 8,
        col,
        TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP,
        1, Color(0, 0, 0, 255)
    )

    local barW = panelW - 20
    local barH = 10
    local barX = panelX + 10
    local barY = panelY + 30

    draw.RoundedBox(2, barX, barY, barW, barH, COL_HP_BG)

    if hpFrac > 0 then
        local r = math.floor(255 * (1 - hpFrac))
        local g = math.floor(220 * hpFrac) + 20
        draw.RoundedBox(2, barX, barY, barW * hpFrac, barH, Color(r, g, 60))
    end

    surface.SetDrawColor(80, 80, 80, 200)
    surface.DrawOutlinedRect(barX, barY, barW, barH, 1)

    draw.SimpleTextOutlined(
        math.ceil(hp) .. " / " .. math.ceil(maxHp),
        "BookDota_Target_HP",
        cx, barY + barH / 2,
        COL_TEXT,
        TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
        1, Color(0, 0, 0, 200)
    )
end)