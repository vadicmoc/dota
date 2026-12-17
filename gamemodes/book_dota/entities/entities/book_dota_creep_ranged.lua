AddCSLuaFile()

ENT.Base        = "book_dota_creep_base"
ENT.PrintName   = "Undead Archer"
ENT.Spawnable   = false

ENT.CreepClass     = "book_dota_creep_ranged"
ENT.AttackActivity = ACT_GMOD_GESTURE_RANGE_FIRE
ENT.AttackSound    = "npc/combine_soldier/combine_soldier_fire1.wav"

-- ↓ Всё, что нужно для стрельбы снарядом
ENT.ProjectileClass    = "proj_creep_bolt"
ENT.ProjectileHitSound = "physics/body/body_medium_impact_hard1.wav"