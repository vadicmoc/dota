AddCSLuaFile()

ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Dota Player Spawn"
ENT.Category = "Book Dota"
ENT.Spawnable = true
ENT.AdminOnly = true
ENT.Model = "models/props_junk/wood_crate001a.mdl"

function ENT:SetupDataTables()
    self:NetworkVar("Int", 0, "TeamId")
    self:NetworkVar("String", 0, "RoleId")
    self:NetworkVar("Int", 1, "Priority")
end

function ENT:KeyValue(key, value)
    if key == "team" then
        self:SetTeamId(tonumber(value) or 2)
    elseif key == "role" then
        self:SetRoleId(value ~= "" and value or "any")
    elseif key == "priority" then
        self:SetPriority(tonumber(value) or 0)
    end
end

if SERVER then
    function ENT:Initialize()
        self:SetModel(self.Model)
        self:PhysicsInit(SOLID_NONE)
        self:SetMoveType(MOVETYPE_NONE)
        self:SetSolid(SOLID_NONE)
        self:SetNotSolid(true)
        self:DrawShadow(false)
        self:SetNoDraw(true)

        local phys = self:GetPhysicsObject()
        if IsValid(phys) then phys:Sleep() end

        if not self:GetTeamId() or self:GetTeamId() == 0 then
            self:SetTeamId(2)
        end
        if not self:GetRoleId() or self:GetRoleId() == "" then
            self:SetRoleId("any")
        end
    end

    -- Каждый тик проверяем: если рядом админ с оружием-спавнером — показать ноду
    function ENT:Think()
        local visible = false
        for _, ply in ipairs(player.GetAll()) do
            if IsValid(ply) then
                local wep = ply:GetActiveWeapon()
                if IsValid(wep) and wep:GetClass() == "weapon_book_dota_spawner" then
                    if ply:GetPos():DistToSqr(self:GetPos()) < 2000 * 2000 then
                        visible = true
                        break
                    end
                end
            end
        end

        self:SetNoDraw(not visible)

        self:NextThink(CurTime() + 0.2)
        return true
    end

    -- Запрет на использование/урон/толкание
    function ENT:Use() end

    function ENT:OnTakeDamage() return 0 end

    function ENT:PhysicsUpdate() end
end

if CLIENT then
    function ENT:Draw()
        if not self:GetNoDraw() then
            self:DrawModel()
        end

        -- Рисуем только когда видима (админ рядом)
        if self:GetNoDraw() then return end

        local pos = self:GetPos() + Vector(0, 0, 50)
        local ang = LocalPlayer():EyeAngles()

        cam.Start3D2D(pos, Angle(0, ang.y - 90, 90), 0.2)
            local team = self:GetTeamId()
            local role = self:GetRoleId()
            local pr = self:GetPriority()

            local teamCol = team == 2 and Color(220, 60, 60) or Color(60, 120, 220)
            local teamName = team == 2 and "ATTACKERS" or "DEFENDERS"

            draw.SimpleText("Dota Spawn", "DermaLarge", 0, -20, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(teamName .. " / " .. role, "DermaDefaultBold", 0, 0, teamCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText("Priority: " .. pr, "DermaDefault", 0, 20, Color(200, 200, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        cam.End3D2D()
    end
end