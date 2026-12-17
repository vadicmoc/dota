AddCSLuaFile()

ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Dota Guard Spawn"
ENT.Category = "Book Dota"
ENT.Spawnable = true
ENT.AdminOnly = true
ENT.Model = "models/props_junk/wood_crate001a.mdl"

function ENT:SetupDataTables()
    self:NetworkVar("Int", 0, "TeamId")
    self:NetworkVar("String", 0, "SpawnClass")
    self:NetworkVar("Int", 1, "GuardCount")
    self:NetworkVar("Float", 0, "SpawnRadius")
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

        if not self:GetSpawnClass() or self:GetSpawnClass() == "" then
            self:SetSpawnClass("book_dota_creep_lane_melee")
        end
        if self:GetSpawnRadius() == 0 then
            self:SetSpawnRadius(80)
        end
        if self:GetGuardCount() == 0 then
            self:SetGuardCount(2)
        end
    end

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

    function ENT:Use() end
    function ENT:OnTakeDamage() return 0 end
    function ENT:PhysicsUpdate() end
end

if CLIENT then
    function ENT:Draw()
        if not self:GetNoDraw() then self:DrawModel() end
        if self:GetNoDraw() then return end

        local pos = self:GetPos() + Vector(0, 0, 50)
        local ang = LocalPlayer():EyeAngles()

        cam.Start3D2D(pos, Angle(0, ang.y - 90, 90), 0.2)
            local cls = self:GetSpawnClass()
            local cnt = self:GetGuardCount()
            local team = self:GetTeamId()

            draw.SimpleText("Guard Spawn", "DermaLarge", 0, -20, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(string.format("%s x%d", cls, cnt), "DermaDefaultBold", 0, 0, Color(200, 255, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            if team > 0 then
                draw.SimpleText("Team: " .. team, "DermaDefault", 0, 20, team == 2 and Color(255, 120, 120) or Color(120, 180, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        cam.End3D2D()
    end
end