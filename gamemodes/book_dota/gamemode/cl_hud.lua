BOOK_DOTA = BOOK_DOTA or {}

-- =========================================================
-- ШРИФТЫ
-- =========================================================
surface.CreateFont("BookDota_HUD_Value", {
    font = "Segoe UI", size = 20, weight = 900, antialias = true
})
surface.CreateFont("BookDota_HUD_Label", {
    font = "Segoe UI", size = 13, weight = 800, antialias = true
})
surface.CreateFont("BookDota_HUD_Small", {
    font = "Segoe UI", size = 12, weight = 700, antialias = true
})

-- =========================================================
-- ОБЩИЕ ПАРАМЕТРЫ
-- =========================================================
local BAR_W       = 270
local BAR_H       = 20
local BAR_GAP     = 32
local X           = 20
local BOTTOM_PAD  = 20

local function GetHUDPosition(id, defaultX, defaultY)
    if BOOK_DOTA.HUDLayout and BOOK_DOTA.HUDLayout.GetPosition then
        return BOOK_DOTA.HUDLayout.GetPosition(id, defaultX, defaultY)
    end
    return defaultX, defaultY
end

-- Рост заполнения полос показываем плавно, потерю значения — мгновенно.
local animatedBarFractions = {}
local BAR_GAIN_ANIMATION_SPEED = 8

local function GetGainAnimatedFraction(id, target)
    target = math.Clamp(target or 0, 0, 1)

    local now = CurTime()
    local state = animatedBarFractions[id]

    if not state then
        state = { value = target, time = now }
        animatedBarFractions[id] = state
        return target
    end

    local dt = math.max(now - (state.time or now), 0)
    state.time = now

    if target <= state.value then
        state.value = target
    else
        local blend = 1 - math.exp(-BAR_GAIN_ANIMATION_SPEED * dt)
        state.value = Lerp(blend, state.value, target)
    end

    return state.value
end

-- =========================================================
-- НЕЙТРАЛЬНАЯ ТЕМА
-- =========================================================
local THEME = {
    shadow      = Color(0, 0, 0, 180),
    frameOuter  = Color(45, 50, 55, 255),
    frameInner  = Color(12, 14, 16, 245),
    cornerTop   = Color(110, 120, 130, 220),
    cornerBot   = Color(30, 35, 40, 255),
    cornerSide  = Color(70, 78, 86, 230),
    value       = Color(235, 235, 235, 255),
    deadText    = Color(255, 120, 120),
}

-- =========================================================
-- ПОРТРЕТ
-- =========================================================
local PORTRAIT_SIZE     = 96
local PORTRAIT_GAP      = 16
local PORTRAIT_Y_OFFSET = 0

local portraitPanel = nil
local portraitModel = nil

function EnsurePortrait()
    if IsValid(portraitPanel) then return end

    portraitPanel = vgui.Create("DModelPanel")
    _G.BookDotaPortraitPanel = portraitPanel
    portraitPanel:SetSize(PORTRAIT_SIZE, PORTRAIT_SIZE)
    portraitPanel:SetMouseInputEnabled(false)
    portraitPanel:SetKeyboardInputEnabled(false)
    portraitPanel:SetCursor("none")
    portraitPanel:SetVisible(false)
    portraitPanel:SetFOV(20)

    function portraitPanel:LayoutEntity(ent)
        if not IsValid(ent) then return end

        local t = CurTime()
        local yaw = math.sin(t * 0.8) * 25
        ent:SetAngles(Angle(0, yaw, 0))

        local seq = ent:LookupSequence("Idle_all_01")
        if seq < 0 then seq = ent:LookupSequence("idle_all_01") end
        if seq < 0 then seq = ent:LookupSequence("Idle") end
        if seq < 0 then seq = ent:LookupSequence("idle") end
        if seq >= 0 then ent:SetSequence(seq) end
    end

    -- =========================================================
    -- Переопределение отрисовки: ClientModel внутри DModelPanel
    -- не получает цвет/прозрачность от LocalPlayer автоматически.
    -- Прокидываем цвет и альфу через render-state.
    -- =========================================================
    function portraitPanel:DrawModel()
        if not IsValid(self.Entity) then return end

        local ply = LocalPlayer()
        if IsValid(ply) then
            local col = ply:GetColor()
            render.SetColorModulation(col.r / 255, col.g / 255, col.b / 255)

            if ply:GetRenderMode() == RENDERMODE_TRANSALPHA then
                render.SetBlend(col.a / 255)
            else
                render.SetBlend(1)
            end
        end

        self.Entity:SetIK(false)
        self.Entity:DrawModel()

        render.SetColorModulation(1, 1, 1)
        render.SetBlend(1)
    end
