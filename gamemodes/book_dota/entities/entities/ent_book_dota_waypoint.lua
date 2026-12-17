AddCSLuaFile()

ENT.Type = "anim"
ENT.Base = "base_entity"
ENT.PrintName = "Dota Waypoint"
ENT.Spawnable = false
ENT.AdminOnly = true
ENT.Category = "Library of the Banished"

ENT.RenderGroup = RENDERGROUP_TRANSLUCENT

function ENT:SetupDataTables()
    self:NetworkVar("String", 0, "LaneId")
    self:NetworkVar("Int",    1, "Order")
end

function ENT:Initialize()
    self:SetModel("models/hunter/plates/plate.mdl")
    self:SetSolid(SOLID_NONE)
    self:SetMoveType(MOVETYPE_NONE)
    self:SetCollisionGroup(COLLISION_GROUP_IN_VEHICLE)

    if SERVER then
        self:SetNoDraw(true)
        self:SetRenderMode(RENDERMODE_TRANSALPHA)
        self:SetColor(Color(0, 0, 0, 0))
    end
end

if CLIENT then
    local COL_MID = Color(255, 200, 60, 220)
    local COL_TOP = Color(80, 200, 255, 220)
    local COL_BOT = Color(255, 100, 200, 220)
    local COL_OTH = Color(200, 200, 200, 220)

    local COLORS = {
        mid = COL_MID,
        top = COL_TOP,
        bot = COL_BOT,
    }

    surface.CreateFont("DotaWaypoint_Lane", {
        font = "Roboto", size = 20, weight = 900, antialias = true
    })

    -- 3D-визуализация waypoint'ов ТОЛЬКО когда в руках spawner.
    hook.Add("PostDrawTranslucentRenderables", "BookDota_DrawWaypoints", function(bDrawingDepth, bDrawingSkybox)
        -- Пропускаем depth pass (иначе рисуем дважды за кадр)
        -- и skybox pass.
        if bDrawingDepth then return end
        if bDrawingSkybox then return end

        local lp = LocalPlayer()
        if not IsValid(lp) then return end

        -- Только когда в руках weapon_book_dota_spawner
        local wep = lp:GetActiveWeapon()
        if not IsValid(wep) or wep:GetClass() ~= "weapon_book_dota_spawner" then return end

        for _, wp in ipairs(ents.FindByClass("ent_book_dota_waypoint")) do
            if not IsValid(wp) then continue end

            local lane  = wp:GetLaneId() or "?"
            local order = wp:GetOrder() or 0
            local pos   = wp:GetPos() + Vector(0, 0, 40)
            local col   = COLORS[lane] or COL_OTH

            -- 3D-крест + сфера
            render.SetColorMaterial()
            render.DrawWireframeSphere(pos, 12, 8, 8, col, true)
            render.DrawLine(pos + Vector(-14, 0, 0), pos + Vector(14, 0, 0), col, true)
            render.DrawLine(pos + Vector(0, -14, 0), pos + Vector(0, 14, 0), col, true)
            render.DrawLine(pos + Vector(0, 0, -14), pos + Vector(0, 0, 14), col, true)

            -- 2D-подпись
            local scr = pos:ToScreen()
            if scr.visible then
                local label = string.format("%s #%d", string.upper(lane), order)
                draw.SimpleTextOutlined(label, "DotaWaypoint_Lane",
                    scr.x, scr.y + 16, col,
                    TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP,
                    1, Color(0, 0, 0, 255))
            end
        end
    end)
end