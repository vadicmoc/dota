BOOK_DOTA = BOOK_DOTA or {}

-- Значения по умолчанию, если конфиг ещё не загружен
local function Cfg(key, default)
    if BOOK_DOTA.CONFIG and BOOK_DOTA.CONFIG[key] ~= nil then
        return BOOK_DOTA.CONFIG[key]
    end
    return default
end

-- Классы объектов, которые создают "игровую зону"
local ANCHOR_CLASSES = {
    "thaum_tower", "thaum_fountain", "thaum_avanpost", "thaum_forge",
    "thaum_sanctum", "thaum_altar", "thaum_portal", "thaum_observer",
    "ent_book_dota_spawn", "ent_book_dota_ent_spawn", "ent_book_dota_waypoint",
    "book_dota_creep_melee", "book_dota_creep_ranged", "book_dota_creep_roshan",
    "book_dota_creep_lane_melee", "book_dota_creep_lane_ranged",
    "ent_book_dota_rune", "ent_equipment_item"
}

-- Кэш позиций всех якорей на карте
local anchorPositions = {}
local lastAnchorUpdate = 0

local function UpdateAnchors()
    anchorPositions = {}
    for _, class in ipairs(ANCHOR_CLASSES) do
        for _, ent in ipairs(ents.FindByClass(class)) do
            if IsValid(ent) and not ent:IsPlayer() then
                anchorPositions[#anchorPositions + 1] = ent:GetPos()
            end
        end
    end
end

-- =========================================================
-- 1. КЛИЕНТСКАЯ БЛОКИРОВКА ДВИЖЕНИЯ И ВИЗУАЛ
-- =========================================================
if CLIENT then
    local cl_AnchorPositions = {}
    local cl_LastUpdate = 0

    local function Cl_UpdateAnchors()
        cl_AnchorPositions = {}
        for _, class in ipairs(ANCHOR_CLASSES) do
            for _, ent in ipairs(ents.FindByClass(class)) do
                if IsValid(ent) and not ent:IsPlayer() then
                    cl_AnchorPositions[#cl_AnchorPositions + 1] = ent:GetPos()
                end
            end
        end
    end

    local function Cl_IsInBounds(pos, maxDist)
        for _, anchorPos in ipairs(cl_AnchorPositions) do
            if pos:DistToSqr(anchorPos) <= (maxDist * maxDist) then
                return true
            end
        end
        return false
    end

    hook.Add("CreateMove", "BookDota_BoundaryBlock", function(cmd)
        if not Cfg("BOUNDARY_ENABLED", true) then return end
        if not Cfg("BOUNDARY_CLIENT_BLOCK", true) then return end

        local ply = LocalPlayer()
        if not IsValid(ply) then return end
        if not ply:Alive() then return end

        local t = ply:Team()
        if t ~= 2 and t ~= 3 then return end
        if ply:GetNWBool("InLobby", false) then return end

        local now = CurTime()
        local upd = Cfg("BOUNDARY_CLIENT_UPDATE", 1.0)
        if now - cl_LastUpdate > upd then
            cl_LastUpdate = now
            Cl_UpdateAnchors()
        end

        local maxDist = Cfg("BOUNDARY_MAX_DISTANCE", 1600)

        local currentPos = ply:GetPos()
        local forward = cmd:GetForwardMove()
        local side = cmd:GetSideMove()

        if forward == 0 and side == 0 then return end

        local moveDir = Vector(forward, side, 0)
        if moveDir:LengthSqr() < 0.01 then return end

        local speed = ply:GetRunSpeed()
        local nextPos = currentPos + moveDir:GetNormalized() * (speed * FrameTime() * 1.5)

        -- Cl_IsInBounds принимает maxDist
    local function Cl_IsInBounds(pos, maxDist)
        for _, anchorPos in ipairs(cl_AnchorPositions) do
            if pos:DistToSqr(anchorPos) <= (maxDist * maxDist) then
                return true
            end
        end
        return false
    end

        if not Cl_IsInBounds(nextPos, maxDist) then
            cmd:SetForwardMove(0)
            cmd:SetSideMove(0)
            cmd:SetUpMove(0)
        end
    end)
    -- =========================================================
    -- ВИЗУАЛЬНЫЙ ЭФФЕКТ (Виньетка и текст)
    -- =========================================================
    hook.Add("HUDPaint", "BookDota_BoundaryWarning", function()
        if not Cfg("BOUNDARY_ENABLED", true) then return end

        local ply = LocalPlayer()
        if not IsValid(ply) or not ply:Alive() then return end

        local t = ply:Team()
        if t ~= 2 and t ~= 3 then return end
        if ply:GetNWBool("InLobby", false) then return end

        local maxDist = Cfg("BOUNDARY_MAX_DISTANCE", 1600)
        local warnDist = Cfg("BOUNDARY_WARNING_DISTANCE", 400)

        local now = CurTime()
        local upd = Cfg("BOUNDARY_CLIENT_UPDATE", 1.0)
        if now - cl_LastUpdate > upd then
            cl_LastUpdate = now
            Cl_UpdateAnchors()
        end

        -- ... остальная логика, где вместо MAX_DISTANCE → maxDist, WARNING_DISTANCE → warnDist

        local pos = ply:GetPos()
        local minDistSqr = math.huge
        for _, anchorPos in ipairs(cl_AnchorPositions) do
            local dist = pos:DistToSqr(anchorPos)
            if dist < minDistSqr then
                minDistSqr = dist
            end
        end

        local minDist = math.sqrt(minDistSqr)
        local warnThreshold = maxDist - warnDist

        if minDist > warnThreshold then
            local alpha = math.Clamp((minDist - warnThreshold) / warnDist, 0, 1) * 200
            
            local scrW, scrH = ScrW(), ScrH()

            -- 1. Красная виньетка по краям экрана
            local vignetteSize = 100 + alpha * 0.5
            
            -- Верх
            draw.RoundedBox(0, 0, 0, scrW, vignetteSize, Color(255, 0, 0, alpha * 0.3))
            -- Низ
            draw.RoundedBox(0, 0, scrH - vignetteSize, scrW, vignetteSize, Color(255, 0, 0, alpha * 0.3))
            -- Лево
            draw.RoundedBox(0, 0, 0, vignetteSize, scrH, Color(255, 0, 0, alpha * 0.3))
            -- Право
            draw.RoundedBox(0, scrW - vignetteSize, 0, vignetteSize, scrH, Color(255, 0, 0, alpha * 0.3))

            -- 2. Предупреждающий текст в центре
            draw.SimpleTextOutlined(
                "WARNING: RETURNING TO PLAY AREA",
                "BookDota_HUD_Value",
                scrW / 2, scrH * 0.25,
                Color(255, 60, 60, alpha),
                TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
                2, Color(0, 0, 0, alpha)
            )

            -- 3. Шкала расстояния до границы
            local barW, barH = 200, 10
            local barX = scrW / 2 - barW / 2
            local barY = scrH * 0.25 + 40

            local frac = math.Clamp((minDist - warnThreshold) / warnDist, 0, 1)
            
            draw.RoundedBox(4, barX - 2, barY - 2, barW + 4, barH + 4, Color(0, 0, 0, alpha))
            draw.RoundedBox(2, barX, barY, barW, barH, Color(40, 0, 0, alpha))
            draw.RoundedBox(2, barX, barY, barW * frac, barH, Color(255, 30, 30, alpha))
        end
    end)

end

-- =========================================================
-- 2. СЕРВЕРНАЯ БЛОКИРОВКА (защита от телепорта / читов)
-- =========================================================
if SERVER then
    hook.Add("Think", "BookDota_BoundaryServer", function()
        if not Cfg("BOUNDARY_ENABLED", true) then return end
        if not Cfg("BOUNDARY_SERVER_BLOCK", true) then return end

        local now = CurTime()
        local upd = Cfg("BOUNDARY_ANCHOR_UPDATE", 2.0)
        if now - lastAnchorUpdate > upd then
            lastAnchorUpdate = now
            UpdateAnchors()
        end

        local maxDist = Cfg("BOUNDARY_MAX_DISTANCE", 1600)
        local maxDistSqr = maxDist * maxDist

        for _, ply in ipairs(player.GetAll()) do
            if not IsValid(ply) or not ply:Alive() then continue end
            if ply:GetNWBool("InLobby", false) then continue end

            local t = ply:Team()
            if t ~= 2 and t ~= 3 then continue end

            local pos = ply:GetPos()
            local inBounds = false
            local closestAnchor = nil
            local closestDist = math.huge

            for _, anchorPos in ipairs(anchorPositions) do
                local dist = pos:DistToSqr(anchorPos)
                if dist <= maxDistSqr then
                    inBounds = true
                    break
                end
                if dist < closestDist then
                    closestDist = dist
                    closestAnchor = anchorPos
                end
            end

            if not inBounds and closestAnchor then
                local dirFromAnchor = pos - closestAnchor
                dirFromAnchor.z = 0
                if dirFromAnchor:LengthSqr() < 0.01 then
                    dirFromAnchor = Vector(1, 0, 0)
                end
                dirFromAnchor:Normalize()

                local teleportDist = maxDist - 150
                local targetPos = closestAnchor + dirFromAnchor * teleportDist

                local startPos = targetPos + Vector(0, 0, 64)
                local tr = util.TraceHull({
                    start  = startPos,
                    endpos = startPos + Vector(0, 0, -512),
                    mins   = Vector(-16, -16, 0),
                    maxs   = Vector(16, 16, 72),
                    filter = ply,
                    mask   = MASK_PLAYERSOLID
                })

                if tr.Hit and not tr.StartSolid then
                    ply:SetPos(tr.HitPos + Vector(0, 0, 2))
                else
                    ply:SetPos(targetPos + Vector(0, 0, 50))
                end

                ply:SetVelocity(Vector(0, 0, 0))
                ply:ChatPrint("[Zone] You have reached the map boundary. Returning!")
                ply:EmitSound("dota/ui_deny_cooldown.ogg", 75, 100)

                local eff = EffectData()
                eff:SetOrigin(ply:GetPos())
                eff:SetScale(2)
                util.Effect("cball_explode", eff, true, true)
            end
        end
    end)
end

-- =========================================================
-- КОНСОЛЬНЫЕ КОМАНДЫ (админ)
-- =========================================================
local function IsAdmin(ply)
    if not IsValid(ply) then return true end
    return ply:IsAdmin() or ply:IsSuperAdmin()
end

if SERVER then
    concommand.Add("book_boundary_toggle", function(ply, cmd, args)
        if not IsAdmin(ply) then return end
        BOOK_DOTA.CONFIG = BOOK_DOTA.CONFIG or {}
        BOOK_DOTA.CONFIG.BOUNDARY_ENABLED = not (BOOK_DOTA.CONFIG.BOUNDARY_ENABLED ~= false)
        local state = BOOK_DOTA.CONFIG.BOUNDARY_ENABLED and "ON" or "OFF"
        local msg = "[Boundary] Enabled = " .. state
        if IsValid(ply) then ply:PrintMessage(HUD_PRINTCONSOLE, msg) else MsgN(msg) end
    end, nil, "Toggle boundary system ON/OFF")

    concommand.Add("book_boundary_maxdist", function(ply, cmd, args)
        if not IsAdmin(ply) then return end
        local v = tonumber(args[1])
        if not v or v < 100 then
            local msg = "[Boundary] Usage: book_boundary_maxdist <number> (min 100)"
            if IsValid(ply) then ply:PrintMessage(HUD_PRINTCONSOLE, msg) else MsgN(msg) end
            return
        end
        BOOK_DOTA.CONFIG = BOOK_DOTA.CONFIG or {}
        BOOK_DOTA.CONFIG.BOUNDARY_MAX_DISTANCE = v
        local msg = "[Boundary] MAX_DISTANCE = " .. v
        if IsValid(ply) then ply:PrintMessage(HUD_PRINTCONSOLE, msg) else MsgN(msg) end
    end, nil, "Set max distance from anchors")

    concommand.Add("book_boundary_warndist", function(ply, cmd, args)
        if not IsAdmin(ply) then return end
        local v = tonumber(args[1])
        if not v or v < 10 then
            local msg = "[Boundary] Usage: book_boundary_warndist <number> (min 10)"
            if IsValid(ply) then ply:PrintMessage(HUD_PRINTCONSOLE, msg) else MsgN(msg) end
            return
        end
        BOOK_DOTA.CONFIG = BOOK_DOTA.CONFIG or {}
        BOOK_DOTA.CONFIG.BOUNDARY_WARNING_DISTANCE = v
        local msg = "[Boundary] WARNING_DISTANCE = " .. v
        if IsValid(ply) then ply:PrintMessage(HUD_PRINTCONSOLE, msg) else MsgN(msg) end
    end, nil, "Set warning distance before boundary")

    concommand.Add("book_boundary_status", function(ply, cmd, args)
        BOOK_DOTA.CONFIG = BOOK_DOTA.CONFIG or {}
        local c = BOOK_DOTA.CONFIG
        local lines = {
            "[Boundary] Status:",
            "  ENABLED         = " .. tostring(c.BOUNDARY_ENABLED ~= false),
            "  MAX_DISTANCE    = " .. tostring(c.BOUNDARY_MAX_DISTANCE or 1600),
            "  WARNING_DISTANCE= " .. tostring(c.BOUNDARY_WARNING_DISTANCE or 400),
            "  SERVER_BLOCK    = " .. tostring(c.BOUNDARY_SERVER_BLOCK ~= false),
            "  CLIENT_BLOCK    = " .. tostring(c.BOUNDARY_CLIENT_BLOCK ~= false),
            "  ANCHOR_UPDATE   = " .. tostring(c.BOUNDARY_ANCHOR_UPDATE or 2.0),
            "  CLIENT_UPDATE   = " .. tostring(c.BOUNDARY_CLIENT_UPDATE or 1.0),
        }
        for _, line in ipairs(lines) do
            if IsValid(ply) then ply:PrintMessage(HUD_PRINTCONSOLE, line) else MsgN(line) end
        end
    end, nil, "Print current boundary settings")
end