end
local function UpdatePortrait(ply)
    if not IsValid(ply) then return end

    -- Если открыт scoreboard — не показываем портрет
    if BOOK_DOTA.ScoreboardOpen then
        HidePortrait()
        return
    end

    -- Смерть — мгновенно скрываем портрет
    if not ply:Alive() then
        HidePortrait()
        return
    end

    EnsurePortrait()

    local model = ply:GetModel()
    if not model or model == "" then return end

    if portraitModel ~= model then
        portraitModel = model
        portraitPanel:SetModel(model)

        local ent = portraitPanel.Entity
        if IsValid(ent) then
            local mn, mx = ent:GetRenderBounds()
            local size = math.max(mn:Distance(mx), 1)
            local headZ = mx.z * 0.88

            portraitPanel:SetCamPos(Vector(size * 0.55, 0, headZ))
            portraitPanel:SetLookAt(Vector(0, 0, headZ))
        end
    end

    -- =========================================================
    -- Синхронизация материала, скина и бодигрупп с реальной моделью.
    -- Цвет/альфа — в DrawModel override.
    -- =========================================================
    local ent = portraitPanel.Entity
    if IsValid(ent) then
        -- Материал (Shadow Blade / Invis / любые аддоны, ставящие
        -- SetMaterial на игрока — например vol_light001)
        local mat = ply:GetMaterial() or ""
        if ent._lastMat ~= mat then
            ent._lastMat = mat
            ent:SetMaterial(mat)
        end

        -- Скин (некоторые роли/аддоны меняют скин модели)
        local skin = ply:GetSkin()
        if skin and skin >= 0 and ent._lastSkin ~= skin then
            ent._lastSkin = skin
            ent:SetSkin(skin)
        end

        -- Бодигруппы
        local groups = ply:GetBodyGroups()
        if groups then
            for _, g in ipairs(groups) do
                if g.id ~= nil then
                    local val = ply:GetBodygroup(g.id)
                    if val and val >= 0 then
                        local key = "_bg_" .. g.id
                        if ent[key] ~= val then
                            ent[key] = val
                            ent:SetBodygroup(g.id, val)
                        end
                    end
                end
            end
        end
    end

    -- Возвращаем модель, если она была скрыта
    if IsValid(portraitPanel.Entity) then
        portraitPanel.Entity:SetNoDraw(false)
    end

    local x, y = GetHUDPosition(
        "portrait",
        X + BAR_W + PORTRAIT_GAP,
        ScrH() - BOTTOM_PAD - PORTRAIT_SIZE + PORTRAIT_Y_OFFSET
    )

    portraitPanel:SetPos(x, y)
    portraitPanel:SetVisible(true)
end


local function HidePortrait()
    if IsValid(portraitPanel) then
        portraitPanel:SetVisible(false)
        -- Уводим за экран
        portraitPanel:SetPos(-10000, -10000)
        -- Принудительно скрываем модель внутри панели
        if IsValid(portraitPanel.Entity) then
            portraitPanel.Entity:SetNoDraw(true)
        end
    end
end

