BOOK_DOTA = BOOK_DOTA or {}

-- Роли
BOOK_DOTA.ROLES = {
    carry    = { name = "Carry",    color = Color(255, 80, 80),  desc = "Damage dealer. Chases and destroys enemy. Slightly increased health, increased armor and speed values, low mana value. Relies on Artifacts and Combat Spells." },
    mid      = { name = "Caster",      color = Color(80, 160, 255), desc = "Spell Damage dealer. Roams and fights. Slightly increased health, armor and speed values, high mana value. Relies only on magic, since they are unable to use Artifacts." },
    support  = { name = "Support",  color = Color(80, 255, 120), desc = "Protects allies, buys utility items. Low wealth. Mediocre overall stats but highest mana value. Able to use every item, but mostly relies on spells." },
    hardlane = { name = "Frontlaner", color = Color(255, 200, 80), desc = "Durable frontlaner. Initiates fights and takes hits to save allies. High health and armor values, but lowest speed and pretty low mana value. Relies on Artifacts, Combat, Support spells." },
}
-- =========================================================
-- ПЛЕЕРМОДЕЛИ ПО КОМАНДЕ И РОЛИ
-- Замени пути на свои модели из воркшопа/аддона
-- =========================================================
BOOK_DOTA.ROLE_MODELS = {
    -- Attackers (team 2)
    [2] = {
        carry    = "models/player/leet.mdl",
        mid      = "models/player/arctic.mdl",
        support  = "models/player/phoenix.mdl",
        hardlane = "models/player/guerilla.mdl",
    },
    -- Defenders (team 3)
    [3] = {
        carry    = "models/player/gasmask.mdl",
        mid      = "models/player/urban.mdl",
        support  = "models/player/swat.mdl",
        hardlane = "models/player/riot.mdl",
    },
}

function BOOK_DOTA.GetRoleModel(team, role)
    local teamModels = BOOK_DOTA.ROLE_MODELS[team]
    if not teamModels then return nil end
    return teamModels[role]
end

-- Базовое золото по роли
BOOK_DOTA.ROLE_GOLD = {
    carry    = 50,
    mid      = 50,
    support  = 0,
    hardlane = 25,
}

-- Какие подкатегории SWEP можно покупать по роли
-- (имена должны совпадать с SWEP.SubCategory)
BOOK_DOTA.ROLE_SHOP = {
    carry    = { ["Artifacts"] = true, ["Combat"] = true, ["Agility"] = true, ["Special"] = true  },
    mid      = { ["Combat"] = true, ["Agility"] = true,  ["Support"] = true, ["Summoning"] = true, ["Special"] = true, ["Ranged"] = true },
    support  = { ["Artifacts"] = true,["Combat"] = true, ["Agility"] = true, ["Support"] = true, ["Summoning"] = true, ["Special"] = true, ["Ranged"] = true },
    hardlane = { ["Artifacts"] = true, ["Combat"] = true, ["Support"] = true, ["Special"] = true  },
}

-- Слоты команд: сколько каждой роли доступно в команде
-- при 5 игроках: 1 carry, 1 mid, 2 support, 1 hardlane
BOOK_DOTA.ROLE_SLOTS_BASE = {
    carry    = 1,
    mid      = 1,
    support  = 2,
    hardlane = 1,
}

-- Роли, которые масштабируются с онлайном
-- порядок: сначала hardlane, потом mid, потом carry
BOOK_DOTA.ROLE_SCALING_ORDER = { "hardlane", "mid", "carry" }

-- Сколько ролей всего доступно на команду при данном онлайне
-- (округление вниз)
function BOOK_DOTA.GetRoleSlots(playerCount)
    local slots = table.Copy(BOOK_DOTA.ROLE_SLOTS_BASE)
    local perTeam = math.max(5, math.floor(playerCount / 2))

    -- База уже покрывает 5
    local extra = perTeam - 5
    if extra <= 0 then return slots end

    -- Раскидываем extra по порядку scaling
    for i = 1, extra do
        local role = BOOK_DOTA.ROLE_SCALING_ORDER[((i - 1) % #BOOK_DOTA.ROLE_SCALING_ORDER) + 1]
        slots[role] = (slots[role] or 0) + 1
    end

    return slots
end

-- =========================================================
-- ХАРАКТЕРИСТИКИ РОЛЕЙ
-- =========================================================
BOOK_DOTA.ROLE_STATS = {
    carry = {
        health      = 150,
        armor       = 75,
        maxArmor    = 150,
        manaAmmo    = 36,       -- сколько патронов book_mana выдать
        speed       = 0.5,      -- множитель скорости (1.0 = стандарт)
    },
    mid = {
        health      = 150,
        armor       = 50,
        maxArmor    = 100,
        manaAmmo    = 72,
        speed       = 0.495,
    },
    support = {
        health      = 125,
        armor       = 25,
        maxArmor    = 50,
        manaAmmo    = 96,
        speed       = 0.49,
    },
    hardlane = {
        health      = 200,
        armor       = 100,
        maxArmor    = 200,
        manaAmmo    = 48,
        speed       = 0.48,
    },
}

function BOOK_DOTA.GetRoleStats(role)
    return BOOK_DOTA.ROLE_STATS[role] or BOOK_DOTA.ROLE_STATS.carry
end