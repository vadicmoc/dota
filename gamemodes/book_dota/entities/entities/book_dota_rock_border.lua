AddCSLuaFile()

ENT.Type      = "anim"
ENT.Base      = "base_gmodentity"
ENT.PrintName = "Rock Border"
ENT.Category  = "Book Dota"
ENT.Spawnable = false
ENT.AdminOnly = true

-- =========================================================
-- ПУЛ МОДЕЛЕЙ (выбирается случайная при спавне)
-- =========================================================
ENT.Models = {
    "models/props_wasteland/rockcliff_cluster02b.mdl",
    "models/props_wasteland/rockcliff_cluster02c.mdl",
    "models/props_wasteland/rockcliff_cluster03a.mdl",
    "models/props_wasteland/rockcliff_cluster03b.mdl",
    "models/props_wasteland/rockcliff_cluster01a.mdl",
    "models/props_wasteland/rockcliff_cluster01b.mdl",
    "models/props_wasteland/rockcliff_cluster02a.mdl",
    "models/props_foliage/rock_coast02e.mdl",
    "models/props_foliage/rock_coast02f.mdl",
}

ENT.Model = "models/props_wasteland/rockcliff_cluster02b.mdl" -- фоллбэк

-- =========================================================
-- НАСТРОЙКИ
-- =========================================================
-- Если true — коллизия берётся из OBB модели (SOLID_VPHYSICS).
-- Если false — коллизия из ENT.CollisionMins/Maxs (SOLID_BBOX).
ENT.UsePhysicsCollision = true

-- Используются только если UsePhysicsCollision = false
ENT.CollisionMins = Vector(-48, -48, 0)
ENT.CollisionMaxs = Vector( 48,  48, 96)

-- Масштаб модели (1 = оригинал). Для границ обычно 1.
ENT.ModelScale = 1



-- =========================================================
-- ИНИЦИАЛИЗАЦИЯ
-- =========================================================
function ENT:Initialize()
    if not SERVER then return end

    -- Выбор случайной модели
    local mdl = self.Model
    if istable(self.Models) and #self.Models > 0 then
        mdl = self.Models[math.random(#self.Models)]
    end
    if not mdl or mdl == "" then
        mdl = "models/props_wasteland/rockcliff_cluster02b.mdl"
    end

    self:SetModel(mdl)
    self.ChosenModel = mdl

    if (self.ModelScale or 1) ~= 1 then
        self:SetModelScale(self.ModelScale, 0)
    end

    -- Коллизия
    if self.UsePhysicsCollision then
        self:PhysicsInit(SOLID_VPHYSICS)
        self:SetSolid(SOLID_VPHYSICS)
    else
        self:SetCollisionBounds(self.CollisionMins, self.CollisionMaxs)
        self:SetSolid(SOLID_BBOX)
    end

    self:SetMoveType(MOVETYPE_NONE)
    self:SetCollisionGroup(COLLISION_GROUP_NPC)
    self:DrawShadow(true)

    -- Неразрушаемость: огромный HP + флаг
    self:SetHealth(999999)
    self:SetMaxHealth(999999)
    self._invulnerable = true

    -- Опциональная подсветка цветом команды

end

-- =========================================================
-- УРОН: блокируем полностью
-- =========================================================
function ENT:OnTakeDamage(dmi)
    -- Неразрушаемое: урон игнорируется, HP не меняется
    return 0
end

-- =========================================================
-- ПРОЧИЙ API
-- =========================================================
function ENT:Use() end

-- На всякий случай: запрет на разрушение физ-движком
function ENT:PhysicsCollide() end

function ENT:OnRemove()
    -- Если использовалась физика — можно оставить как есть,
    -- движок сам уберёт физ-объект при Remove().
end