-- =========================================================
-- ПУБЛИЧНЫЙ API ДЛЯ ДРУГИХ ФАЙЛОВ (например, cl_scoreboard.lua)
--   BOOK_DOTA.SetPortraitVisible(true/false)
--   true  — показать (если игрок жив и в матче)
--   false — скрыть (например, при открытом scoreboard)
-- =========================================================
function BOOK_DOTA.SetPortraitVisible(visible)
    if not IsValid(portraitPanel) then return end

    if visible then
        -- Показываем только если игрок жив и в матче.
        -- Реальную проверку делает UpdatePortrait в HUDPaint,
        -- здесь просто разрешаем отрисовку.
        local lp = LocalPlayer()
        if IsValid(lp) and lp:Alive() then
            local t = lp:Team()
            if (t == 2 or t == 3) and not lp:GetNWBool("InLobby", false) then
                if IsValid(portraitPanel.Entity) then
                    portraitPanel.Entity:SetNoDraw(false)
                end
                portraitPanel:SetVisible(true)
            end
        end
    else
        HidePortrait()
    end
end
-- =========================================================
-- УТИЛИТЫ РИСОВАНИЯ
-- =========================================================
local function DrawBarFrame(theme, x, y, w, h, edgeColor)
    draw.RoundedBox(3, x - 3, y - 3, w + 6, h + 6, theme.shadow)
    draw.RoundedBox(2, x - 1, y - 1, w + 2, h + 2, edgeColor or theme.frameOuter)
    draw.RoundedBox(1, x + 2, y + 2, w - 4, h - 4, theme.frameInner)
end

local function DrawBarFill(x, y, w, h, frac, baseCol, topCol, bottomCol, edgeCol, patternSeed)
    if frac <= 0 then return end

    local fillW = (w - 4) * math.Clamp(frac, 0, 1)
    if fillW <= 0 then return end

    draw.RoundedBox(1, x + 2, y + 2, fillW, h - 4, baseCol)

    if fillW > 2 then
        draw.RoundedBox(1, x + 3, y + 3, math.max(fillW - 2, 0), 3, topCol)
        draw.RoundedBox(0, x + 3, y + h - 6, math.max(fillW - 2, 0), 2, bottomCol)
    end

    -- Хаотичные прожилки/пузырьковые полосы: фиксированный рисунок с лёгкой анимацией.
    local t = CurTime()
    local seed = patternSeed or 1
    for i = 1, 8 do
        local phase = seed * 9.17 + i * 13.71
        local span = math.max(fillW - 8, 1)
        local streakX = x + 5 + ((i * 31 + math.sin(t * 0.55 + phase) * 5) % span)
        local streakY = y + 4 + math.abs(math.sin(t * 0.38 + phase)) * math.max(h - 11, 1)
        local streakH = 2 + math.abs(math.cos(t * 0.7 + phase)) * 5
        surface.SetDrawColor(edgeCol or Color(0, 0, 0, 55))
        surface.DrawRect(streakX, streakY, 1 + (i % 2), streakH)
        if i % 3 == 0 then
            surface.DrawRect(streakX + 3, streakY + 2, 2, 1)
        end
    end
end

local function DrawBarCorners(theme, x, y, w, h, sideColor)
    surface.SetDrawColor(theme.cornerTop)
    surface.DrawRect(x, y, w, 1)

    surface.SetDrawColor(theme.cornerBot)
    surface.DrawRect(x, y + h - 1, w, 1)

    surface.SetDrawColor(sideColor or theme.cornerSide)
    surface.DrawRect(x - 5, y + 4, 3, h - 8)
    surface.DrawRect(x + w + 2, y + 4, 3, h - 8)
end

local function DrawBarLabel(color, text, x, y)
    draw.SimpleTextOutlined(
        text,
        "BookDota_HUD_Label",
        x + 9,
        y - 9,
        color,
        TEXT_ALIGN_LEFT,
        TEXT_ALIGN_CENTER,
        1, Color(0, 0, 0, 255)
    )
end

local function DrawBarValue(theme, x, y, w, h, text)
    draw.SimpleTextOutlined(
        text,
        "BookDota_HUD_Value",
        x + w / 2,
        y + h / 2 + 1,
        theme.value,
        TEXT_ALIGN_CENTER,
        TEXT_ALIGN_CENTER,
        1,
        Color(0, 0, 0, 255)
    )
