AddCSLuaFile()

ENT.Base        = "book_dota_creep_base"
ENT.PrintName   = "Lane Catapult"
ENT.Spawnable   = false

ENT.CreepClass     = "book_dota_creep_lane_catapult"
ENT.AttackActivity = ACT_GMOD_GESTURE_RANGE_FIRE
ENT.AttackSound    = "npc/combine_gunship/gunship_fire.wav"

ENT.ProjectileClass    = "proj_creep_bolt"
ENT.ProjectileHitSound = "physics/metal/metal_box_impact_bullet1.wav"

ENT.LaneMode = true
ENT.IsSiegeUnit       = true
ENT.BuildingDamageMult = 2.0
ENT.CreatureDamageMult = 0.5

-- =========================================================
-- КАТАПУЛЬТА: свои коллизии и высота парения
--   Модель машины широкая и низкая, поэтому:
--   - бонды — прямоугольник (шире по X, уже по Y, ниже по Z)
--   - CollisionBounds и trace в ManualMove/SnapToGround
--     должны использовать эти же числа
--   - HoverOffset поднимает модель над полом, чтобы
--     колёса не тонули в текстуре
-- =========================================================
ENT.CollisionMins   = Vector(-48, -28, 0)
ENT.CollisionMaxs   = Vector( 48,  28, 40)
ENT.HoverOffset     = 18     -- поднимаем машину над полом
ENT.EyeOffsetZ      = 30     -- для WorldSpaceCenter / атаки