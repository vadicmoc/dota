AddCSLuaFile()

ENT.Type      = "anim"
ENT.Base      = "base_gmodentity"
ENT.PrintName = "Rock"
ENT.Category  = "Book Dota"
ENT.Spawnable = false
ENT.AdminOnly = true

-- =========================================================
-- МОДЕЛИ КАМНЕЙ (выбирается случайная при спавне)
-- =========================================================
ENT.Models = {
    "models/props_canal/rock_riverbed01d.mdl",
    "models/props_canal/rock_riverbed01c.mdl",
    "models/props_canal/rock_riverbed01b.mdl",
    "models/props_canal/rock_riverbed01a.mdl",
    "models/props_foliage/forestrock_cluster01.mdl",
    "models/props_wasteland/rockcliff01f.mdl",
    "models/props_wasteland/rockcliff01k.mdl",
    "models/props_foliage/rock_coast02h.mdl",
    "models/props_foliage/forestrock_cluster02.mdl",
}

-- Фоллбэк, если вдруг список пуст
ENT.Model = "models/props_canal/rock_riverbed01d.mdl"

local ROCK_HP = 1000


function ENT:Initialize()
    if not SERVER then return end

    -- Выбор случайной модели
    local mdl = self.Model
    if istable(self.Models) and #self.Models > 0 then
        mdl = self.Models[math.random(#self.Models)]
    end
    if not mdl or mdl == "" then
        mdl = "models/props_canal/rock_riverbed01d.mdl"
    end

    self:SetModel(mdl)
    -- Запоминаем, какая модель выпала (удобно для дебага/дропа)
    self.ChosenModel = mdl

    local mins, maxs = self:OBBMins(), self:OBBMaxs()
    if not mins or not maxs or (maxs - mins):LengthSqr() < 1 then
        mins = Vector(-30, -30, 0)
        maxs = Vector( 30,  30, 40)
    end
    -- self:SetCollisionBounds(mins, maxs)

    self:SetHealth(ROCK_HP)
    self:SetMaxHealth(ROCK_HP)

    self:PhysicsInit(SOLID_VPHYSICS)
    self:SetSolid(SOLID_VPHYSICS)
    self:SetMoveType(MOVETYPE_NONE)
    -- self:SetSolid(SOLID_BBOX)
    self:SetCollisionGroup(COLLISION_GROUP_NPC)
    self:DrawShadow(true)

    self._alive = true
    self._gemDamageProgress = 0

    -- One rock in four is replaced by a collectible random gem.
    if math.random(1, 100) <= 25 then
        local pickup = ents.Create("book_dota_gem_pickup")
        if IsValid(pickup) then
            pickup:SetPos(self:GetPos() + Vector(0, 0, 18))
            pickup:SetAngles(Angle(0, math.random(0, 359), 0))
            pickup.GemColor = ({ "red", "blue", "green", "yellow" })[math.random(4)]
            pickup.GemRarity = "common"
            pickup:Spawn()
            pickup:Activate()
            self:Remove()
            return
        end
    end
end

function ENT:OnTakeDamage(dmi)
    if not self._alive then return 0 end

    local dmg = math.max(dmi:GetDamage() or 0, 0)
    if dmg <= 0 then return 0 end

    -- Every 80 points of player damage grants one Common gem.
    local attacker = dmi:GetAttacker()
    if IsValid(attacker) and attacker:IsPlayer() then
        self._gemDamageProgress = (self._gemDamageProgress or 0) + dmg
        while self._gemDamageProgress >= 80 do
            self._gemDamageProgress = self._gemDamageProgress - 80
            local colors = { "red", "blue", "green", "yellow" }
            local color = colors[math.random(#colors)]
            if LOTB_GEMS and LOTB_GEMS.GiveGem then
                LOTB_GEMS.GiveGem(attacker, color, "common")
            end
        end
    end

    local newHp = self:Health() - dmg
    if newHp <= 0 then
        self:SetHealth(0)
        self:_Destruct()
        return dmg
    end

    self:SetHealth(newHp)
    return dmg
end

function ENT:_Destruct()
    if not self._alive then return end
    self._alive = false

    local ed = EffectData()
    ed:SetOrigin(self:WorldSpaceCenter())
    ed:SetNormal(Vector(0, 0, 1))
    ed:SetMagnitude(3)
    ed:SetScale(1)
    util.Effect("Sparks", ed, true, true)

    self:EmitSound("physics/concrete/concrete_block_break1.wav",
        75, math.random(95, 105))

    -- Drop 1-5 collectible Common gems at the destroyed rock's position.
    local colors = { "red", "blue", "green", "yellow" }
    local origin = self:WorldSpaceCenter()
    for i = 1, math.random(1, 5) do
        local pickup = ents.Create("book_dota_gem_pickup")
        if IsValid(pickup) then
            pickup:SetPos(origin + VectorRand() * 18 + Vector(0, 0, 12))
            pickup:SetAngles(Angle(0, math.random(0, 359), 0))
            pickup.GemColor = colors[math.random(#colors)]
            pickup.GemRarity = "common"
            pickup:Spawn()
            pickup:Activate()
        end
    end

    self:Remove()
end

function ENT:Use() end
function ENT:Think() end