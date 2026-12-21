BOOK_DOTA = BOOK_DOTA or {}

-- =========================================================
-- ТИПЫ УРОНА
-- Если тип не задан явно, урон считается физическим.
-- Защита, сопротивления и расчёт итогового урона не затрагиваются.
-- =========================================================
BOOK_DOTA.DAMAGE_TYPES = {
    PHYSICAL = 1,
    MAGICAL  = 2,
    PURE     = 3,
}

-- Старшие биты DamageCustom оставлены под служебные метки.
-- Младшие два бита хранят тип урона.
BOOK_DOTA.DAMAGE_CUSTOM_FLAGS = {
    SOULBURN         = 256,
    REFLECT          = 512,
    CLEAVE           = 1024,
    MAGIC_PROC       = 2048,
}

local DAMAGE_TYPE_MASK = 3

function BOOK_DOTA.SetDamageType(dmgInfo, damageType)
    if not dmgInfo or not damageType
        or damageType < BOOK_DOTA.DAMAGE_TYPES.PHYSICAL
        or damageType > BOOK_DOTA.DAMAGE_TYPES.PURE then
        return false
    end

    local custom = dmgInfo:GetDamageCustom() or 0
    local flags = bit.band(custom, bit.bnot(DAMAGE_TYPE_MASK))
    dmgInfo:SetDamageCustom(bit.bor(flags, damageType))
    return true
end

function BOOK_DOTA.GetDamageType(dmgInfo)
    if not dmgInfo then return BOOK_DOTA.DAMAGE_TYPES.PHYSICAL end

    local damageType = bit.band(dmgInfo:GetDamageCustom() or 0, DAMAGE_TYPE_MASK)
    if damageType < BOOK_DOTA.DAMAGE_TYPES.PHYSICAL
        or damageType > BOOK_DOTA.DAMAGE_TYPES.PURE then
        return BOOK_DOTA.DAMAGE_TYPES.PHYSICAL
    end

    return damageType
end

function BOOK_DOTA.AddDamageFlag(dmgInfo, flag)
    if not dmgInfo or not flag then return false end

    local custom = dmgInfo:GetDamageCustom() or 0
    dmgInfo:SetDamageCustom(bit.bor(custom, flag))
    return true
end

function BOOK_DOTA.HasDamageFlag(dmgInfo, flag)
    if not dmgInfo or not flag then return false end
    return bit.band(dmgInfo:GetDamageCustom() or 0, flag) ~= 0
end

BOOK_DOTA.CUSTOM_PRICES = {
    ["weapon_book_clarity"] = 50,
	 ["weapon_book_ward"] = 125,
	["weapon_book_flask"] = 50,
    ["weapon_book_mantle"] = 200,
	["weapon_book_warbanner"] = 450,
	["weapon_book_blademaster"] = 350,
	["weapon_book_bone_wings"] = 250,
	["weapon_book_ipecac"] = 350,
	["weapon_book_masher"] = 350,
	["weapon_book_mawofthedamned"] = 450,
	["weapon_book_duel"] = 250,
	["weapon_book_vitality_dilutor"] = 100,
	["weapon_book_transfusor"] = 50,
	["weapon_book_snowgrave"] = 275,
	["weapon_book_spear"] = 350,
	["weapon_book_shovel"] = 200,
	["weapon_book_nextgen"] = 250,
	["weapon_book_grave_shambler"] = 200,
	["weapon_book_buster"] = 250,
	["weapon_book_bunnyhop"] = 350,
	["weapon_book_bone_lord"] = 300,
	["weapon_book_bloodthirst"] = 350,
	["weapon_book_binge"] = 350,
	["weapon_book_blackhole"] = 350,
	["weapon_book_smoke"] = 75,
	["weapon_book_firestaff"] = 300,
	["weapon_book_sling"] = 275,
	["weapon_book_repairkit"] = 250,
["weapon_book_helix"] = 350,
["weapon_book_reaperscythe"] = 350,
["weapon_book_arcane_blade"] = 250,
}

-- =========================================================
-- РЕЖИМЫ ИГРЫ
-- =========================================================
BOOK_DOTA.GAME_MODE = 1

