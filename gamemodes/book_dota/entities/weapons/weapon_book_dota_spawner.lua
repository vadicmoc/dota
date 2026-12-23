if SERVER then
    AddCSLuaFile()
end

SWEP.Base = "weapon_base"
SWEP.PrintName = "Dota Spawn Editor"
SWEP.Category = "Book Dota"
SWEP.Spawnable = false
SWEP.AdminOnly = true

SWEP.ViewModel = "models/weapons/c_toolgun.mdl"
SWEP.WorldModel = "models/weapons/w_toolgun.mdl"
SWEP.UseHands = true
SWEP.HoldType = "pistol"
SWEP.Primary.Automatic = false
SWEP.Primary.Delay = 0.3
SWEP.Primary.Ammo = "none"
SWEP.Secondary.Ammo = "none"
SWEP.DrawAmmo = false
SWEP.DrawCrosshair = true
SWEP.Category = "Library of the Banished"
SWEP.SubCategory = "Other"

-- =========================================================
-- ОБЩЕЕ
-- =========================================================
local MODE = {
    PLAYER   = "player",
    ENTITY   = "entity",
    WAYPOINT = "waypoint",
}

SWEP.CurrentMode = MODE.PLAYER
SWEP.TeamId = 2
SWEP.RoleId = "any"
SWEP.Priority = 0
SWEP.SpawnClass = "item_healthkit"
SWEP.RespawnTime = 0
SWEP.SpawnRadius = 32
SWEP.EntityTeamId = 0
SWEP.SpawnLane = ""          -- для лейновых крипов (entity mode)

SWEP.WaypointLane = "mid"
SWEP.WaypointOrder = 0

SWEP.SpawnerPreset = "normal"

-- Guard defaults
SWEP.GuardTeamId = 3
SWEP.GuardClass  = "book_dota_creep_melee"
SWEP.GuardCount  = 2
SWEP.GuardRadius = 80
function SWEP:SetMode(mode)
    self.CurrentMode = mode
end

-- =========================================================
-- ЛКМ: спавн ноды в точке взгляда
-- =========================================================
function SWEP:PrimaryAttack()
    self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)

    local ply = self:GetOwner()
    if not IsValid(ply) then return end

    local tr = ply:GetEyeTrace()
    if not tr.Hit then return end

    local pos = tr.HitPos + tr.HitNormal * 8
    local ang = Angle(0, ply:EyeAngles().y, 0)

    -- =========================================================
    -- PLAYER SPAWN
    -- =========================================================
    if self.CurrentMode == MODE.PLAYER then
	if SERVER then
        local ent = ents.Create("ent_book_dota_spawn")
        if not IsValid(ent) then return end

        ent:SetPos(pos + Vector(0, 0, 25))
        ent:SetAngles(ang)
        ent:SetTeamId(self.TeamId)
        ent:SetRoleId(self.RoleId)
        ent:SetPriority(self.Priority)
        ent:Spawn()
        ent:Activate()
end
        ply:ChatPrint(string.format(
            "[Dota] Player spawn placed (team=%d, role=%s, priority=%d)",
            self.TeamId, self.RoleId, self.Priority
        ))
        ply:EmitSound("buttons/button15.wav")

    -- =========================================================
    -- WAYPOINT
    -- =========================================================
    elseif self.CurrentMode == MODE.WAYPOINT then
        if not scripted_ents.GetStored("ent_book_dota_waypoint") then
            ply:ChatPrint("[Dota] ERROR: ent_book_dota_waypoint is not registered!")
            return
        end

        local ent = ents.Create("ent_book_dota_waypoint")
        if not IsValid(ent) then
            ply:ChatPrint("[Dota] Failed to create waypoint entity.")
            return
        end
if SERVER then
        ent:SetPos(pos)
        ent:SetAngles(ang)
        ent:SetLaneId(self.WaypointLane or "mid")
        ent:SetOrder(self.WaypointOrder or 0)
        ent:Spawn()
        ent:Activate()
