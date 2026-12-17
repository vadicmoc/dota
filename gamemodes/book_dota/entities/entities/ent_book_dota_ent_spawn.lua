AddCSLuaFile()

ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Dota Entity Spawn"
ENT.Category = "Book Dota"
ENT.Spawnable = true
ENT.AdminOnly = true
ENT.Model = "models/props_junk/wood_crate001a.mdl"

function ENT:SetupDataTables()
    self:NetworkVar("String", 0, "SpawnClass")
    self:NetworkVar("Float", 0, "RespawnTime")
    self:NetworkVar("Float", 1, "SpawnRadius")
    self:NetworkVar("Int", 0, "TeamId")
    self:NetworkVar("String", 1, "SpawnLane")

    -- NEW: параметры падов
    self:NetworkVar("Float", 2, "PadJumpPower")
    self:NetworkVar("Float", 3, "PadHorizBoost")
    self:NetworkVar("Float", 4, "PadPushForce")
    self:NetworkVar("Float", 5, "PadUpBoost")
    self:NetworkVar("Float", 6, "PadSpeedPercent")
    self:NetworkVar("Float", 7, "PadDuration")
    self:NetworkVar("Float", 8, "PadCooldown")
    self:NetworkVar("Float", 9, "PadTriggerRadius")
end

function ENT:KeyValue(key, value)
    if key == "classname" then
        self:SetSpawnClass(value)
    elseif key == "respawn_time" then
        self:SetRespawnTime(tonumber(value) or 0)
    elseif key == "radius" then
        self:SetSpawnRadius(tonumber(value) or 60)
    elseif key == "team" then
        self:SetTeamId(tonumber(value) or 0)
    elseif key == "lane" then
        if self.SetSpawnLane then
            self:SetSpawnLane(tostring(value or ""))
        end
    -- NEW
    elseif key == "pad_jump_power" then
        self:SetPadJumpPower(tonumber(value) or 600)
    elseif key == "pad_horiz_boost" then
        self:SetPadHorizBoost(tonumber(value) or 1.5)
    elseif key == "pad_push_force" then
        self:SetPadPushForce(tonumber(value) or 900)
    elseif key == "pad_up_boost" then
        self:SetPadUpBoost(tonumber(value) or 200)
    elseif key == "pad_speed_percent" then
        self:SetPadSpeedPercent(tonumber(value) or 50)
    elseif key == "pad_duration" then
        self:SetPadDuration(tonumber(value) or 3.0)
    elseif key == "pad_cooldown" then
        self:SetPadCooldown(tonumber(value) or 0.5)
    elseif key == "pad_trigger_radius" then
        self:SetPadTriggerRadius(tonumber(value) or 110)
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

    if not self:GetSpawnClass() or self:GetSpawnClass() == "" then
        self:SetSpawnClass("item_healthkit")
    end
    if self:GetSpawnRadius() == 0 then
        self:SetSpawnRadius(32)
    end

    -- NEW: дефолты падов (если не заданы)
    if self:GetPadJumpPower()     == 0 then self:SetPadJumpPower(600)         end
    if self:GetPadHorizBoost()    == 0 then self:SetPadHorizBoost(1.5)        end
    if self:GetPadPushForce()     == 0 then self:SetPadPushForce(900)         end
    if self:GetPadUpBoost()       == 0 then self:SetPadUpBoost(200)           end
    if self:GetPadSpeedPercent()  == 0 then self:SetPadSpeedPercent(50)       end
    if self:GetPadDuration()      == 0 then self:SetPadDuration(3.0)          end
    if self:GetPadCooldown()      == 0 then self:SetPadCooldown(0.5)          end
    if self:GetPadTriggerRadius() == 0 then self:SetPadTriggerRadius(110)     end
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
        if not self:GetNoDraw() then
            self:DrawModel()
        end
        if self:GetNoDraw() then return end

        local pos = self:GetPos() + Vector(0, 0, 50)
        local ang = LocalPlayer():EyeAngles()

        cam.Start3D2D(pos, Angle(0, ang.y - 90, 90), 0.2)
            local cls = self:GetSpawnClass()
            local rt = self:GetRespawnTime()
            local team = self:GetTeamId()

            draw.SimpleText("Entity Spawn", "DermaLarge", 0, -20, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(cls, "DermaDefaultBold", 0, 0, Color(200, 255, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(rt > 0 and ("Respawn: " .. rt .. "s") or "No respawn", "DermaDefault", 0, 20, Color(200, 200, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            if team > 0 then
                draw.SimpleText("Team: " .. team, "DermaDefault", 0, 40, team == 2 and Color(255, 120, 120) or Color(120, 180, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end

            -- NEW: если это пад — показываем параметры
            local PAD_CLASSES = {
                ["ent_book_dota_jumppad"]  = true,
                ["ent_book_dota_pusher"]   = true,
                ["ent_book_dota_speedpad"] = true,
            }
            if PAD_CLASSES[cls] then
                local line
                if cls == "ent_book_dota_jumppad" then
                    line = string.format("Jump %d / ×%.1f",
                        self:GetPadJumpPower(), self:GetPadHorizBoost())
                elseif cls == "ent_book_dota_pusher" then
                    line = string.format("Push %d / +%d",
                        self:GetPadPushForce(), self:GetPadUpBoost())
                elseif cls == "ent_book_dota_speedpad" then
                    line = string.format("+%d%% / %.1fs",
                        self:GetPadSpeedPercent(), self:GetPadDuration())
                end
                draw.SimpleText(line, "DermaDefault", 0, 60, Color(220, 180, 120), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                draw.SimpleText(string.format("Radius %d", self:GetPadTriggerRadius()), "DermaDefault", 0, 80, Color(180, 180, 180), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        cam.End3D2D()
    end
end