BOOK_DOTA.GAME_MODES = {
    [1] = { 
        name = "Default", 
        desc = "Standard LOTB:DOTA experience." 
    },
    [2] = { 
        name = "Third Person", 
        desc = "All players play in third-person view." 
    },
    [3] = { 
        name = "Rich Mode", 
        desc = "Everyone starts with 5x starting gold." 
    },
	[4] = {
    name = "Defense",
    desc = "Pure PvE. Survive endless waves of Dire creeps attacking your fountain.",
    },
    [5] = {
        name = "Shared Gold",
        desc = "Each team shares one gold pool. Starting gold and passive income scale with team size.",
    },
}

function BOOK_DOTA.GetCreepScalingMult(classname)
    local cfg = BOOK_DOTA.GetCreepCfg(classname)
    if not cfg then return 1, 1 end

    local phase = BOOK_DOTA.State and BOOK_DOTA.State.phase
    if phase ~= "battle" then return 1, 1 end

    local matchStart = GetGlobalFloat("bookdota_match_start", 0)
    if matchStart <= 0 then return 1, 1 end

    local elapsed = math.max(0, CurTime() - matchStart)
    local mins    = math.floor(elapsed / 60)

    local hpPerMin  = cfg.hp_scale_per_minute  or 0.07
    local dmgPerMin = cfg.dmg_scale_per_minute or 0.07

    local cap = (BOOK_DOTA.CREEP_SCALING and BOOK_DOTA.CREEP_SCALING.MAX_MULT) or 4.0

    local hpMult  = math.min(1 + hpPerMin  * mins, cap)
    local dmgMult = math.min(1 + dmgPerMin * mins, cap)

    return hpMult, dmgMult
end

function BOOK_DOTA.GetCreepMaxHP(classname)
    local cfg = BOOK_DOTA.GetCreepCfg(classname)
    if not cfg or not cfg.health then return 0 end
    local hpMult = BOOK_DOTA.GetCreepScalingMult(classname)
    return math.max(math.floor(cfg.health * hpMult), 1)
end

function BOOK_DOTA.GetCreepDamage(classname)
    local cfg = BOOK_DOTA.GetCreepCfg(classname)
    if not cfg or not cfg.damage then return 0 end
    local _, dmgMult = BOOK_DOTA.GetCreepScalingMult(classname)
    return math.max(math.floor(cfg.damage * dmgMult), 1)
end
-- =========================================================
-- DEFENSE MODE (PvE)
-- =========================================================
BOOK_DOTA.DEFENSE = {
    PREP_TIME          = 60,
    WAVE_INTERVAL      = 60,
    FIRST_WAVE_DELAY   = 15,
    WAVES_PER_LANE     = true,

    -- NEW: боссы / минибоссы
    MINIBOSS_EVERY     = 5,    -- каждая 5-я волна
    BOSS_EVERY         = 10,   -- каждая 10-я волна
    -- (на волнах, кратных BOSS_EVERY, минибосс НЕ спавнится)
}
-- =========================================================
-- РУНЫ
-- =========================================================
BOOK_DOTA.Runes = {
    LIFETIME = 90, -- сек до автоудаления, если никто не подобрал
    TYPES = {
        haste  = { id = "haste",  name = "Haste",         color = Color(255, 60, 60),  duration = 20 },
        regen  = { id = "regen",  name = "Regeneration",  color = Color(60, 255, 100),  duration = 10 },
        arcane = { id = "arcane", name = "Arcane",        color = Color(255, 36, 255), duration = 0  },
        dd     = { id = "dd",     name = "Double Damage", color = Color(120, 220, 255),   duration = 20 },
        bounty = { id = "bounty", name = "Bounty",        color = Color(255, 160, 15),  duration = 0  },
        invis  = { id = "invis",  name = "Invisibility",  color = Color(150, 50, 150), duration = 15 },
		illusion = { id = "illusion", name = "Illusion", color = Color(248, 255, 15), duration = 0, illusionCount = 2, illusionLife = 10, invulnTime = 0.15 },
    },
}

BOOK_DOTA.RuneTypeList = { "haste", "regen", "arcane", "dd", "bounty", "invis", "illusion" }