end

-- =========================================================
-- СКРЫВАЕМ СТАНДАРТНЫЙ HUD
-- =========================================================
hook.Add("HUDShouldDraw", "BookDota_CustomHUD_Hide", function(name)
    local hide = {
        CHudHealth                = true,
        CHudBattery               = true,
        CHudAmmo                  = true,
        CHudSecondaryAmmo         = true,
        CHudWeaponSelection       = true,
        CHudDamageIndicator       = false,
        CHudZoom                  = true,
        CHudPoisonDamageIndicator = true,
        CHudSuitPower             = true,
        CHudTrain                 = true,
        CHudGeiger                = true,

        -- Скрываем дефолтный target info (ник + HP на прицеле).
        -- В аддоне уже есть свой cl_target_info.lua.
        CHudTargetID              = true,
        CHudPlayerOverheadInfo    = true,   -- алиас в некоторых версиях GMod

        -- Скрываем дефолтный killfeed — в аддоне он заменён
        -- на BookDota_KillFeed (см. cl_killfeed.lua).
        CHudDeathNotice           = true,
    }
    if hide[name] then return false end
end)

-- На всякий случай: чистим стандартную очередь killfeed
hook.Add("AddDeathNotice", "BookDota_BlockDefaultDeathNotice", function()
    return true
end)

function GM:HUDDrawTargetID()
    -- Заглушка. Ничего не рисуем.
end

