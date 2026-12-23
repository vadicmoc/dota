-- =========================================================
-- PROSPECTOR PICKAXE: passive gem rewards
-- =========================================================
BOOK_DOTA = BOOK_DOTA or {}

local PICKAXE_CLASS = "weapon_book_pickaxe"
local GEM_COLORS = { "red", "blue", "green", "yellow" }

local function HasPickaxe(ply)
    return IsValid(ply)
        and ply:IsPlayer()
        and ply:HasWeapon(PICKAXE_CLASS)
end

local function GivePickaxeGem(ply, rarity)
    if not HasPickaxe(ply) then return false end
    if not LOTB_GEMS or not LOTB_GEMS.GiveGem then return false end

    local color = GEM_COLORS[math.random(#GEM_COLORS)]
    local success = LOTB_GEMS.GiveGem(ply, color, rarity)
    if success then
        ply:EmitSound("items/ammo_pickup.wav", 65, 115)
    end
    return success
end

-- Called directly by book_dota_creep_base:Die().
-- Creep kills grant a Common gem with a 20% chance.
function BOOK_DOTA.TryPickaxeCreepReward(ply)
    if not HasPickaxe(ply) then return false end
    if math.random(1, 100) > 20 then return false end

    return GivePickaxeGem(ply, "common")
end

-- Player kills: 50% chance, with Common or Uncommon rarity.
hook.Add("PlayerDeath", "BookDota_PickaxePlayerKillGem", function(victim, inflictor, attacker)
    if not IsValid(victim) or not IsValid(attacker) or not attacker:IsPlayer() then return end
    if attacker == victim or not HasPickaxe(attacker) then return end

    local state = BOOK_DOTA and BOOK_DOTA.State
    if state and state.phase and state.phase ~= "battle" then return end

    local killerTeam = attacker:Team()
    local victimTeam = victim:Team()
    if (killerTeam == 2 or killerTeam == 3)
        and (victimTeam == 2 or victimTeam == 3)
        and killerTeam == victimTeam then
        return
    end

    if math.random(1, 100) > 50 then return end

    local rarity = math.random(1, 2) == 1 and "common" or "uncommon"
    GivePickaxeGem(attacker, rarity)
end)



-- =========================================================
-- PROSPECTOR PICKAXE: gem abilities
-- =========================================================

local ORBIT_DAMAGE = {
    common = 12,
    uncommon = 18,
    rare = 27,
    epic = 40,
    legendary = 58,
}

local FEAST_REWARDS = {
    common    = { health = 8,  armor = 5,  gold = 12 },
    uncommon  = { health = 12, armor = 8,  gold = 20 },
    rare      = { health = 20, armor = 12, gold = 32 },
    epic      = { health = 30, armor = 18, gold = 50 },
    legendary = { health = 45, armor = 25, gold = 75 },
}

local GEM_MODEL = "models/props_junk/rock001a.mdl"
local ORBIT_DURATION = 12
local ORBIT_RADIUS = 42
local ORBIT_HEIGHT = 56
local ORBIT_SPEED = 3.8

local function GetPickaxeGems(ply, wep)
    if not LOTB_GEMS or not LOTB_GEMS.GetWeaponGems then return {} end
    return LOTB_GEMS.GetWeaponGems(ply, wep)
end

local function IsOrbitTarget(owner, target)
    if not IsValid(owner) or not IsValid(target) or target == owner then return false end
    if target:IsPlayer() then
        return target:Alive() and target:Team() ~= owner:Team()
    end
    if target:IsNPC() or target:IsNextBot() then return true end

    local class = target:GetClass()
    if string.StartWith(class, "book_dota_creep_") then
        if target.TeamIdAssign == nil or target.TeamIdAssign == 0 then return true end
        return target.TeamIdAssign ~= owner:Team()
    end
    if target.TeamIdAssign ~= nil then
        return target.TeamIdAssign == 0 or target.TeamIdAssign ~= owner:Team()
    end
    return false
end

local function SpawnOrbitGem(owner, wep, gem, index, total, castID)
    local def = LOTB_GEMS and LOTB_GEMS.Colors and LOTB_GEMS.Colors[gem.color]
    local rarity = FEAST_REWARDS[gem.rarity] and gem.rarity or "common"
    local damage = ORBIT_DAMAGE[rarity] or ORBIT_DAMAGE.common
    local tint = def and def.color or Color(235, 65, 65)

    local orb = ents.Create("prop_dynamic")
    if not IsValid(orb) then return end
    orb:SetModel(GEM_MODEL)
    orb:SetModelScale(0.28, 0)
    orb:SetMaterial("models/shiny")
    orb:SetColor(tint)
    orb:SetRenderMode(RENDERMODE_TRANSCOLOR)
    orb:SetCollisionGroup(COLLISION_GROUP_IN_VEHICLE)
    orb:SetSolid(SOLID_NONE)
    orb:SetMoveType(MOVETYPE_NONE)
    orb:SetOwner(owner)
    orb:Spawn()
    orb:Activate()

    -- Short colored trail follows each orbiting gem.
    util.SpriteTrail(
        orb,
        0,
        tint,
        false,
        9,
        0,
        0.35,
        1 / 8,
        "trails/laser"
    )

    local timerName = "BookDota_PickaxeOrbit_" .. owner:EntIndex() .. "_" .. castID .. "_" .. index
    local started = CurTime()
    timer.Create(timerName, 0.025, 0, function()
        if not IsValid(orb) or not IsValid(owner) or not owner:Alive()
            or not IsValid(wep) or wep:GetOwner() ~= owner
            or CurTime() - started >= ORBIT_DURATION then
            timer.Remove(timerName)
            if IsValid(orb) then orb:Remove() end
            return
        end

        local elapsed = CurTime() - started
        local angle = elapsed * ORBIT_SPEED + ((index - 1) / math.max(total, 1)) * math.pi * 2
        local center = owner:GetPos() + Vector(0, 0, ORBIT_HEIGHT)
        local pos = center + Vector(math.cos(angle) * ORBIT_RADIUS, math.sin(angle) * ORBIT_RADIUS, math.sin(angle * 1.7) * 9)
        orb:SetPos(pos)
        orb:SetAngles(Angle(0, math.deg(angle), math.deg(angle * 1.5)))

        for _, target in ipairs(ents.FindInSphere(pos, 28)) do
            if IsOrbitTarget(owner, target) then
                local dmg = DamageInfo()
                dmg:SetDamage(damage)
                dmg:SetDamageType(DMG_CLUB)
                BOOK_DOTA.SetDamageType(dmg, BOOK_DOTA.DAMAGE_TYPES.MAGICAL)
                dmg:SetAttacker(owner)
                dmg:SetInflictor(IsValid(wep) and wep or owner)
                dmg:SetDamagePosition(pos)
                dmg:SetDamageForce((target:WorldSpaceCenter() - pos):GetNormalized() * 350)
                target:TakeDamageInfo(dmg)

                target:EmitSound("physics/glass/glass_impact_bullet4.wav", 65, 125)
                local effect = EffectData()
                effect:SetOrigin(pos)
                effect:SetScale(0.45)
                util.Effect("cball_bounce", effect, true, true)

                timer.Remove(timerName)
                if IsValid(orb) then orb:Remove() end
                return
            end
        end
    end)
end

function BOOK_DOTA.PickaxeCastOrbit(wep)
    if not IsValid(wep) then return false end
    local ply = wep:GetOwner()
    if not IsValid(ply) or not ply:IsPlayer() or not ply:Alive() then return false end

    local gems = GetPickaxeGems(ply, wep)
    if #gems == 0 then
        ply:EmitSound("buttons/button10.wav", 60, 90)
        return false
    end

    wep._PickaxeOrbitCastID = (wep._PickaxeOrbitCastID or 0) + 1
    local castID = wep._PickaxeOrbitCastID
    wep:SetNextSecondaryFire(CurTime() + 20)
    ply:EmitSound("items/ammo_pickup.wav", 75, 135)

    local count = #gems
    for i, gem in ipairs(gems) do
        SpawnOrbitGem(ply, wep, gem, i, count, castID)
    end
    return true
end

function BOOK_DOTA.PickaxeConsumeGems(wep)
    if not IsValid(wep) then return false end
    local ply = wep:GetOwner()
    if not IsValid(ply) or not ply:IsPlayer() or not ply:Alive() then return false end

    local gems = GetPickaxeGems(ply, wep)
    if #gems ~= 3 then
        ply:ChatPrint("The pickaxe needs three socketed gems.")
        ply:EmitSound("buttons/button10.wav", 60, 90)
        return false
    end

    local consumed = LOTB_GEMS.ConsumeWeaponGems(ply, wep)
    if #consumed ~= 3 then return false end

    local totalHealth, totalArmor, totalGold = 0, 0, 0
    for _, gem in ipairs(consumed) do
        local reward = FEAST_REWARDS[gem.rarity] or FEAST_REWARDS.common
        totalHealth = totalHealth + reward.health
        totalArmor = totalArmor + reward.armor
        totalGold = totalGold + reward.gold
    end

    local maxHealth = math.max(ply:GetMaxHealth(), 1)
    ply:SetHealth(math.min(maxHealth, ply:Health() + totalHealth))

    local state = BOOK_DOTA.State
    local data = state and state.players and state.players[ply:SteamID64()]
    if data then
        -- GetMaxArmor() already contains the role base plus equipment bonuses.
        -- Do not prefer ROLE_STATS.maxArmor here: that would discard item bonuses.
        local maxArmor = ply.GetMaxArmor and tonumber(ply:GetMaxArmor()) or nil
        if not maxArmor or maxArmor <= 0 then
            local roleStats = data.role and BOOK_DOTA.GetRoleStats and BOOK_DOTA.GetRoleStats(data.role)
            maxArmor = (roleStats and tonumber(roleStats.maxArmor)) or 100
        end

        if maxArmor > 0 then
            ply:SetArmor(math.min(maxArmor, ply:Armor() + totalArmor))
        end

        BOOK_DOTA:AddPlayerGold(ply, totalGold)
        if BOOK_DOTA.NotifyGoldGain then BOOK_DOTA:NotifyGoldGain(ply, totalGold) end
        if BOOK_DOTA.SyncStateToAll then BOOK_DOTA:SyncStateToAll() end
        if BOOK_DOTA.SyncScoreboard then BOOK_DOTA:SyncScoreboard() end
    end

    ply:EmitSound("dota/ui_coins_big.ogg", 80, 110)
    ply:EmitSound("items/smallmedkit1.wav", 75, 105)
    ply:ChatPrint(string.format("Pickaxe consumed %d gems: +%d health, +%d armor, +%d gold.",
        #consumed, totalHealth, totalArmor, totalGold))
    return true
end