end
        ply:ChatPrint(string.format(
            "[Dota] Waypoint placed (lane=%s, order=%d)",
            self.WaypointLane or "mid", self.WaypointOrder or 0
        ))
        ply:EmitSound("buttons/button15.wav")

    -- =========================================================
    -- GUARD SPAWN
    -- =========================================================
    elseif self.CurrentMode == "guard" then
        if SERVER then
            local ent = ents.Create("ent_book_dota_guard_spawn")
            if not IsValid(ent) then return end

            ent:SetPos(pos + Vector(0, 0, 25))
            ent:SetAngles(ang)
            ent:SetTeamId(self.GuardTeamId or 3)
            ent:SetSpawnClass(self.GuardClass or "book_dota_creep_melee")
            ent:SetGuardCount(self.GuardCount or 2)
            ent:SetSpawnRadius(self.GuardRadius or 80)

            ent:Spawn()
            ent:Activate()
        end
        ply:ChatPrint(string.format(
            "[Dota] Guard spawn placed (class=%s, team=%d, count=%d)",
            self.GuardClass or "book_dota_creep_melee",
            self.GuardTeamId or 3,
            self.GuardCount or 2
        ))
        ply:EmitSound("buttons/button15.wav")

    -- =========================================================
    -- ENTITY SPAWN
    -- =========================================================
    else
	if SERVER then
        local ent = ents.Create("ent_book_dota_ent_spawn")
        if not IsValid(ent) then return end

        ent:SetPos(pos + Vector(0, 0, 25))
        ent:SetAngles(ang)
        ent:SetSpawnClass(self.SpawnClass)
        ent:SetRespawnTime(self.RespawnTime)
        ent:SetSpawnRadius(self.SpawnRadius)
        ent:SetTeamId(self.EntityTeamId or 0)
        -- Параметры падов
        if ent.SetJumpPower then
            ent:SetJumpPower(self.PadJumpPower or 600)
        end
        if ent.SetHorizBoost then
            ent:SetHorizBoost(self.PadHorizBoost or 1.5)
        end
        if ent.SetPushForce then
            ent:SetPushForce(self.PadPushForce or 900)
        end
        if ent.SetUpBoost then
            ent:SetUpBoost(self.PadUpBoost or 200)
        end
        if ent.SetSpeedBonusPercent then
            ent:SetSpeedBonusPercent(self.PadSpeedPercent or 50)
        end
        if ent.SetDuration then
            ent:SetDuration(self.PadDuration or 3.0)
        end
        if ent.SetCooldown then
            ent:SetCooldown(self.PadCooldown or 0.5)
        end
        if ent.SetTriggerRadius then
            ent:SetTriggerRadius(self.PadTriggerRadius or 110)
        end
        -- Прокидываем lane (если сущность поддерживает SpawnLane)
        -- Прокидываем lane (если сущность поддерживает SpawnLane)
        if ent.SetSpawnLane and self.SpawnLane and self.SpawnLane ~= "" then
            local laneToSend = self.SpawnLane
            -- Defensive: tier имеет смысл только для башен,
            -- для остальных классов срезаем ":N"
            if self.SpawnClass ~= "thaum_tower" then
                laneToSend = self.SpawnLane:match("^([^:]+)") or self.SpawnLane
            end
            ent:SetSpawnLane(laneToSend)
        end

        ent:Spawn()
        ent:Activate()
end
        ply:ChatPrint(string.format(
            "[Dota] Entity spawn placed (class=%s, team=%d, respawn=%s, lane=%s)",
            self.SpawnClass,
            self.EntityTeamId or 0,
            tostring(self.RespawnTime),
            (self.SpawnLane ~= "" and self.SpawnLane) or "-"
        ))
        ply:EmitSound("buttons/button15.wav")
    end
end

-- =========================================================
-- ПКМ: удалить ноду под прицелом
-- =========================================================
function SWEP:SecondaryAttack()
    self:SetNextSecondaryFire(CurTime() + 0.3)

    local ply = self:GetOwner()
    if not IsValid(ply) then return end

    local eyePos = ply:EyePos()
    local aim    = ply:GetAimVector()

    local NODE_CLASSES = {
        ["ent_book_dota_spawn"]       = true,
        ["ent_book_dota_ent_spawn"]   = true,
        ["ent_book_dota_waypoint"]    = true,
        ["ent_book_dota_guard_spawn"] = true,  -- NEW
    }

    -- Ищем ноды в радиусе 200 от игрока
    local best = nil
    local bestDist = 200 * 200
if SERVER then
    for _, ent in ipairs(ents.FindInSphere(eyePos, 200)) do
        if not IsValid(ent) then continue end
        if not NODE_CLASSES[ent:GetClass()] then continue end

        -- Направление на ноду в конусе взгляда
        local toEnt = ent:GetPos() - eyePos
        local dist  = toEnt:Length()
        if dist < 1 then continue end

        local dot = aim:Dot(toEnt / dist)
        if dot < 0.85 then continue end  -- ~30° конус

        -- Проверяем, что нет стены между игроком и нодой
        local tr = util.TraceLine({
            start  = eyePos,
            endpos = ent:GetPos(),
            filter = ply,
            mask   = MASK_SOLID_BRUSHONLY,  -- только мир, не энтити
        })
        if tr.Hit then continue end

        if dist < bestDist then
            bestDist = dist
            best = ent
        end
    end
end
    if IsValid(best) then
        local cls = best:GetClass()
        best:Remove()
        ply:ChatPrint("[Dota] Node removed (" .. cls .. ").")
        ply:EmitSound("buttons/button10.wav")
    else
        ply:ChatPrint("[Dota] No node in sight.")
    end
end

-- =========================================================
-- RELOAD: сохранить всё
-- =========================================================
function SWEP:Reload()
    local ply = self:GetOwner()
    if not IsValid(ply) then return end

    if not SERVER then return end
    if not BOOK_DOTA or not BOOK_DOTA.SaveSpawns then
        ply:ChatPrint("[Dota] Spawn save system is not available on the server.")
        return
    end

    local n = BOOK_DOTA:SaveSpawns()
    n = tonumber(n) or 0

    ply:ChatPrint("[Dota] Saved " .. n .. " nodes.")
    ply:EmitSound("buttons/button14.wav")
end