-- =========================================================
-- HUD
-- =========================================================
hook.Add("HUDPaint", "BookDota_CustomHUD", function()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    -- Если scoreboard открыт — скрываем весь кастомный HUD (включая портрет)
    if BOOK_DOTA.ScoreboardOpen then
        HidePortrait()
        return
    end

    if ply:GetNWBool("InLobby", false) then
        HidePortrait()
        return
    end

    local t = ply:Team()
    if t ~= 2 and t ~= 3 then
        HidePortrait()
        return
    end

    if not ply:Alive() then
        HidePortrait()

        local deathTime = ply:GetNWFloat("BookDota_DeathTime", 0)
        if deathTime > 0 then
            local left = math.max(0, deathTime - CurTime())
            draw.SimpleTextOutlined(
                "RESPAWN IN " .. math.ceil(left) .. "s",
                "BookDota_HUD_Value",
                select(1, GetHUDPosition("health", X, ScrH() - BOTTOM_PAD - BAR_H)),
                select(2, GetHUDPosition("health", X, ScrH() - BOTTOM_PAD - BAR_H)) - 30,
                THEME.deadText,
                TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM,
                1, Color(0, 0, 0, 255)
            )
        end
        return
    end

    UpdatePortrait(ply)

    -- =========================================================
    -- ДАННЫЕ
    -- =========================================================
    local hp    = ply:Health()
    local maxHp = math.max(ply:GetMaxHealth(), 1)
    local hpFrac = math.Clamp(hp / maxHp, 0, 1)
    hpFrac = GetGainAnimatedFraction("health", hpFrac)

    local armor = ply:Armor()
    local maxArmor = ply:GetMaxArmor()
    if not maxArmor or maxArmor <= 0 then maxArmor = 100 end
    local armorFrac = math.Clamp(armor / maxArmor, 0, 1)
    armorFrac = GetGainAnimatedFraction("armor", armorFrac)

    -- =========================================================
    -- НЕЗАВИСИМЫЕ ПОЗИЦИИ ПОЛОС
    -- =========================================================
    local defaultHealthX = X
    local defaultHealthY = ScrH() - BOTTOM_PAD - BAR_H
    local healthX, healthY = GetHUDPosition("health", defaultHealthX, defaultHealthY)
    local armorX, armorY = GetHUDPosition("armor", X, defaultHealthY - BAR_H - BAR_GAP)

    -- HEALTH
    local hpEdge = Color(12, 48, 15, 255)
    DrawBarFrame(THEME, healthX, healthY, BAR_W, BAR_H, hpEdge)

    local hpBase = Color(40, 110, 40, 245)
    local hpTop  = Color(90, 200, 90, 180)
    local hpBot  = Color(15, 45, 15, 170)
    local hpLabelCol = Color(90, 200, 90, 255)

    if hpFrac < 0.3 then
        hpBase = Color(120, 20, 20, 245)
        hpTop  = Color(220, 55, 55, 180)
        hpBot  = Color(50, 0, 0, 170)
        hpLabelCol = Color(220, 55, 55, 255)
    end

    DrawBarFill(healthX, healthY, BAR_W, BAR_H, hpFrac, hpBase, hpTop, hpBot, Color(5, 35, 8, 90), 1)
    DrawBarCorners(THEME, healthX, healthY, BAR_W, BAR_H, Color(12, 48, 15, 255))
    DrawBarLabel(hpLabelCol, "HEALTH", healthX, healthY)
    DrawBarValue(THEME, healthX, healthY, BAR_W, BAR_H, math.ceil(hp) .. " / " .. maxHp)

    -- ARMOR
    if maxArmor > 0 then
        local armorEdge = Color(18, 30, 52, 255)
        DrawBarFrame(THEME, armorX, armorY, BAR_W, BAR_H, armorEdge)
        DrawBarFill(armorX, armorY, BAR_W, BAR_H, armorFrac,
            Color(50, 70, 100, 245),
            Color(110, 160, 220, 180),
            Color(20, 30, 50, 170),
            Color(8, 18, 38, 100),
            2
        )
        DrawBarCorners(THEME, armorX, armorY, BAR_W, BAR_H, Color(18, 30, 52, 255))
        DrawBarLabel(Color(110, 160, 220, 255), "ARMOR", armorX, armorY)
        DrawBarValue(THEME, armorX, armorY, BAR_W, BAR_H, math.ceil(armor) .. " / " .. maxArmor)
    end

    -- Blood Armor HUD is drawn by the Book addon, including its Leech meter.
    -- =========================================================
    -- РАМКА ПОРТРЕТА (поверх VGUI)
    -- =========================================================
    if IsValid(portraitPanel) and portraitPanel:IsVisible() and not BOOK_DOTA.ScoreboardOpen then
        local px, py = portraitPanel:GetPos()
        local pw, ph = portraitPanel:GetSize()

        draw.RoundedBox(3, px - 3, py - 3, pw + 6, ph + 6, THEME.shadow)
        draw.RoundedBox(2, px - 1, py - 1, pw + 2, ph + 2, THEME.frameOuter)

        surface.SetDrawColor(THEME.cornerTop)
        surface.DrawRect(px, py, pw, 1)

        surface.SetDrawColor(THEME.cornerBot)
        surface.DrawRect(px, py + ph - 1, pw, 1)

        surface.SetDrawColor(THEME.cornerSide)
        surface.DrawRect(px - 5, py + 4, 3, ph - 8)
        surface.DrawRect(px + pw + 2, py + 4, 3, ph - 8)
    end
end)

-- =========================================================
-- МГНОВЕННОЕ СКРЫТИЕ ПОРТРЕТА ПРИ СМЕРТИ
-- =========================================================
hook.Add("HUDPaint", "BookDota_HUD_HidePortraitOnDeath", function()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    if not ply:Alive() then
        HidePortrait()
    end
end)

-- На случай, если клиент не успел обновить состояние (короткая задержка)
hook.Add("PostPlayerDeath", "BookDota_HUD_HidePortraitOnDeathHook", function(ply)
    if ply ~= LocalPlayer() then return end
    HidePortrait()
end)

hook.Add("PlayerSpawn", "BookDota_HUD_ResetPortrait", function(ply)
    if ply ~= LocalPlayer() then return end
    -- Портрет обновится в следующем HUDPaint-кадре через UpdatePortrait
    -- но сбрасываем позицию, если ранее уводили за экран
    portraitModel = nil
end)