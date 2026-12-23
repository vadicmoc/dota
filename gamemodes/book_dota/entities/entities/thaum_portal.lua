AddCSLuaFile()

ENT.Type = "anim"
ENT.Base        = "ent_book_sck_base"
ENT.PrintName = "Nether Portal"
ENT.IsBuilding = true
ENT.Author = "Vadicmoc"
ENT.Category = "Library of the Banished"
ENT.SubCategory = "Thaumaturgy"
ENT.Spawnable = true
ENT.AdminOnly = true

ENT.Model = "models/hunter/tubes/tube2x2x2.mdl"

-- Модельки с фиолетовым оттенком (портальная тема)
ENT.WElements = {

	["RIB"] = { type = "Model", model = "models/Gibs/HGIBS_spine.mdl", bone = "static_prop", rel = "", pos = Vector(-32.343, 37.146, -11.121), angle = Angle(-9.057, -23.713, 122.874), size = Vector(5, 5, 5), color = Color(255, 0, 254, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["RIB+"] = { type = "Model", model = "models/Gibs/HGIBS_spine.mdl", bone = "static_prop", rel = "", pos = Vector(25.497, 25.252, -16.941), angle = Angle(52.742, 8.623, 135.808), size = Vector(5, 5, 6), color = Color(241, 0, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["RIB++"] = { type = "Model", model = "models/Gibs/HGIBS_spine.mdl", bone = "static_prop", rel = "", pos = Vector(42.861, -36.247, -23.885), angle = Angle(144.431, -112.096, 137.964), size = Vector(5, 5, 5), color = Color(195, 0, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["RIB+++"] = { type = "Model", model = "models/Gibs/HGIBS_spine.mdl", bone = "static_prop", rel = "", pos = Vector(-44.013, -42.376, -24.634), angle = Angle(-51.737, -66.826, -43.114), size = Vector(5, 5, 6), color = Color(234, 0, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name"] = { type = "Model", model = "models/cliffs/rocks_large02_veg.mdl", bone = "static_prop", rel = "", pos = Vector(28.293, -25.131, -53.703), angle = Angle(0, 0, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name+"] = { type = "Model", model = "models/cliffs/rocks_medium01.mdl", bone = "static_prop", rel = "", pos = Vector(-30.189, 32.201, -49.308), angle = Angle(0, -76.981, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name++"] = { type = "Model", model = "models/cliffs/rocks_small02.mdl", bone = "static_prop", rel = "", pos = Vector(-13.082, -45.283, -49.308), angle = Angle(0, -76.981, 0), size = Vector(2, 2, 2), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name+++"] = { type = "Model", model = "models/props_wasteland/rockcliff01b.mdl", bone = "static_prop", rel = "", pos = Vector(-12.758, 5.889, -5.598), angle = Angle(0, 4.528, 0), size = Vector(1, 1, 0.2), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} },
	["element_name77777"] = { type = "Model", model = "models/props_phx/construct/wood/wood_wire_angle360x1.mdl", bone = "static_prop", rel = "", pos = Vector(-3.804, -10.65, 46.536), angle = Angle(90, 0, 90), size = Vector(1, 1, 0.2), color = Color(255, 0, 254, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/alyx/emptool_glow", skin = 0, bodygroup = {} },
	["element_name77777+"] = { type = "Model", model = "models/props_phx/construct/windows/window_curve360x1.mdl", bone = "static_prop", rel = "", pos = Vector(-4.166, -15.386, 46.097), angle = Angle(90, 0, 90), size = Vector(1.2, 1.2, 0.4), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_wasteland/rockcliff02c", skin = 0, bodygroup = {} },
	["element_name77777++"] = { type = "Model", model = "models/props_phx/construct/windows/window_curve360x1.mdl", bone = "static_prop", rel = "", pos = Vector(-4.166, -15.386, 46.097), angle = Angle(90, 0, 90), size = Vector(1.1, 1.1, 0.4), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "phoenix_storms/metalbox", skin = 0, bodygroup = {} },
	["element_name77777+++"] = { type = "Model", model = "models/props_phx/construct/windows/window_curve360x1.mdl", bone = "static_prop", rel = "", pos = Vector(-4.166, -15.386, 46.097), angle = Angle(90, 0, 90), size = Vector(1.3, 1.3, 0.4), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_wasteland/rockcliff02c", skin = 0, bodygroup = {} },
	["element_name777777"] = { type = "Model", model = "models/phxtended/tri1x1.mdl", bone = "static_prop", rel = "", pos = Vector(35.928, -7.186, -31.617), angle = Angle(90, -90, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "phoenix_storms/metalbox", skin = 0, bodygroup = {} },
	["element_name777777+"] = { type = "Model", model = "models/phxtended/tri1x1.mdl", bone = "static_prop", rel = "", pos = Vector(-50.886, -9.657, -32.904), angle = Angle(90, 90, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "phoenix_storms/metalbox", skin = 0, bodygroup = {} }


}

ENT.WElementsJiggle = { ["Base"] = true }
ENT.BaseHealth = 99999
ENT.HealthPerPlayer = 0

-- Парные порталы (связываем их через таблицу по индексам)
if SERVER then
    util.AddNetworkString("BookDota_Portal_Progress")
    util.AddNetworkString("BookDota_Portal_Cancel")

    local PORTAL_CAST_TIME = 3.0
    local PORTAL_COOLDOWN = 15.0

function ENT:Initialize()
    self:SetModel(self.Model)
    self:PhysicsInit(SOLID_VPHYSICS)
    self:SetMoveType(MOVETYPE_VPHYSICS)
    self:SetSolid(SOLID_VPHYSICS)
    self:SetMaterial("Models/effects/vol_light001")
    self:SetColor(Color(255, 255, 255, 255))
    self:SetRenderMode(1)

    local phys = self:GetPhysicsObject()
    if IsValid(phys) then
        phys:Wake()
        phys:EnableMotion(false)
    end

    self:SetMaxHealth(self.BaseHealth)
    self:SetHealth(self.BaseHealth)

    self.Pair = nil

    -- Находим парный портал
    timer.Simple(0.5, function()
        if not IsValid(self) then return end
        self:FindPair()
    end)
end
-- =========================================================
-- Поиск пары.
--   Связываем ВЗАИМНО: self.Pair = other, other.Pair = self.
--   Уже связанные порталы (у которых Pair валиден) пропускаем,
--   чтобы при 3+ порталах не получалось «треугольника».
--   Если свободного соседа нет — портал остаётся без пары
--   (телепорт не работает, пока пара не найдётся).
-- =========================================================
function ENT:FindPair()
    -- Уже связан и пара жива — ничего не делаем
    if IsValid(self.Pair) then return end

    local portals = ents.FindByClass("thaum_portal")
    if #portals < 2 then return end

    local best, bestDist

    for _, ent in ipairs(portals) do
        if not IsValid(ent) or ent == self then continue end

        -- Пропускаем порталы, у которых уже есть валидная пара
        if IsValid(ent.Pair) then continue end

        local dist = self:GetPos():DistToSqr(ent:GetPos())
        if not bestDist or dist < bestDist then
            bestDist = dist
            best = ent
        end
    end

    if not IsValid(best) then return end

    -- Взаимное связывание
    self.Pair = best
    best.Pair = self
end
    function ENT:OnTakeDamage(dmginfo)
        return 0
    end

function ENT:Use(activator, caller)
    if not IsValid(activator) or not activator:IsPlayer() then return end
    if not activator:Alive() or activator:GetNWBool("InLobby", false) then return end

    -- Если игрок уже кастует (на этом портале) — отмена
    if activator._PortalCasting and activator._PortalTarget == self then
        activator._PortalCasting = false
        activator._PortalTarget = nil
        activator:Freeze(false)
        net.Start("BookDota_Portal_Cancel")
        net.Send(activator)
        activator:ChatPrint("[Portal] Cast cancelled.")
        return
    end

    -- Кд
    if activator._PortalCooldown and activator._PortalCooldown > CurTime() then
        local left = math.ceil(activator._PortalCooldown - CurTime())
        activator:ChatPrint("[Portal] Cooldown: " .. left .. "s")
        return
    end

    -- Пара могла «распасться» (портал-сосед удалён) — пробуем найти заново
    if not IsValid(self.Pair) then
        self.Pair = nil
        self:FindPair()
    end

    if not IsValid(self.Pair) then
        activator:ChatPrint("[Portal] No free pair found.")
        return
    end

    -- Начинаем каст
    activator._PortalCasting = true
    activator._PortalTarget = self
    activator:Freeze(true)
    activator:EmitSound("dota/ui_portal_loop_alt.ogg", 75, 100)

    net.Start("BookDota_Portal_Progress")
        net.WriteFloat(CurTime() + PORTAL_CAST_TIME)
    net.Send(activator)

    local timerName = "PortalCast_" .. activator:SteamID64()
    timer.Remove(timerName)
        
        timer.Create(timerName, PORTAL_CAST_TIME, 1, function()
            if not IsValid(activator) or not activator._PortalCasting then return end
            if not IsValid(self) or not IsValid(self.Pair) then
                activator:Freeze(false)
                activator._PortalCasting = false
                return
            end

            -- =========================================================
            -- ПОИСК БЕЗОПАСНОГО МЕСТА СБОКУ ОТ ПОРТАЛА
            -- =========================================================
            local pairPos = self.Pair:GetPos()
            local targetPos = nil
            
            -- Определяем "свою" ось портала (используем направление спавна, чтобы не зависеть от угла модели)
            local dir = self.Pair:GetAngles():Forward()
            dir.z = 0
            if dir:LengthSqr() < 0.01 then dir = Vector(1, 0, 0) end
            dir:Normalize()

            -- Проверяем 4 стороны: вперед, назад, влево, вправо (относительно портала)
            local right = Vector(-dir.y, dir.x, 0)
            local candidates = {
                dir * 100,      -- вперед
                -dir * 100,     -- назад
                right * 100,    -- вправо
                -right * 100,   -- влево
            }

            for _, offset in ipairs(candidates) do
                local startPos = pairPos + offset + Vector(0, 0, 40) -- приподнимаем над землей
                local tr = util.TraceHull({
                    start  = startPos,
                    endpos = startPos + Vector(0, 0, -256), -- ищем землю
                    mins   = Vector(-16, -16, 0),
                    maxs   = Vector(16, 16, 72),
                    filter = activator,
                    mask   = MASK_PLAYERSOLID
                })

                if tr.Hit and not tr.StartSolid then
                    targetPos = tr.HitPos + Vector(0, 0, 1)
                    break
                end
            end

            -- Фоллбэк, если рядом всё занято
            if not targetPos then
                targetPos = pairPos + Vector(0, 0, 100)
            end

            -- ТЕЛЕПОРТ
            activator:SetPos(targetPos)
            
            -- Отправляем легкий импульс в сторону от портала (чтобы не вставать в текстуру)
            local pushDir = (targetPos - pairPos)
            pushDir.z = 0
            if pushDir:LengthSqr() > 0.01 then
                pushDir:Normalize()
                activator:SetVelocity(pushDir * 250 + Vector(0, 0, 50))
            else
                activator:SetVelocity(Vector(0, 0, 50))
            end

            activator:Freeze(false)
            activator:ViewPunch(Angle(math.Rand(-15, 15), math.Rand(-15, 15), math.Rand(-15, 15)))
            
            activator:EmitSound("dota/ui_portal_disappear.ogg", 100, 100)
            activator:ChatPrint("[Portal] You have been teleported!")
            
            activator._PortalCasting = false
            activator._PortalTarget = nil
            activator._PortalCooldown = CurTime() + PORTAL_COOLDOWN
            
            net.Start("BookDota_Portal_Cancel")
            net.Send(activator)
        end)
 end

    -- Отмена каста при смерти
    hook.Add("PlayerDeath", "Portal_CleanupOnDeath", function(ply)
        if ply._PortalCasting then
            ply._PortalCasting = false
            ply._PortalTarget = nil
            ply:Freeze(false)
            net.Start("BookDota_Portal_Cancel")
            net.Send(ply)
        end
    end)
end

if CLIENT then
    function ENT:Draw()
        self:DrawModel()
    end

    -- Отрисовка прогресс-бара в стиле HUD
    local PortalCastEnd = 0

    net.Receive("BookDota_Portal_Progress", function()
        PortalCastEnd = net.ReadFloat()
    end)

    net.Receive("BookDota_Portal_Cancel", function()
        PortalCastEnd = 0
    end)

    -- Используем шрифт из HUD
    surface.CreateFont("BookDota_PortalHUD_Font", {
        font = "Segoe UI", size = 18, weight = 900, antialias = true
    })

    hook.Add("HUDPaint", "BookDota_Portal_HUD", function()
        if PortalCastEnd <= CurTime() then return end
        
        local left = math.max(0, PortalCastEnd - CurTime())
        local frac = 1 - (left / 3.0)
        
        local scrW, scrH = ScrW(), ScrH()
        
        -- Параметры полоски (в стиле HUD)
        local BAR_W = 300
        local BAR_H = 24
        local X = scrW / 2 - BAR_W / 2
        local Y = scrH * 0.65

        -- Тема из cl_hud
        local THEME = {
            shadow      = Color(0, 0, 0, 180),
            frameOuter  = Color(45, 50, 55, 255),
            frameInner  = Color(12, 14, 16, 245),
            cornerTop   = Color(110, 120, 130, 220),
            cornerBot   = Color(30, 35, 40, 255),
            cornerSide  = Color(70, 78, 86, 230),
        }
        
        -- 1. Фон и рамка (как у HP/ARMOR)
        draw.RoundedBox(3, X - 3, Y - 3, BAR_W + 6, BAR_H + 6, THEME.shadow)
        draw.RoundedBox(2, X - 1, Y - 1, BAR_W + 2, BAR_H + 2, THEME.frameOuter)
        draw.RoundedBox(1, X + 2, Y + 2, BAR_W - 4, BAR_H - 4, THEME.frameInner)

        -- 2. Заливка прогресса (фиолетовая для портала)
        local fillW = (BAR_W - 4) * frac
        if fillW > 0 then
            draw.RoundedBox(1, X + 2, Y + 2, fillW, BAR_H - 4, Color(180, 0, 255, 245))
            -- Блик сверху
            if fillW > 2 then
                draw.RoundedBox(1, X + 3, Y + 3, math.max(fillW - 2, 0), 3, Color(230, 150, 255, 180))
            end
        end

        -- 3. Уголки (как в HUD)
        surface.SetDrawColor(THEME.cornerTop)
        surface.DrawRect(X, Y, BAR_W, 1)
        surface.SetDrawColor(THEME.cornerBot)
        surface.DrawRect(X, Y + BAR_H - 1, BAR_W, 1)
        surface.SetDrawColor(THEME.cornerSide)
        surface.DrawRect(X - 5, Y + 4, 3, BAR_H - 8)
        surface.DrawRect(X + BAR_W + 2, Y + 4, 3, BAR_H - 8)

        -- 4. Текст
        draw.SimpleTextOutlined(
            "TELEPORTING... " .. string.format("%.1f", left) .. "s",
            "BookDota_PortalHUD_Font",
            scrW / 2, Y - 12,
            Color(255, 255, 255),
            TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM,
            1, Color(0, 0, 0, 255)
        )
    end)
end