-- НЕЙТРАЛЬНЫЕ КРИПЫ
BOOK_DOTA.CREEP_HIT_SOUNDS = {
    melee = {
        "dota/Physics_damage_player_melee01.ogg",
        "dota/Physics_damage_player_melee02.ogg",
        "dota/Physics_damage_player_melee03.ogg",
        "dota/Physics_damage_player_melee04.ogg",
    },
    projectile = {
        "dota/Physics_damage_player_projectile01.ogg",
        "dota/Physics_damage_player_projectile02.ogg",
        "dota/Physics_damage_player_projectile03.ogg",
        "dota/Physics_damage_player_projectile04.ogg",
    }
}
BOOK_DOTA.CREEPS = {
    ["book_dota_creep_melee"] = {
        -- =========================================================
        -- ОБЩИЕ ДАННЫЕ (не зависят от режима)
        -- =========================================================
        name        = "Skeleton Shambler",
        model       = "models/player/skeleton.mdl",
        exp         = 57,
        waveCount   = 3,
        neutralDropChance = 0.04,

        -- =========================================================
        -- ОБЫЧНЫЙ РЕЖИМ (PvP)
        -- =========================================================
        health      = 97,
        damage      = 13,
        attackRange = 80,
        attackInterval = 1.2,
        speed       = 120,
        detectRange = 300,
        bounty      = 12,
        hp_scale_per_minute  = 0.06,
        dmg_scale_per_minute = 0.06,

        -- =========================================================
        -- DEFENSE-РЕЖИМ (PvE)
        -- =========================================================
        defense = {
            health      = 97,
            damage      = 13,
            attackRange = 80,
            attackInterval = 1.2,
            speed       = 120,
            detectRange = 300,
            bounty      = 12,
            hp_scale_per_minute  = 0.07,
            dmg_scale_per_minute = 0.07,

            WAVE_BASE_COUNT   = 4,
            WAVE_GROWTH_EVERY = 3,
            WAVE_MAX_COUNT    = 16,
        },
    },

    ["book_dota_creep_ranged"] = {
        name        = "Shambling Revenant",
        model       = "models/player/zombie_fast.mdl",
        exp         = 69,
        waveCount   = 3,
        neutralDropChance = 0.04,

        health      = 74,
        damage      = 19,
        attackRange = 450,
        attackInterval = 1.5,
        speed       = 100,
        detectRange = 300,
        bounty      = 16,
        hp_scale_per_minute  = 0.07,
        dmg_scale_per_minute = 0.07,

        defense = {
            health      = 74,
            damage      = 19,
            attackRange = 450,
            attackInterval = 1.5,
            speed       = 100,
            detectRange = 300,
            bounty      = 16,
            hp_scale_per_minute  = 0.07,
            dmg_scale_per_minute = 0.07,

            WAVE_BASE_COUNT   = 1,
            WAVE_GROWTH_EVERY = 4,
            WAVE_MAX_COUNT    = 16,
        },
    },
    -- =========================================================
    -- DEFENSE: МИНИБОСС (каждая 5-я волна, кроме 10-х)
    -- =========================================================
    ["book_dota_creep_miniboss"] = {
        name        = "Mini-Boss (placeholder)",
        model       = "models/player/zombie_classic.mdl",
        exp         = 500,
        solo        = true,
        neutralDropChance = 1.0,

        health      = 1000,
        damage      = 25,
        attackRange = 120,
        attackInterval = 1.4,
        speed       = 90,
        detectRange = 600,
        bounty      = 100,
        hp_scale_per_minute  = 0.10,
        dmg_scale_per_minute = 0.08,

        defense = {
            health      = 1000,
            damage      = 25,
            attackRange = 120,
            attackInterval = 1.4,
            speed       = 90,
            detectRange = 600,
            bounty      = 100,
            hp_scale_per_minute  = 0.06,
            dmg_scale_per_minute = 0.06,

            WAVE_BASE_COUNT   = 1,
            WAVE_GROWTH_EVERY = 99,
            WAVE_MAX_COUNT    = 1,
        },
    },

    -- =========================================================
    -- DEFENSE: БОСС (каждая 10-я волна)
    -- =========================================================
    ["book_dota_creep_boss"] = {
        name        = "Boss (placeholder)",
        model       = "models/player/zombie_classic.mdl",
        exp         = 1500,
        solo        = true,
        neutralDropChance = 1.0,

        health      = 2000,
        damage      = 45,
        attackRange = 160,
        attackInterval = 1.6,
        speed       = 80,
        detectRange = 800,
        bounty      = 250,
        hp_scale_per_minute  = 0.08,
        dmg_scale_per_minute = 0.06,

        defense = {
            health      = 2000,
            damage      = 45,
            attackRange = 160,
            attackInterval = 1.6,
            speed       = 80,
            detectRange = 800,
            bounty      = 250,
            hp_scale_per_minute  = 0.06,
            dmg_scale_per_minute = 0.06,

            WAVE_BASE_COUNT   = 1,
            WAVE_GROWTH_EVERY = 99,
            WAVE_MAX_COUNT    = 1,
        },
    },
    ["book_dota_creep_roshan"] = {
        name        = "Roshan",
        model       = "models/player/zombie_classic.mdl",
        exp         = 500,
        solo        = true,
        neutralDropChance = 0.0,

        health      = 1250,
        damage      = 20,
        attackRange = 320,
        attackInterval = 1.8,
        speed       = 250,
        detectRange = 350,
        bounty      = 150,
        hp_scale_per_minute  = 0.03,
        dmg_scale_per_minute = 0.03,

        defense = {
            health      = 1250,
            damage      = 20,
            attackRange = 320,
            attackInterval = 1.8,
            speed       = 250,
            detectRange = 350,
            bounty      = 150,
            hp_scale_per_minute  = 0.03,
            dmg_scale_per_minute = 0.03,

            WAVE_BASE_COUNT   = 1,
            WAVE_GROWTH_EVERY = 99,
            WAVE_MAX_COUNT    = 1,
        },
    },

    ["book_dota_creep_lane_melee"] = {
        name        = "Lane Skeleton",
        model       = "models/player/skeleton.mdl",
        exp         = 57,
        waveCount   = 3,
        neutralDropChance = 0.0,

        health      = 125,
        damage      = 12,
        attackRange = 80,
        attackInterval = 1.1,
        speed       = 100,
        detectRange = 300,
        bounty      = 15,
        hp_scale_per_minute  = 0.06,
        dmg_scale_per_minute = 0.06,

        defense = {
            health      = 125,
            damage      = 12,
            attackRange = 80,
            attackInterval = 1.1,
            speed       = 100,
            detectRange = 300,
            bounty      = 13,
            hp_scale_per_minute  = 0.06,
            dmg_scale_per_minute = 0.06,

            WAVE_BASE_COUNT   = 4,
            WAVE_GROWTH_EVERY = 3,
            WAVE_MAX_COUNT    = 16,
        },
    },

    ["book_dota_creep_lane_ranged"] = {
        name        = "Lane Archer",
        model       = "models/player/zombie_fast.mdl",
        exp         = 69,
        waveCount   = 1,
        neutralDropChance = 0.0,

        health      = 75,
        damage      = 24,
        attackRange = 450,
        attackInterval = 1.4,
        speed       = 98,
        detectRange = 300,
        bounty      = 19,
        hp_scale_per_minute  = 0.06,
        dmg_scale_per_minute = 0.06,

        defense = {
            health      = 75,
            damage      = 24,
            attackRange = 450,
            attackInterval = 1.4,
            speed       = 98,
            detectRange = 300,
            bounty      = 17,
            hp_scale_per_minute  = 0.06,
            dmg_scale_per_minute = 0.06,

            WAVE_BASE_COUNT   = 1,
            WAVE_GROWTH_EVERY = 4,
            WAVE_MAX_COUNT    = 4,
        },
    },
	
	    -- =========================================================
    -- СЕЙДЖ-КРИП: КАТАПУЛЬТА
    --   Прилетает раз в 5 минут, начиная с 5-й минуты боя.
    --   В первой волне (t=0) её нет — спавн идёт отдельным
    --   таймером на сервере (см. sv_main.lua → StartBattle).
    --   По зданиям наносит x3 урон.
    -- =========================================================
    ["book_dota_creep_lane_catapult"] = {
        name        = "Catapult",
        model       = "models/props_vehicles/car002a_physics.mdl",
        exp         = 88,
        waveCount   = 1,              -- в волне её нет, спавн отдельный
        neutralDropChance = 0.0,

        health      = 120,
        damage      = 18,
        attackRange = 500,
        attackInterval = 3.5,
        speed       = 80,
        detectRange = 600,
        bounty      = 22,
        hp_scale_per_minute  = 0.06,
        dmg_scale_per_minute = 0.06,

        -- Катапульта бьёт строения в 2 раза сильнее
        BuildingDamageMult = 2.0,

        -- Катапульта бьёт существ в 2 раза слабее
        CreatureDamageMult = 0.5,

        defense = {
            health      = 120,
            damage      = 18,
            attackRange = 500,
            attackInterval = 3.5,
            speed       = 80,
            detectRange = 600,
            bounty      = 22,
            hp_scale_per_minute  = 0.07,
            dmg_scale_per_minute = 0.07,

            WAVE_BASE_COUNT   = 1,
            WAVE_GROWTH_EVERY = 99,
            WAVE_MAX_COUNT    = 1,
        },
    },
}

