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

