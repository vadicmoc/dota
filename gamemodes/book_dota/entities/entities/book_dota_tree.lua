AddCSLuaFile()

ENT.Type      = "anim"
ENT.Base      = "base_gmodentity"
ENT.PrintName = "Tree"
ENT.Category  = "Book Dota"
ENT.Spawnable = false
ENT.AdminOnly = true
ENT.Model     = "models/props_foliage/urban_tree_01.mdl"  -- фолбэк

local TREE_HP = 150

-- Список моделей, из которых выбирается случайная при спавне.
local TREE_MODELS = {
    "models/props_foliage/tree_dead01.mdl",
    "models/props_foliage/tree_dead02.mdl",
    "models/props_foliage/tree_dead03.mdl",
    "models/props_foliage/tree_dead04.mdl",
    "models/props_foliage/tree_dry01.mdl",
    "models/props_foliage/tree_dry02.mdl",
    "models/props_foliage/tree_pine04.mdl",
    "models/props_foliage/tree_pine05.mdl",
    "models/props_foliage/tree_pine06.mdl",
    "models/props_foliage/tree_pine_large.mdl",
    "models/props_foliage/tree_pine_cluster_01.mdl",
    "models/props/de_inferno/tree_large.mdl",
    "models/props/de_inferno/tree_small.mdl",
}


function ENT:Initialize()
    if not SERVER then return end

    local mdl = TREE_MODELS[math.random(#TREE_MODELS)]
    self:SetModel(mdl)

    -- ВАЖНО: SOLID_BBOX берёт дефолтные (крошечные) bounds,
    -- если не задать вручную. Копируем габариты модели.
    local mins, maxs = self:OBBMins(), self:OBBMaxs()
    if not mins or not maxs or (maxs - mins):LengthSqr() < 1 then
        -- fallback на случай, если модель ещё не загрузилась
        mins = Vector(-30, -30, 0)
        maxs = Vector( 30,  30, 130)
    end
  --  self:SetCollisionBounds(mins, maxs)

    self:SetHealth(TREE_HP)
    self:SetMaxHealth(TREE_HP)
        self:PhysicsInit(SOLID_VPHYSICS)
    --    self:SetMoveType(MOVETYPE_VPHYSICS)
        self:SetSolid(SOLID_VPHYSICS)
    self:SetMoveType(MOVETYPE_NONE)
   -- self:SetSolid(SOLID_BBOX)
    self:SetCollisionGroup(COLLISION_GROUP_NPC)
    self:DrawShadow(true)

    self._alive = true
end
function ENT:OnTakeDamage(dmi)
    if not self._alive then return 0 end

    local dmg = math.max(dmi:GetDamage() or 0, 0)
    if dmg <= 0 then return 0 end

    -- Дерево издаёт деревянный звук при попадании.
    if CurTime() >= (self._NextDamageSound or 0) then
        self._NextDamageSound = CurTime() + 0.18
        self:EmitSound("physics/wood/wood_plank_impact_hard" .. math.random(1, 3) .. ".wav", 70, math.random(95, 105), 0.8)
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
    ed:SetMagnitude(2)
    ed:SetScale(1)
    util.Effect("Sparks", ed, true, true)

    self:EmitSound("physics/wood/wood_panel_break1.wav",
        75, math.random(95, 105))

    self:Remove()
end

function ENT:Use() end
function ENT:Think() end