function BOOK_DOTA.GetCreepCfg(classname, forceDefense)
    local cfg = BOOK_DOTA.CREEPS and BOOK_DOTA.CREEPS[classname]
    if not cfg then return nil end

    local isDefense = forceDefense
    if isDefense == nil then
        isDefense = (BOOK_DOTA.GAME_MODE == 4)
    end

    if isDefense and cfg.defense then
        return cfg.defense, cfg
    end

    return cfg, cfg
end
-- Глобальный потолок множителя (чтобы не улететь в космос за долгий матч)
BOOK_DOTA.CREEP_SCALING = {
    MAX_MULT = 4.0,  
}

BOOK_DOTA.CREEP_WAVE = {
    defaultCount = 3,       -- сколько крипов в волне
    spawnOffset  = 120,      -- разброс позиций внутри волны
}

BOOK_DOTA.KILL_GOLD = {
    BASE          = 25,   -- базовое золото
    PER_KILL      = 5,    -- × kills жертвы за текущую жизнь
    ROLE_BOUNTY   = {
        carry    = 15,
        mid      = 15,
        hardlane = 10,
        support  = 5,
    },
}

BOOK_DOTA.CONFIG = {
    -- Матч
	TEAM_BALANCE_MAX_DIFF = 1,   -- 0 = строго поровну, 1 = разница не больше 1
    MATCH_TIME          = 35 * 60,  
    PREP_TIME           = 60,        -- 1 минута до боя
    KILLS_TO_WIN        = 75,        -- сколько киллов нужно для победы
    RESPAWN_TIME        = 10,         -- респавн после смерти
	TEAM_NAMES = {
    [2] = "DIRE",
    [3] = "RADIANT",
},
TEAM_COLORS = {
    [2] = Color(200, 40, 40),
    [3] = Color(60, 200, 80),
},
    -- Экономика
     ASSIST_WINDOW     = 30,    -- сек
    ASSIST_BASE_GOLD  = 10,     -- базовая награда
    ASSIST_GOLD_SHARE = 0.35,  -- доля 
    START_GOLD_BASE     = 75,       -- базовое золото всем
	    -- =========================================================
    --  ПОКУПКА БРОНИ
    -- =========================================================
    FOUNTAIN_ARMOR_BUY_COST     = 100,      -- цена в золоте
    FOUNTAIN_ARMOR_BUY_PERCENT  = 0.50,    -- доля от maxArmor роли (50%)
    FOUNTAIN_ARMOR_BUY_RADIUS   = 400,     -- радиус от фонтана, в котором доступна покупка
    FOUNTAIN_ARMOR_BUY_COOLDOWN = 0.5,     -- антиспам (сек) на игрока
    -- =========================================================
    -- ОКОНЧАНИЕ МАТЧА
    -- =========================================================
    END_SLOWMO_TIME    = 2.0,      -- длительность замедления (сек)
    END_SLOWMO_SCALE   = 0.2,      -- множитель времени (0.2 = в 5 раз медленнее)
    END_DELAY          = 30.0,     -- пауза после конца матча до смены
    END_ACTION         = "vote",  -- "next_round" | "random_map" | "vote"
	    -- Пул карт для random_map
    MAP_POOL = {
        "gm_construct",
        "gm_flatgrass",
    },
    -- Настройки голосования за следующую карту
    MAP_VOTE_DURATION = 30,
    MAP_VOTE_POOL = {
        "gm_construct",
        "gm_flatgrass",
        "cell_games_arena",
        "zs_lunar_kingdom_v1c",
        "gm_liminal_battleground_b_l",
        "gm_dota_2_before_to_reborn",
    },
    -- Кол-во раундов на одной карте (для next_round)
    ROUNDS_PER_MAP     = 2,
    -- Команды
    TEAM_ATTACKER       = 2,
    TEAM_DEFENDER       = 3,
-- =========================================================
-- ЛОББИ (скайбокс)
-- =========================================================
LOBBY_POS = Vector(0, 0, 10000),   
LOBBY_ANGLE = Angle(0, 0, 0),
    -- Инвентарь
    MAX_WEAPONS         = 5,
	    -- =========================================================
    -- ГРАНИЦЫ КАРТЫ
    -- =========================================================
    BOUNDARY_ENABLED        = false,   -- включить/выключить всю систему границ
    BOUNDARY_MAX_DISTANCE   = 1600,   -- максимальное расстояние от ближайшего якоря
    BOUNDARY_WARNING_DISTANCE = 400,  -- дистанция, на которой начинается предупреждение
    BOUNDARY_SERVER_BLOCK   = true,   -- серверная телепортация при выходе за границу
    BOUNDARY_CLIENT_BLOCK   = true,   -- клиентская блокировка движения
    BOUNDARY_ANCHOR_UPDATE  = 2.0,    -- как часто обновлять позиции якорей (сек), сервер
    BOUNDARY_CLIENT_UPDATE  = 1.0,    -- то же для клиента (сек)
-- =========================================================
-- МАГАЗИН
-- =========================================================
-- В фазе waiting/prep доступно ВСЁ (артефакты + книги + расходники)
SHOP_START_CATEGORIES = {
    ["Artifacts"] = true,
	["Ranged"]   = true,
    ["Combat"]    = true,
    ["Support"]   = true,
    ["Agility"]   = true,
    ["Summoning"] = true,
    ["Special"]   = true,

},

-- В фазе battle расходники доступны везде,
SHOP_BATTLE_CATEGORIES = {
    ["Special"]   = true,
	["special"]   = true,
},

-- Категории, которые в фазе battle требуют нахождения у своего фонтана
SHOP_BATTLE_FOUNTAIN_ONLY = {
    ["Artifacts"] = true,
	["Ranged"]   = true,
    ["Combat"]    = true,
    ["Support"]   = true,
    ["Agility"]   = true,
    ["Summoning"] = true,
},

-- Радиус вокруг фонтана, в котором разрешена покупка артефактов/книг
FOUNTAIN_SHOP_RADIUS = 400,


-- =========================================================
-- МУЗЫКА
-- =========================================================
MUSIC = {
    -- Фаза выбора героя и закупа (waiting)
    select = {
        "dota/select_theme.ogg",
		"dota/select_theme1.ogg",
    },
    -- Фаза подготовки (prep)
    prep = {
        "dota/prep_theme.ogg",
		"dota/prep_theme1.ogg",
    },
    -- Фаза боя (battle) — 3 вариации, чередуются
    battle = {
        "dota/battle_1.ogg",
        "dota/battle_2.ogg",
        "dota/battle_3.ogg",
		"dota/battle_4.ogg",
        "dota/battle_5.ogg",
        "dota/battle_6.ogg",
    },
    -- Громкость
    volume = 0.35,
    -- Длительность одной вариации боя (сек) до переключения
    battle_variation_time = 90,
},
}