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

    -- 25% chance: this remains a mineable rock, but gets the HL2
    -- Combine portal/energy material to distinguish a Gem Rock visually.
    self.IsGemRock = math.random(1, 100) <= 10
    if self.IsGemRock then
        self:SetMaterial("models/shadertest/shader5")
        self:SetColor(Color(255, 255, 255, 255))
    end
end

function ENT:OnTakeDamage(dmi)
    if not self._alive then return 0 end

    local dmg = math.max(dmi:GetDamage() or 0, 0)
    if dmg <= 0 then return 0 end

    -- Короткий звук каждого попадания (с ограничением частоты).
    if CurTime() >= (self._NextDamageSound or 0) then
        self._NextDamageSound = CurTime() + 0.18
        self:EmitSound("physics/concrete/concrete_impact_hard" .. math.random(1, 3) .. ".wav", 70, math.random(95, 105), 0.8)
    end

    local attacker = dmi:GetAttacker()
    local usingPickaxe = IsValid(attacker)
        and attacker:IsPlayer()
        and IsValid(attacker:GetActiveWeapon())
        and attacker:GetActiveWeapon():GetClass() == "weapon_book_pickaxe"

    -- Pickaxe deals double damage to rocks, accelerating mining and gem farming.
    if usingPickaxe then
        dmg = dmg * 2
    end

    -- Send the post-multiplier damage so the floater matches the actual hit.
    if IsValid(attacker) and attacker:IsPlayer() then
        local shownDamage = math.min(dmg, math.max(self:Health(), 0))
        local dmgInt = math.min(math.floor(shownDamage + 0.5), 65535)
        if dmgInt > 0 then
            net.Start("BookDota_DamageHit")
                net.WriteEntity(self)
                net.WriteEntity(attacker)
                net.WriteUInt(dmgInt, 16)
                net.WriteBool(false)
            net.Send(attacker)
        end
    end

    -- Gem Rocks grant a gem every 125 damage; ordinary rocks do so every 250 damage.
    -- On Gem Rocks, the Pickaxe has a 20% chance to upgrade this gem to Uncommon.
    if IsValid(attacker) and attacker:IsPlayer() then
        local damagePerGem = self.IsGemRock and 125 or 250
        self._gemDamageProgress = (self._gemDamageProgress or 0) + dmg
        while self._gemDamageProgress >= damagePerGem do
            self._gemDamageProgress = self._gemDamageProgress - damagePerGem
            local colors = { "red", "blue", "green", "yellow" }
            local color = colors[math.random(#colors)]
            local rarity = "common"

            if self.IsGemRock and usingPickaxe and math.random(1, 100) <= 20 then
                rarity = "uncommon"
            end

            if LOTB_GEMS and LOTB_GEMS.GiveGem then
                LOTB_GEMS.GiveGem(attacker, color, rarity)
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

    -- Gem Rocks always drop 1-5 Uncommon gems.
    -- Ordinary rocks have only a 1-in-3 chance to produce this drop.
    local shouldDropGems = self.IsGemRock or math.random(1, 3) == 1
    if shouldDropGems then
        local colors = { "red", "blue", "green", "yellow" }
        local origin = self:WorldSpaceCenter()
        for i = 1, math.random(1, 5) do
            local pickup = ents.Create("book_dota_gem_pickup")
            if IsValid(pickup) then
                pickup:SetPos(origin + VectorRand() * 18 + Vector(0, 0, 12))
                pickup:SetAngles(Angle(0, math.random(0, 359), 0))
                pickup.GemColor = colors[math.random(#colors)]
                pickup.GemRarity = "uncommon"
                pickup:Spawn()
                pickup:Activate()
            end
        end
    end

    self:Remove()
end

function ENT:Use() end
function ENT:Think() end