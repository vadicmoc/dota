EQUIPMENT = EQUIPMENT or {}

-- =========================================================
-- СЛОТЫ
-- =========================================================
EQUIPMENT.Slots = {
    helmet  = { name = "Helmet"   },
    amulet  = { name = "Amulet"   },
    chest   = { name = "Chest"    },
    gloves  = { name = "Gloves"   },
    accessory = { name = "Accessory" },
    boots   = { name = "Boots"    },
    weapon  = { name = "Weapon"   },
    offhand = { name = "Off-hand" },
    ring1   = { name = "Ring I"   },
    ring2   = { name = "Ring II"  },
}
-- =========================================================
-- ПРОДАЖА: 60% от цены магазина
-- =========================================================
EQUIPMENT.SELL_PERCENT = 0.60
EQUIPMENT.LeftSlots  = { "helmet", "amulet", "chest", "gloves", "accessory", "boots" }
EQUIPMENT.RightSlots = { "weapon", "offhand", "ring1", "ring2" }
-- =========================================================
-- КРАФТ: рецепты
--   ingredients = { { class = "...", count = 1 }, ... }
--   gold        = сколько золота списывается при крафте
-- =========================================================
EQUIPMENT.CraftRecipes = {
    ["ethereal_blade"] = {
        result = "ethereal_blade",
        ingredients = { { class = "ghost_scepter", count = 1 } },
        gold = 250,
    },
    ["dagon"] = {
        result = "dagon",
        ingredients = { { class = "voodoo_mask", count = 1 } },
        gold = 200,
    },
    ["dagon_2"] = {
        result = "dagon_2",
        ingredients = { { class = "dagon", count = 1 } },
        gold = 150,
    },
    ["dagon_3"] = {
        result = "dagon_3",
        ingredients = { { class = "dagon_2", count = 1 } },
        gold = 150,
    },
    ["dagon_4"] = {
        result = "dagon_4",
        ingredients = { { class = "dagon_3", count = 1 } },
        gold = 150,
    },
    ["dagon_5"] = {
        result = "dagon_5",
        ingredients = { { class = "dagon_4", count = 1 } },
        gold = 150,
    },
    ["gleipnir"] = {
        result = "gleipnir",
        ingredients = {
            { class = "rod_of_atos", count = 1 },
            { class = "oblivion_staff", count = 1 },
        },
        gold = 100, -- 450 (gleipnir) - 250 (rod_of_atos) - 75 (javelin)
    },
	    ["desolator"] = {
        result = "desolator",
        ingredients = {
            { class = "orb_of_blight", count = 1 },
        },
        gold = 250,
    },
		    ["butterfly"] = {
        result = "butterfly",
        ingredients = {
            { class = "talisman_of_evasion", count = 1 },
        },
        gold = 225,
    },
		    ["radiance"] = {
        result = "radiance",
        ingredients = {
            { class = "talisman_of_evasion", count = 1 },
        },
        gold = 200,
    },
			    ["giants_ring"] = {
        result = "giants_ring",
        ingredients = {
            { class = "ring_of_aquila", count = 1 },
        },
        gold = 100,
    },
    ["orb_of_corrosion"] = {
        result = "orb_of_corrosion",
        ingredients = {
            { class = "orb_of_blight", count = 1 },
            { class = "orb_of_frost",  count = 1 },
        },
        gold = 25,
    },
	    ["sabatons_of_mordiggian"] = {
        result = "sabatons_of_mordiggian",
        ingredients = {
            { class = "armlet_of_mordiggian", count = 1 },
            { class = "phase_boots",  count = 1 },
        },
        gold = 100,
    },
    ["silver_edge"] = {
        result      = "silver_edge",
        ingredients = {
            { class = "shadow_blade", count = 1 },
        },
        gold        = 125, -- 325 (silver_edge) - 200 (shadow_blade)
    },
    ["daedalus"] = {
        result      = "daedalus",
        ingredients = {
            { class = "crystalys", count = 1 },
        },
        gold        = 200, -- 375 (daedalus) - 175 (crystalys)
    },
    ["guardian_greaves"] = {
        result      = "guardian_greaves",
        ingredients = {
            { class = "arcane_boots", count = 1 },
            { class = "mekansm", count = 1 },
        },
        gold        = 100, -- 250 (guardian_greaves) - 100 (arcane_boots)
    },
    ["force_boots"] = {
        result      = "force_boots",
        ingredients = {
            { class = "force_staff", count = 1 },
			{ class = "boots_of_speed", count = 1 },
        },
        gold        = 50, -- 200 (force_boots) - 125 (force_staff)
    },
	    ["crimson_guard"] = {
        result      = "crimson_guard",
        ingredients = {
            { class = "vanguard", count = 1 },
        },
        gold        = 150, -- 200 (force_boots) - 125 (force_staff)
    },
    ["hurricane_pike"] = {
        result      = "hurricane_pike",
        ingredients = {
            { class = "force_staff", count = 1 },
        },
        gold        = 100, -- 225 (hurricane_pike) - 125 (force_staff)
    },
    ["abyssal_blade"] = {
        result      = "abyssal_blade",
        ingredients = {
            { class = "skull_basher", count = 1 },
        },
        gold        = 200, -- 450 (abyssal_blade) - 250 (skull_basher)
    },
    ["satanic"] = {
        result      = "satanic",
        ingredients = {
            { class = "morbid_mask", count = 1 },
        },
        gold        = 250, -- 400 (satanic) - 150 (morbid_mask)
    },
    ["battle_fury"] = {
        result      = "battle_fury",
        ingredients = {
            { class = "quelling_blade", count = 1 },
        },
        gold        = 275, -- 325 (battle_fury) - 50 (quelling_blade)
    },
	   ["arcane_boots"] = {
        result      = "arcane_boots",
        ingredients = {
            { class = "arcane_ring", count = 1 },
            { class = "boots_of_speed", count = 1 },
        },
        gold        = 0, -- 325 (battle_fury) - 50 (quelling_blade)
    },
	    ["phase_boots"] = {
        result = "phase_boots",
        ingredients = { { class = "boots_of_speed", count = 1 } },
        gold = 100, -- phase (150) - boots (50)
    },
    ["power_treads"] = {
        result = "power_treads",
        ingredients = { { class = "boots_of_speed", count = 1 } },
        gold = 100, -- treads (150) - boots (50)
    },
    ["tranquil_boots"] = {
        result = "tranquil_boots",
        ingredients = { { class = "boots_of_speed", count = 1 } },
        gold = 75, -- tranquil (150) - boots (50)
    },
    ["boots_of_travel"] = {
        result = "boots_of_travel",
        ingredients = { { class = "boots_of_speed", count = 1 } },
        gold = 150, -- travel (250) - boots (50)
    },
    ["boots_of_travel_2"] = {
        result = "boots_of_travel_2",
        ingredients = { { class = "boots_of_travel", count = 1 } },
        gold = 150, -- travel2 (450) - travel (250)
    },
	    ["assault_cuirass"] = {
        result = "assault_cuirass",
        ingredients = { { class = "buckler", count = 1 } },
        gold = 200,
    },
    ["vladmirs_offering"] = {
        result = "vladmirs_offering",
        ingredients = {
            { class = "morbid_mask", count = 1 },
            { class = "ring_of_basilius", count = 1 },
            { class = "buckler", count = 1 },
        },
        gold = 75,
    },
    ["ristuls_devotion"] = {
        result = "ristuls_devotion",
        ingredients = {
            { class = "vladmirs_offering", count = 1 },
            { class = "voodoo_mask", count = 1 },
        },
        gold = 75,
    },
    ["disperser"] = {
        result = "disperser",
        ingredients = { { class = "diffusal_blade", count = 1 } },
        gold = 125,
    },
    ["rod_of_atos"] = {
        result = "rod_of_atos",
        ingredients = { { class = "oblivion_staff", count = 1 } },
        gold = 100,
    },
    ["orchid_malevolence"] = {
        result = "orchid_malevolence",
        ingredients = { { class = "oblivion_staff", count = 1 } },
        gold = 150,
    },
    ["bloodthorn"] = {
        result = "bloodthorn",
        ingredients = {
            { class = "orchid_malevolence", count = 1 },
            { class = "javelin", count = 1 },
        },
        gold = 150, -- 450 (bloodthorn) - 300 (orchid) - 75 (javelin)
    },
	    ["monkey_king_bar"] = {
        result = "monkey_king_bar",
        ingredients = {
            { class = "javelin", count = 2 },
        },
        gold = 175, -- 300 (mkb) - 75*2 (javelin)
    },
	  ["bloodstone"] = {
        result = "bloodstone",
        ingredients = {
            { class = "voodoo_mask", count = 1 },
        },
        gold = 350, -- 450 (bloodstone) - 100 (voodoo_mask)
    },
    ["euls_scepter_of_divinity"] = {
        result = "euls_scepter_of_divinity",
        ingredients = {
            { class = "wind_lace", count = 1 },
        },
        gold = 200,
    },
    ["wind_waker"] = {
        result = "wind_waker",
        ingredients = { { class = "euls_scepter_of_divinity", count = 1 } },
        gold = 200,
    },
    ["arcane_blink"] = {
        result = "arcane_blink",
        ingredients = { { class = "blink_dagger", count = 1 } },
        gold = 250,
    },
    ["swift_blink"] = {
        result = "swift_blink",
        ingredients = { { class = "blink_dagger", count = 1 } },
        gold = 250,
    },
    ["overwhelming_blink"] = {
        result = "overwhelming_blink",
        ingredients = { { class = "blink_dagger", count = 1 } },
        gold = 250,
    },
    -- Сюда добавляй свои рецепты
}
-- =========================================================
-- ОПРЕДЕЛЕНИЯ ПРЕДМЕТОВ
-- slot может быть "ring" — виртуальный (ring1/ring2)
-- =========================================================
EQUIPMENT.Definitions = {
	["arcane_boots"] = {
    name = "Arcane Boots",
    slot = "boots",
    desc = "Active Ability: Restores 8 mana to all allies within radius. 45s cooldown.",
    buffs = { speed = 10, mana = 8 },
    active = {
        cooldown = 45,
        radius   = 800,
        mana     = 8,
        sound    = "dota/Items_dota_item_arcane_boots.ogg", -- заменено
    },
    rarity = "uncommon",
	crafted = true,
},
    -- =========================================================
    -- WIND LACE
    -- =========================================================
    ["wind_lace"] = {
        name  = "Wind Lace",
        slot  = "accessory",
        desc = "",
        buffs = { speed = 5 },
        rarity = "common",
    },

    ["blink_dagger"] = {
        name = "Blink Dagger",
        slot = "offhand",
        desc = "Active Ability: Select a landing point up to 1200 units away, then activate again to blink. 12s cooldown. Damage above 2 from an enemy player interrupts the blink and applies at least 3s cooldown.",
        buffs = {},
        active = {
            cooldown = 12,
            blink_dagger = true,
            sound = "dota/custom_blink_dagger.ogg", -- arrival sound
            departure_sound = "dota/custom_blink_departure.ogg",
        },
        rarity = "rare",
    },

    ["euls_scepter_of_divinity"] = {
        name = "Eul's Scepter of Divinity",
        slot = "offhand",
        desc = "Active Ability: Cyclone yourself or an enemy for 2.5s. Costs 6 mana. 20s cooldown.",
        buffs = { speed = 8, mana = 12 },
        mana_regen_per_sec = 0.1,
        active = {
            cooldown = 20,
            mana_cost = 6,
            duration = 2.5,
            range = 900,
            euls_cyclone = true,
            sound = "dota/custom_euls_scepter.ogg",
        },
        rarity = "epic",
        crafted = true,
    },

    ["wind_waker"] = {
        name = "Wind Waker",
        slot = "offhand",
        desc = "Active Ability: Cyclone yourself, an ally or an enemy for 2.5s. Self-cast allows movement at 300 speed while airborne. 20s cooldown.",
        buffs = { speed = 8, mana = 18 },
        mana_regen_per_sec = 0.4,
        active = {
            cooldown = 20, mana_cost = 6, duration = 2.5, range = 900,
            euls_cyclone = true, wind_waker = true,
            sound = "dota/custom_wind_waker.ogg",
        },
        rarity = "legendary",
        crafted = true,
    },
    ["black_king_bar"] = {
        name = "Black King Bar",
        slot = "offhand",
        desc = "Active Ability: Gain 100% magical damage resistance and become empowered for 9s. 90s cooldown.",
        buffs = { health = 15, armor = 15, damage = 3 },
        active = { cooldown = 90, duration = 9, black_king_bar = true, sound = "dota/Items_black_king_bar.ogg" },
        rarity = "epic",
    },

    ["arcane_blink"] = {
        name = "Arcane Blink",
        slot = "offhand",
        desc = "Blink Ability: Blink range 1500. Teleport restores 4 mana and 15 HP.",
        buffs = { mana = 8 },
        active = {
            cooldown = 9, range = 1500, blink_dagger = true, arcane_blink = true,
            sound = "dota/custom_arcane_blink.ogg", -- arrival sound
            departure_sound = "dota/custom_blink_departure.ogg",
        },
        rarity = "epic",
        crafted = true,
    },
    ["swift_blink"] = {
        name = "Swift Blink",
        slot = "offhand",
        desc = "Blink Ability: Blink grants +10 damage and +10% movement speed for 6s.",
        buffs = { damage = 8 },
        active = {
            cooldown = 12, range = 1200, blink_dagger = true, swift_blink = true,
            sound = "dota/custom_swift_blink.ogg", -- arrival sound
            departure_sound = "dota/custom_blink_departure.ogg",
        },
        rarity = "epic",
        crafted = true,
    },
    ["overwhelming_blink"] = {
        name = "Overwhelming Blink",
        slot = "offhand",
        desc = "Blink Ability: Blink deals 25 damage and slows enemies by 10% in a 350 radius for 5s.",
        buffs = { health = 25 },
        active = {
            cooldown = 12, range = 1200, blink_dagger = true, overwhelming_blink = true,
            sound = "dota/custom_overwhelming_blink.ogg", -- arrival sound
            departure_sound = "dota/custom_blink_departure.ogg",
        },
        rarity = "epic",
        crafted = true,
    },

    -- =========================================================
    -- ORB OF FROST
    --   Пассивный амулет: раз в 6с атака >8 урона замедляет
    --   цель на 12% на 3 секунды.
    -- =========================================================
    ["octarine_core"] = {
        name = "Octarine Core",
        slot = "amulet",
        desc = "Passive Ability: Reduces active equipment and teleport cooldowns by 25%.",
        buffs = { health = 25, armor = 10, mana = 10 },
        cooldown_reduction = 0.25,
        teleport_cooldown_reduction_percent = 0.25,
        rarity = "epic",
    },

    ["orb_of_frost"] = {
        name  = "Orb of Frost",
        slot  = "amulet",
        desc = "Passive Ability: Every 6s, an attack above 8 damage slows the target by 12% for 3s.",
        buffs = {},
        frost_slow = {
            interval        = 6,
            slow_percent    = 12,
            duration        = 3,
            min_damage      = 8,
            sound           = "dota/Items_item_diffusalblade.ogg",
        },
        rarity = "uncommon",
    },

    -- =========================================================
    -- ORB OF VENOM
    --   Пассивный амулет: раз в 6с атака >12 урона травит цель
    --   на 6 урона в секунду в течение 4 секунд.
    -- =========================================================
    ["orb_of_venom"] = {
        name  = "Orb of Venom",
        slot  = "amulet",
        desc = "Passive Ability: Every 6s, an attack above 12 damage poisons the target, dealing 6 damage per second for 4s.",
        buffs = {},
        venom = {
            interval        = 6,
            damage_per_sec  = 6,
            duration        = 4,
            min_damage      = 12,
            sound           = "dota/Items_item_diffusalblade.ogg",
        },
        rarity = "uncommon",
    },

    -- =========================================================
    -- BLAST RIG
    --   Нейтральный амулет. +10 брони.
    --   Пассивный эффект: при получении урона даёт на 1 секунду
    --   100% уклонения (evasion). Срабатывает с внутренним КД,
    --   чтобы не было имбы.
    -- =========================================================
    ["blast_rig"] = {
        name  = "Blast Rig",
        slot  = "accessory",
        desc = "Passive Ability: when hit, gain 100% evasion for 1s. 6s cooldown.",
        buffs = { armor = 10 },
        blast_rig = {
            evasion_percent = 100,
            duration        = 1,
            cooldown        = 6,
            sound           = "dota/Ui_magic_immune.ogg",
        },
        rarity = "epic",
        neutral = true,
    },
    ["talisman_of_evasion"] = {
        name  = "Talisman of Evasion",
        slot  = "amulet",
        desc = "",
        buffs = {},
        evasion = 15,
        rarity = "rare",
    },
    -- =========================================================
    -- AVIANA FEATHER
    --   Нейтральный амулет. +8% speed, +15% evasion.
    -- =========================================================
    ["aviana_feather"] = {
        name  = "Aviana Feather",
        slot  = "accessory",
        desc = "",
        buffs = { speed = 8 },
        evasion = 15,
        rarity = "epic",
        neutral = true,
    },
    -- =========================================================
    -- БОТИНКИ
    -- =========================================================
    ["boots_of_speed"] = {
        name = "Boots of Speed",
        slot = "boots",
        desc = "",
        buffs = { speed = 10 },
        rarity = "common",
    },
    ["phase_boots"] = {
        name = "Phase Boots",
        slot = "boots",
        desc = "Active Ability: Gain +12% movement speed for 3s. 10s cooldown.",
        buffs = { speed = 12, armor = 15, damage = 2 },
        active = {
            cooldown = 10,
            duration = 3,
            speed_bonus_percent = 12,
            sound = "dota/Items_phase_boots_activate.ogg",
        },
        rarity = "uncommon",
        crafted = true,
    },
    ["power_treads"] = {
        name = "Power Treads",
        slot = "boots",
        desc = "",
        buffs = { speed = 14, damage = 2, health = 10, armor = 10, mana = 2 },
        rarity = "uncommon",
        crafted = true,
    },
    ["tranquil_boots"] = {
        name = "Tranquil Boots",
        slot = "boots",
        desc = "Passive Ability: If you haven't taken damage in the last 6s, gain +4% extra movement speed.",
        buffs = { speed = 10 },
        tranquil = {
            no_damage_window = 6,
            bonus_speed_percent = 4,
            regen_hp_per_sec = 2,
        },
        rarity = "uncommon",
        crafted = true,
    },
    ["boots_of_travel"] = {
        name = "Boots of Travel",
        slot = "boots",
        desc = "Passive Ability: Allows teleporting to allied lane creeps.",
        buffs = { speed = 15 },
        teleport_cd_reduction = 15,
        teleport_target_creeps = true,
        rarity = "rare",
        crafted = true,
    },
    ["boots_of_travel_2"] = {
        name = "Boots of Travel II",
        slot = "boots",
        desc = "Passive Ability: Allows teleporting to allied lane creeps and allied players.",
        buffs = { speed = 20 },
        teleport_cd_reduction = 30,
        teleport_target_creeps = true,
        teleport_target_players = true,
        rarity = "epic",
        crafted = true,
    },
	    ["divine_rapier"] = {
        name = "Divine Rapier",
        slot = "weapon",
        desc = "Cannot be sold. Drops on death and can be picked up by anyone. Passive Ability: 60% chance for a True Strike.",
        buffs = { damage = 50 },
        true_strike = 0.60,
        no_sell = true,       -- запрет продажи
        drop_on_death = true, -- выпадает при смерти
        rarity = "legendary",
        crafted = false,
    },
    ["monkey_king_bar"] = {
        name = "Monkey King Bar",
        slot = "weapon",
        desc = "Passive Ability: 90% chance for a True Strike. Passive Ability: Attacks dealing more than 10 damage have a 70% chance to deal +12 bonus damage.",
        buffs = { damage = 8, speed = 8 },
        proc_chance = 0.70,
		 true_strike = 0.90,
        proc_damage = 12,
        proc_min_damage = 10,
        rarity = "epic",
        crafted = true,
    },
    ["arcane_ring"] = {
        name = "Arcane Ring",
        slot = "ring",
        desc = "Active Ability: Restores 4 mana to nearby allies. 45s cooldown.",
        buffs = { armor = 5, mana = 4 },
        active = {
            cooldown = 45,
            radius   = 800,
            mana     = 4,
            sound    = "dota/Items_arcane_ring.ogg", -- заменено
        },
        rarity = "uncommon",
    },
	    ["ring_of_aquila"] = {
        name = "Ring of Aquila",
        slot = "ring",
        desc = "",
        buffs = { damage = 1, armor = 5 },
        rarity = "rare",
    },
    ["ring_of_basilius"] = {
        name = "Ring of Basilius",
        slot = "ring",
        desc = "Passive: Restores 1 mana every 8 seconds.",
        buffs = { mana = 2, health = 5 },
        mana_regen_per_sec = 0.125,
        rarity = "uncommon",
    },
    ["essence_ring"] = {
        name = "Essence Ring",
        slot = "ring",
        desc = "Active Ability: Costs 4 mana — heals 20 HP and grants +20 max HP for 6s. 15s cooldown.",
        buffs = { health = 20 },
        active = {
            cooldown    = 15,
            mana_cost   = 4,
            heal        = 20,
            bonus_hp    = 20,
            duration    = 6,
            sound       = "dota/Items_arcane_ring.ogg",
        },
        rarity = "epic",
    },
    ["giants_ring"] = {
        name = "Giant's Ring",
        slot = "ring",
        desc = "",
        buffs = { damage = 3, health = 10, armor = 5 },
        rarity = "epic",
		crafted = true,

    },
    ["mekansm"] = {
        name = "Mekansm",
        slot = "chest",
        desc = "Active Ability: Heals nearby allies for 35 HP. 60s cooldown.",
        buffs = { health = 15, armor = 15 },
        active = {
            cooldown = 45,
            radius   = 700,
			mana_cost = 6,
            heal     = 35,
            sound    = "dota/Items_mek_cast.ogg", -- заменено
        },
        rarity = "rare",
    },
    ["guardian_greaves"] = {
        name = "Guardian Greaves",
        slot = "boots",
        desc = "Active Ability: Heals nearby allies for 50 HP and restores 12 mana.",
        buffs = { health = 25, armor = 25, speed = 10, mana = 8 },

        active = {
            cooldown = 45,
            radius   = 800,
            heal     = 50,
            mana     = 12,
            sound    = "dota/Items_guardian_greaves.ogg", -- заменено
        },
        rarity = "epic",
				crafted = true,

    },
    ["force_staff"] = {
        name = "Force Staff",
        slot = "offhand",
        desc = "Active Ability: Pushes you forward 300 units.",
        buffs = { health = 15, mana = 6 },
        active = {
            cooldown = 10,
			mana_cost = 4,
            push_self = 300,
            sound = "dota/Items_force_staff.ogg", -- заменено
        },
        rarity = "rare",
    },
    ["force_boots"] = {
        name = "Force Boots",
        slot = "boots",
        desc = "Active Ability: Pushes you forward 400 units.",
        buffs = { health = 25, speed = 15 },
regen_flat = 2,
        active = {
            cooldown = 3,
            push_self = 400,
			mana_cost = 6,
            sound = "dota/Items_force_boots_cast.ogg", -- заменено
        },
        rarity = "epic",
				crafted = true,

    },
	    ["heart_of_tarrasque"] = {
        name = "Heart of Tarrasque",
        slot = "chest",
        desc = "",
        buffs = { health = 65},
regen_flat = 3,

        rarity = "legendary",
			--	crafted = true,

    },
    ["hurricane_pike"] = {
        name = "Hurricane Pike",
        slot = "offhand",
        desc = "Active Ability: Pushes the nearest enemy 150 units away, and yourself 150 units away from that enemy.",
        buffs = { health = 20, armor = 15, mana = 8 },
        active = {
            cooldown = 10,
            push_enemy = 250,
            push_self_from_enemy = 250,
			mana_cost = 6,
            range = 400,  -- радиус поиска ближайшего врага
            sound = "dota/Items_hurricane_pike.ogg", -- заменено
        },
        rarity = "epic",
				crafted = true,

    },
	    ["crystalys"] = {
        name = "Crystalys",
        slot = "weapon",
        desc = "Passive Ability: Grants 21% chance to deal 155% critical physical damage.",
        buffs = { damage = 4 },
        crit = {
            chance = 0.21,   -- шанс (0..1)
            multi  = 1.55,   -- множитель урона
        },
        rarity = "rare",
    },
    ["daedalus"] = {
        name = "Daedalus",
        slot = "weapon",
        desc = "Passive Ability: Grants 21% chance to deal 195% critical physical damage.",
        buffs = { damage = 10 },
        crit = {
            chance = 0.21,
            multi  = 1.95,
        },
        rarity = "legendary",
				crafted = true,

    },
	    ["crimson_guard"] = {
        name = "Crimson Guard",
        slot = "chest",
        desc = "Active Ability: Grants +30 armor to nearby allies. 60s cooldown.",
        buffs = { health = 25, armor = 25 },
		 damage_block = {
            chance   = 0.50,
            amount   = 12,
        },
        active = {
            cooldown     = 60,
            radius       = 800,
            bonus_armor  = 30,
            buff_duration = 8,   -- длительность баффа (сек)
            sound        = "dota/Items_crimson_guard.ogg", -- заменено
        },
        rarity = "epic",
		        crafted = true,

    },
	    ["vanguard"] = {
        name = "Vanguard",
        slot = "chest",
        desc = "",
        buffs = { health = 25 },
        damage_block = {
            chance   = 0.50,
            amount   = 8,
        },
        rarity = "rare",
    },
	    ["quelling_blade"] = {
        name = "Quelling Blade",
        slot = "offhand",
        desc = "Passive Ability: Deal +5 damage to creeps. Active Ability: Chop — instantly destroys a tree within 150 units. 4s cooldown.",
        buffs = { damage = 1 },
        creep_bonus = 5,
        active = { chop_tree = true, range = 150, cooldown = 4, sound = "dota/custom_tree_chop.ogg" },
        rarity = "common",
    },
    ["battle_fury"] = {
        name = "Battle Fury",
        slot = "weapon",
        desc = "Passive Ability: Deal +6 damage to creeps.  Passive Ability: Attacks splash 30% damage to nearby enemies. Active Ability: Chop — instantly destroys a tree within 150 units. 3s cooldown.",
        buffs = { damage = 6, mana = 2 },
        creep_bonus = 6,
        active = { chop_tree = true, range = 150, cooldown = 3, sound = "dota/custom_tree_chop.ogg" },
        cleave = {
            radius = 125,        -- радиус AoE
            percent = 0.30,      -- 30% урона основной атаки
            maxTargets = 5,      -- защита от краша
        },
        rarity = "epic",
				crafted = true,

    },
	    ["hand_of_midas"] = {
        name = "Hand of Midas",
        slot = "gloves",
        desc = "Active Ability: Instantly kills an enemy or neutral creep within 550 units, granting triple creep XP, triple creep bounty and 15 gold. Cannot target bosses, mini-bosses or Roshan. 70s cooldown.",
        buffs = { speed = 4 },
        active = {
            hand_of_midas = true, range = 550, cooldown = 70,
            sound = "dota/custom_hand_of_midas.ogg", -- replace with your sound path
        },
        rarity = "epic",
    },
    ["ghost_scepter"] = {
        name = "Ghost Scepter",
        slot = "weapon",
        desc = "Active Ability: Enter a Ghost Form for 4s. Only magic can hurt you, but those sources deal 30% extra damage. 22s cooldown.",
        buffs = { health = 15, mana = 5 },
        active = { ghost_scepter = true, duration = 4, cooldown = 22,
            sound = "dota/custom_ghost_scepter.ogg",
        },
        rarity = "rare",
    },
    ["ethereal_blade"] = {
        name = "Ethereal Blade",
        slot = "weapon",
        desc = "Active Ability: Cast on yourself to enter Ghost Form, or launch a homing projectile at an ally or enemy. On an enemy hit: applies Ghost Form, deals 50 magical damage and slows by 50% for the duration. 600 range, 10 mana, 20s cooldown.",
        buffs = { health = 25, mana = 15 },
        active = {
            ethereal_blade = true,
            duration = 4,
            cooldown = 20,
            range = 600,
            mana_cost = 10,
            sound = "dota/custom_ghost_scepter.ogg",
            launch_sound = "dota/items_ethereal_blade_cast.ogg",
            hit_sound = "dota/items_item_ghost_etherealblade.ogg",
        },
        rarity = "legendary",
        crafted = true,
    },
    ["dagon"] = {
        name = "Dagon (Level 1)",
        slot = "weapon",
        desc = "Active Ability: Fires an instant magical beam dealing 60 damage (120 to creeps). 550 range, 8 mana, 27s cooldown.",
        buffs = { health = 4, mana = 8 },
        spell_lifesteal = { percent = 0.08, minDamage = 10 },
        active = {
            dagon = true,
            level = 1,
            damage = 60,
            cooldown = 27,
            range = 550,
            mana_cost = 8,
            sound = "dota/dagon_cast.ogg",
        },
        rarity = "rare",
    },
    ["dagon_2"] = {
        name = "Dagon (Level 2)",
        slot = "weapon",
        desc = "Active Ability: Fires an instant magical beam dealing 80 damage (160 to creeps). 550 range, 10 mana, 24s cooldown.",
        buffs = { health = 8, mana = 10 },
        spell_lifesteal = { percent = 0.09, minDamage = 10 },
        active = {
            dagon = true,
            level = 2,
            damage = 80,
            cooldown = 24,
            range = 550,
            mana_cost = 10,
            sound = "dota/dagon_cast.ogg",
        },
        rarity = "epic",
        crafted = true,
    },
    ["dagon_3"] = {
        name = "Dagon (Level 3)",
        slot = "weapon",
        desc = "Active Ability: Fires an instant magical beam dealing 100 damage (200 to creeps). 550 range, 12 mana, 21s cooldown.",
        buffs = { health = 12, mana = 12 },
        spell_lifesteal = { percent = 0.10, minDamage = 10 },
        active = {
            dagon = true,
            level = 3,
            damage = 100,
            cooldown = 21,
            range = 550,
            mana_cost = 12,
            sound = "dota/dagon_cast.ogg",
        },
        rarity = "epic",
        crafted = true,
    },
    ["dagon_4"] = {
        name = "Dagon (Level 4)",
        slot = "weapon",
        desc = "Active Ability: Fires an instant magical beam dealing 120 damage (240 to creeps). 550 range, 14 mana, 18s cooldown.",
        buffs = { health = 16, mana = 14 },
        spell_lifesteal = { percent = 0.11, minDamage = 10 },
        active = {
            dagon = true,
            level = 4,
            damage = 120,
            cooldown = 18,
            range = 550,
            mana_cost = 14,
            sound = "dota/dagon_cast.ogg",
        },
        rarity = "epic",
        crafted = true,
    },
    ["dagon_5"] = {
        name = "Dagon (Level 5)",
        slot = "weapon",
        desc = "Active Ability: Fires an instant magical beam dealing 140 damage (280 to creeps). 550 range, 16 mana, 15s cooldown.",
        buffs = { health = 20, mana = 16 },
        spell_lifesteal = { percent = 0.12, minDamage = 10 },
        active = {
            dagon = true,
            level = 5,
            damage = 140,
            cooldown = 15,
            range = 550,
            mana_cost = 16,
            sound = "dota/dagon_cast.ogg",
        },
        rarity = "legendary",
        crafted = true,
    },
    ["nullifier"] = {
        name = "Nullifier",
        slot = "offhand",
        desc = "Active Ability: Launches a medium-speed homing projectile. On impact, applies a strong 4s debuff that slows movement by 20%, dispels Eul/Wind Waker and Ghost Form, and prevents positive effects from Eul, Wind Waker, Force Staff, Hurricane Pike, Ghost Scepter and self-cast Ethereal Blade. Blocked casts still consume mana and cooldown. Blocked by Black King Bar. 600 range, 10s cooldown.",
        buffs = { armor = 25, damage = 10 },
        active = {
            nullifier = true,
            cooldown = 10,
            range = 600,
            duration = 4,
            projectile_speed = 600,
            mana_cost = 0,
            launch_sound = "dota/nullifier_cast.ogg",
            hit_sound = "dota/nullifier_hit.ogg",
        },
        rarity = "legendary",
    },

    ["imp_claw"] = {
        name = "Imp Claw",
        slot = "offhand",
        desc = "Passive Ability: Grants 10% chance to deal 250% critical physical damage.",
        damage_penalty = 6,   -- штраф к урону (вычитается)
        crit = {
            chance = 0.10,
            multi  = 2.50,
        },
        rarity = "rare",
        neutral = true,       -- только дроп с крипов
    },
	    ["armlet_of_mordiggian"] = {
        name = "Armlet of Mordiggian",
        slot = "gloves",
        desc = "Passive Ability: If you take more than 8 damage within the last 5s, Unholy Rage activates — you lose 2 HP/s, but gain +10 damage and +12% speed. Deactivates if HP drops below 10.",
        buffs = { armor = 15, damage = 2 },
        armlet = {
            no_damage_window = 5,   -- сколько секунд без урона — Armlet спит
            min_damage       = 8,   -- урон должен быть > min_damage, чтобы разбудить
            hp_drain_per_sec = 2,   -- −2 HP/сек
            damage_bonus     = 10,   -- +8 damage
            speed_bonus      = 12,  -- +10% speed
            hp_min           = 10,  -- ниже этого Armlet сам выключается
        },
        rarity = "epic",
    },

["sabatons_of_mordiggian"] = {
    name = "Sabatons of Mordiggian",
    slot = "boots",

    desc = "Switchable Active Ability: Unholy Rage — lose 3 HP/s, gain +12 damage and +20% speed. Toggle cooldown: 2 seconds. Deactivates at 5 HP.",
    buffs = {
        speed = 12,
        armor = 30,
        damage = 4,
    },

    -- Настройки пассивного и активного эффекта Sabatons.
    -- Именно эту таблицу ищет GetSabatonsStats().
    sabatons = {
        hp_drain_per_sec = 3,
        damage_bonus = 12,
        speed_bonus = 20,
        hp_min = 5,
    },

    active = {
        cooldown = 2,
        sabatons_toggle = true,
        sound = "dota/Items_armlet_on.ogg",
    },

    rarity = "legendary",
    crafted = true,
},

	    ["philosophers_stone"] = {
        name = "Philosopher's Stone",
        slot = "accessory",
        desc = "",
		buffs = { mana = 16 },
        damage_penalty = 20,      -- штраф к урону (вычитается)
        gold_per_second = 1,      -- пассивный доход золота
        rarity = "epic",
        neutral = true,           -- только дроп с крипов
    },
	    ["radiance"] = {
        name = "Radiance",
        slot = "weapon",
        desc = "Passive Ability: Burns nearby enemies for 8 damage every 1.5s (200 radius).",
        buffs = { damage = 8 },
		evasion = 15,
        radiance = {
            radius   = 250,   -- радиус аур
            damage   = 8,     -- урон за тик
            interval = 1,   -- сек между тиками
        },
        rarity = "legendary",
        model = "models/props_c17/consolebox01a.mdl",
		crafted = true,
    },
		    ["butterfly"] = {
        name = "Butterfly",
        slot = "weapon",
        desc = "",
        buffs = { damage = 10, armor = 20, speed = 10, },
		evasion = 35,
        rarity = "legendary",
        model = "models/props_c17/consolebox01a.mdl",
		crafted = true,
    },
    ["manta_style"] = {
        name = "Manta Style",
        slot = "weapon",
        desc = "Active Ability: Spawns 2 illusions for 10s and grants 0.15s invulnerability. 25s cooldown.",
        buffs = { damage = 4, speed = 6, mana = 4 },
        active = {
            cooldown      = 25,
            illusionCount = 2,
            illusionLife  = 10,
			mana_cost = 4,
            invulnTime    = 0.15,
            sound         = "dota/Items_manta.ogg", -- заменено
        },
        rarity = "epic",
        model = "models/props_c17/consolebox01a.mdl",
    },
	    ["skull_basher"] = {
        name = "Skull Basher",
        slot = "weapon",
        desc = "Passive Ability: Hits dealing more than 18 damage have a 15% chance to stun enemies for 1.2s.",
        buffs = { health = 15, damage = 4 },
        bash = {
            chance    = 0.15,
            minDamage = 18,     -- только если урон > 18
            duration  = 1.2,    -- длительность стана
        },
        rarity = "rare",
    },
    ["abyssal_blade"] = {
        name = "Abyssal Blade",
        slot = "weapon",
        desc = "Passive Ability: Hits dealing more than 18 damage have a 15% chance to stun for 1.2s. Active Ability: Guarantees a stun on the player you're looking at (range 100). 40s cooldown.",
        buffs = { health = 25, damage = 6 },
        bash = {
            chance    = 0.15,
            minDamage = 18,
            duration  = 1.2,
        },
        active = {
            cooldown = 40,
            range    = 100,
            duration = 1.2,
            sound    = "dota/Items_abyssal_blade.ogg", -- заменено
        },
        rarity = "legendary",
				crafted = true,

    },
	    -- =========================================================
    -- LINKEN SPHERE
    --   Пассивка: раз в 12с блокирует применение ЦЕЛЕВОЙ
    --   активки врага на владельца. Атакующий теряет ману и
    --   уходит в полный КД; Linken тоже уходит в КД.
    -- =========================================================
    ["linken_sphere"] = {
        name  = "Linken Sphere",
        slot  = "amulet",
        desc = "Passive Ability: Every 12s, blocks a single targeted active item cast on the owner.",
        buffs = { health = 10, armor = 15, mana = 4 },
        linken = {
            cooldown = 12,
            sound    = "dota/Ui_magic_immune.ogg",
        },
        rarity = "epic",
    },
	    -- =========================================================
    -- WEIGHTED DICE
    --   Нейтральный. +2 damage.
    --   Пассивка: когда игрок получает >= 10 золота за один раз,
    --   с шансом 50% добавляется ещё +2g.
    -- =========================================================
    ["weighted_dice"] = {
        name  = "Weighted Dice",
        slot  = "accessory",
        desc = "Passive Ability: Whenever you gain 10 or more gold at once, you have a 50% chance to gain an extra 2 gold.",
        buffs = { damage = 2 },
        weighted_dice = {
            min_gold  = 10,
            chance    = 0.50,
            bonus_gold = 2,
        },
        rarity = "epic",
        neutral = true,
    },
    ["morbid_mask"] = {
        name = "Morbid Mask",
        slot = "helmet",
        desc = "",
        buffs = {},
        lifesteal = {
            percent    = 0.08,
            minDamage  = 10,
        },
        rarity = "rare",
    },
    ["vladmirs_offering"] = {
        name = "Vladmir's Offering",
        slot = "helmet",
        desc = "Aura (1200 radius): Grants nearby allies +2 physical damage, 12% physical lifesteal, +1 armor regeneration/sec (up to 10 armor), and +1 mana every 8 seconds. Aura bonuses also affect the owner. Only the strongest Vladmir/Ristul aura applies.",
        buffs = {},
        aura = { tier = 1, radius = 1200, damage = 2, lifesteal = 0.12, mana_regen_per_sec = 0.125, armor_regen = 1, armor_cap = 10 },
        rarity = "epic",
        crafted = true,
    },
    ["ristuls_devotion"] = {
        name = "Ristul's Devotion",
        slot = "helmet",
        desc = "Aura (1200 radius): Grants nearby allies +3 physical damage, 12% physical lifesteal, 12% spell lifesteal, +1 armor regeneration/sec (up to 10 armor), and +1 mana every 8 seconds. Aura bonuses also affect the owner. Only the strongest Vladmir/Ristul aura applies.",
        buffs = {},
        aura = { tier = 2, radius = 1200, damage = 3, lifesteal = 0.12, spell_lifesteal = 0.12, mana_regen_per_sec = 0.125, armor_regen = 1, armor_cap = 10 },
        rarity = "legendary",
        crafted = true,
    },
    ["satanic"] = {
        name = "Satanic",
        slot = "helmet",
        desc = "Active Ability: Grants ×4 lifesteal for 3s. 30s cooldown.",
        buffs = { health = 25 },
        lifesteal = {
            percent    = 0.24,
            minDamage  = 10,
        },
        active = {
            cooldown = 30,
            duration = 3,
            multiplier = 4,
            sound    = "dota/Items_item_satanic.ogg", -- заменено
        },
        rarity = "legendary",
				crafted = true,

    },
	    -- =========================================================
    -- ORB OF BLIGHT
    --   +7% к физическому урону из любого источника.
    --   С другими такими бонусами не стакается — берётся ЛУЧШИЙ.
    -- =========================================================
    ["orb_of_blight"] = {
        name  = "Orb of Blight",
        slot  = "amulet",
        desc = "Passive Ability: Increases physical damage dealt from all sources by 7%.",
        buffs = {},
        physical_damage_bonus = 0.07,
        rarity = "rare",
    },

    -- =========================================================
    -- ORB OF DESTRUCTION
    --   Нейтральный. +10% к физическому урону + 2 damage.
    -- =========================================================
    ["orb_of_destruction"] = {
        name  = "Orb of Destruction",
        slot  = "amulet",
        desc = "Passive Ability: Increases physical damage dealt from all sources by 10%.",
        buffs = { damage = 2 },
        physical_damage_bonus = 0.10,
        rarity = "rare",
        neutral = true,
    },

    -- =========================================================
    -- ORB OF CORROSION
    --   Крафт: Orb of Blight + Orb of Frost + 25g.
    --   Совмещает эффекты обоих (8% physical damage + frost slow).
    -- =========================================================
    ["orb_of_corrosion"] = {
        name  = "Orb of Corrosion",
        slot  = "amulet",
        desc = "Passive Ability: Increases physical damage dealt from all sources by 8%. Passive Ability: every 6s, an attack above 8 damage slows the target by 12% for 3s.",
        buffs = { health = 10 },
        physical_damage_bonus = 0.08,
        frost_slow = {
            interval        = 6,
            slow_percent    = 12,
            duration        = 3,
            min_damage      = 8,
            sound           = "dota/Items_item_diffusalblade.ogg",
        },
        rarity = "epic",
        crafted = true,
    },
	    ["desolator"] = {
        name = "Desolator",
        slot = "weapon",
        desc = "Passive Ability: Increases physical damage dealt from all sources by 20%.",
        buffs = { damage = 6 },
        physical_damage_bonus = 0.20, -- +20% к физическому урону из любого источника
        rarity = "epic",
		        crafted = true,
    },
	    ["shadow_blade"] = {
        name = "Shadow Blade",
        slot = "weapon",
        desc = "Active Ability: Become invisible for 6s (24s cooldown). LMB, RMB or Reload breaks invisibility. The first Artifacts hit from invisibility deals +6 bonus damage.",
        buffs = { damage = 4, speed = 4 },
        active = {
            cooldown        = 24,
            duration        = 6,
			mana_cost = 4,
            invisBonus      = 6,       -- +6 урона из невидимости (Artifacts)
            sound           = "weapons/glimmer.ogg", -- заменено
        },
        rarity = "rare",
	--	crafted = true,
    },
    ["silver_edge"] = {
        name = "Silver Edge",
        slot = "weapon",
        desc = "Active Ability: Become invisible for 6s (18s cooldown). LMB, RMB or Reload breaks invisibility. The first Artifacts hit from invisibility deals +10 bonus damage.",
        buffs = { damage = 6, speed = 6 },
        active = {
            cooldown        = 18,
            duration        = 6,
            invisBonus      = 10,
			mana_cost = 4,
            sound           = "weapons/glimmer.ogg", -- заменено
        },
        rarity = "epic",
		crafted = true,
    },
    -- =========================================================
    -- НОВЫЕ ПРЕДМЕТЫ
    -- =========================================================
    ["blade_mail"] = {
        name = "Blade Mail",
        slot = "chest",
        desc = "Active Ability: Reflects 50% of damage taken back to attackers for 4s. 30s cooldown.",
        buffs = { armor = 20 },
        active = {
            cooldown = 30,
            duration = 4,
            reflect = 0.50,
			mana_cost = 3,
            sound = "dota/Items_dota_item_blade_mail.ogg", -- заменено
        },
        rarity = "rare",
    },
    ["buckler"] = {
        name = "Buckler",
        slot = "offhand",
        desc = "",
        buffs = { armor = 10 },
        regen_armor_flat = 1,
        regen_armor_threshold = 10,
        rarity = "uncommon",
    },
    ["diffusal_blade"] = {
        name = "Diffusal Blade",
        slot = "offhand",
        desc = "Passive Ability: Attacks dealing more than 16 damage burn 2 mana and deal 2 damage per mana burned. Active Ability: Slows the target for 2s (range 350). 12s cooldown.",
        buffs = { damage = 2, mana = 8 },
        mana_burn = 2,
        mana_burn_dmg = 2,
        active = {
            cooldown = 12,
            range = 400,
			mana_cost = 2,
            duration = 2,
            slow_amount = 0.40, -- 40% замедление
            sound = "dota/Items_item_diffusalblade.ogg", -- заменено
        },
        rarity = "rare",
    },
    ["oblivion_staff"] = {
        name = "Oblivion Staff",
        slot = "weapon",
        desc = "",
        buffs = { damage = 2, mana = 12, health = 15 },
        rarity = "rare",
    },
    ["javelin"] = {
        name = "Javelin",
        slot = "offhand",
        desc = "Passive Ability: 30% chance for a True Strike. Passive Ability: attacks dealing more than 10 damage have a 30% chance to deal +8 bonus damage.",
        buffs = { damage = 2 },
        proc_chance = 0.30,
		true_strike = 0.30, 
        proc_damage = 8,
        proc_min_damage = 10,
        rarity = "common",
    },
    ["assault_cuirass"] = {
        name = "Assault Cuirass",
        slot = "chest",
        desc = "Passive Ability: Grants an armor regeneration aura to nearby allies.",
        buffs = { damage = 3, armor = 30 },
        regen_armor_flat = 2,
        regen_armor_threshold = 20,
        aura_armor_regen = 1, -- для союзников
        rarity = "legendary",
        crafted = true,
    },
    ["disperser"] = {
        name = "Disperser",
        slot = "offhand",
        desc = "Passive Ability: Attacks dealing more than 16 damage burn 4 mana and deal 3 damage per mana burned. Active Ability: Slows the target for 3s and speeds you up (range 350). 12s cooldown.",
        buffs = { damage = 4, mana = 16 },
        mana_burn = 4,
        mana_burn_dmg = 3,
        active = {
            cooldown = 12,
            range = 400,
            duration = 3,
			mana_cost = 3,
            slow_amount = 0.50,
            self_speed_bonus = 0.20, -- 20% ускорения
            sound = "dota/Items_disperser_target_enemy.ogg", -- заменено
        },
        rarity = "epic",
        crafted = true,
    },
    ["rod_of_atos"] = {
        name = "Rod of Atos",
        slot = "weapon",
        desc = "Active Ability: Launches a fast homing projectile that roots the target for 1.8s on impact (range 900). 20s cooldown.",
        buffs = { damage = 3, mana = 16, health = 25 },
        active = {
            cooldown = 20,
            range = 900,
            mana_cost = 8,
            duration = 1.8,
            root_projectile = true,
            sound = "dota/Items_rod_of_atos.ogg",
        },
        rarity = "epic",
        crafted = true,
    },
	    ["gleipnir"] = {
        name = "Gleipnir",
        slot = "weapon",
        desc = "Active Ability: Launches fast homing projectiles that root enemies for 2s on impact. If aimed at an enemy hero, targets them and allies within 100 units; if aimed at the ground, targets enemies within 100 units of the impact point (range 900). 20s cooldown.",
        buffs = { damage = 5, mana = 20, health = 25, armor = 15 },
        active = {
            cooldown = 20,
            range = 900,
            duration = 2.0,
            gleipnir_aoe = true, -- Маркер для серверной логики
            mana_cost = 8,
            sound = "dota/Items_rod_of_atos.ogg",
        },
        rarity = "legendary",
        crafted = true,
    },
    ["orchid_malevolence"] = {
        name = "Orchid Malevolence",
        slot = "weapon",
        desc = "Active Ability: Applies a 5s debuff (range 500) — when the target takes more than 8 damage, they take +4 bonus damage.",
        buffs = { damage = 6, mana = 16, health = 15 },
        active = {
            cooldown = 20,
            range = 500,
            duration = 5,
			mana_cost = 4,
            soul_burn_damage = 4,
            soul_burn_threshold = 8,
            sound = "dota/Items_orchid.ogg", -- заменено
        },
        rarity = "epic",
        crafted = true,
    },
    ["bloodthorn"] = {
        name = "Bloodthorn",
        slot = "weapon",
        desc = "Passive Ability: Attacks dealing more than 10 damage have a 30% chance to deal +8 bonus damage. 50% chance for a True Strike. Active Ability: Applies a 5s debuff (range 500) — when the target takes more than 8 damage, they take +8 bonus damage and cannot evade attacks.",
        buffs = { damage = 6, mana = 20, health = 20 },
        proc_chance = 0.30,
		 true_strike = 0.50,
        proc_damage = 8,
        proc_min_damage = 10,
        active = {
            cooldown = 20,
            range = 500,
			mana_cost = 8,
            duration = 5,
            soul_burn_damage = 8,
            soul_burn_threshold = 8,
            sound = "dota/Items_bloodthorn.ogg", -- заменено
        },
        rarity = "legendary",
        crafted = true,
    },
	    ["voodoo_mask"] = {
        name = "Voodoo Mask",
        slot = "helmet",
        desc = "",
        buffs = { health = 5 },
        spell_lifesteal = {
            percent    = 0.08,
            minDamage  = 10,
        },
        rarity = "rare",
    },
        ["bloodstone"] = {
        name = "Bloodstone",
        slot = "amulet",
        desc = "Active Ability: Grants ×4 spell lifesteal for 4s. 30s cooldown.",
        buffs = { health = 30 },
        spell_lifesteal = {
            percent    = 0.24,
            minDamage  = 10,
        },
        active = {
            cooldown = 30,
            duration = 4,
            multiplier = 4,
            sound = "dota/Items_bloodstone_cast.ogg", -- заменено
            spell_lifesteal_active = true,
        },
        rarity = "epic",
        crafted = true,
    },
}

-- =========================================================
-- УТИЛИТЫ
-- =========================================================
function EQUIPMENT.GetDef(classname)
    return EQUIPMENT.Definitions[classname]
end

function EQUIPMENT.ComputeBuffs(equipped)
    local total = {
        health = 0, armor = 0, speed = 0, damage = 0, mana = 0,
        -- Дополнительные агрегаты (для UI):
        regen        = 0,   -- % от max HP в секунду
        regen_flat   = 0,   -- плоский HP/сек
        armor_regen  = 0,   -- armor/сек до порога
        block        = 0,   -- средний блок (amount × chance)
        block_flat   = 0,   -- «сырой» amount лучшего блока
        block_chance = 0,   -- шанс лучшего блока
		evasion      = 0,   -- % уклонения (складывается)
        true_strike  = 0,   -- % пробития уклонения (берём лучший)
        lifesteal    = 0,   -- % (лучший)
        spell_lifesteal = 0,-- % (лучший)
        crit_chance  = 0,   -- шанс лучшего крита
        crit_multi   = 1,   -- множитель лучшего крита
        bash_chance  = 0,   -- шанс лучшего баша
        radiance_dmg = 0,   -- урон ауры Radiance
        mana_burn    = 0,   -- мана-берн
        gold_per_sec = 0,   -- пассивное золото/сек
        tp_cd_reduce = 0,   -- сек снятия с КД телепорта
        damage_pen   = 0,   -- штраф к урону (Imp Claw)
        creep_bonus  = 0,   -- бонус по крипам
		 mana_regen = 0,
    }
    if not equipped then return total end

    for _, classname in pairs(equipped) do
        local def = EQUIPMENT.Definitions[classname]
        if not def then continue end

        -- 1) Основные баффы (buffs.*)
        if def.buffs then
            for k, v in pairs(def.buffs) do
                total[k] = (total[k] or 0) + v
            end
        end

        -- 2) Регены
        if def.regen and def.regen > 0 then
            total.regen = total.regen + def.regen
        end
        if def.regen_flat and def.regen_flat > 0 then
            total.regen_flat = total.regen_flat + def.regen_flat
        end

        -- 3) Восстановление брони
        if def.regen_armor_flat and def.regen_armor_flat > 0 then
            total.armor_regen = total.armor_regen + def.regen_armor_flat
        end

        -- 4) Damage block (Vanguard / Crimson Guard) — берём ЛУЧШИЙ,
        --    но для сводки показываем «сырой amount × шанс»
        if def.damage_block then
            local b = def.damage_block
            local a = (b.amount or 0) * (b.chance or 0)
            if a > total.block then
                total.block        = a
                total.block_flat   = b.amount or 0
                total.block_chance = b.chance or 0
            end
        end

        -- 5) Lifesteal / spell lifesteal — лучший
        if def.lifesteal and (def.lifesteal.percent or 0) > total.lifesteal then
            total.lifesteal = def.lifesteal.percent
        end
        if def.spell_lifesteal and (def.spell_lifesteal.percent or 0) > total.spell_lifesteal then
            total.spell_lifesteal = def.spell_lifesteal.percent
        end

        -- 6) Крит — лучший
        if def.crit then
            local c = def.crit.chance or 0
            local m = def.crit.multi  or 1
            if c > total.crit_chance
                or (c == total.crit_chance and m > total.crit_multi) then
                total.crit_chance = c
                total.crit_multi  = m
            end
        end

        -- 7) Баш
        if def.bash and (def.bash.chance or 0) > total.bash_chance then
            total.bash_chance = def.bash.chance
        end

        -- 8) Radiance aura
        if def.radiance and (def.radiance.damage or 0) > total.radiance_dmg then
            total.radiance_dmg = def.radiance.damage
        end

        -- 9) Mana burn
        if def.mana_burn and def.mana_burn > 0 then
            total.mana_burn = total.mana_burn + def.mana_burn
        end

        -- 10) Gold per second
        if def.gold_per_second and def.gold_per_second > 0 then
            total.gold_per_sec = total.gold_per_sec + def.gold_per_second
        end

        -- 11) Снижение КД телепорта
        if def.teleport_cd_reduction and def.teleport_cd_reduction > 0 then
            total.tp_cd_reduce = total.tp_cd_reduce + def.teleport_cd_reduction
        end

        -- 12) Штраф к урону (Imp Claw, Philosopher's Stone)
        if def.damage_penalty and def.damage_penalty > 0 then
            total.damage_pen = total.damage_pen + def.damage_penalty
        end
		        -- Уклонение (складывается по формуле 1 - (1-a)(1-b)...)
        if def.evasion and def.evasion > 0 then
            local cur = total.evasion / 100
            local add = def.evasion / 100
            total.evasion = (1 - (1 - cur) * (1 - add)) * 100
        end

        -- True Strike — берём ЛУЧШИЙ (не складываем)
        if def.true_strike and def.true_strike > total.true_strike then
            total.true_strike = def.true_strike
        end
		        -- 12) Реген маны (Ring of Basilius и т.п.)
        if def.mana_regen_per_sec and def.mana_regen_per_sec > 0 then
            total.mana_regen = (total.mana_regen or 0) + def.mana_regen_per_sec
        end
        -- 13) Бонус по крипам (Quelling Blade / Battle Fury)
        if def.creep_bonus and def.creep_bonus > 0 then
            total.creep_bonus = total.creep_bonus + def.creep_bonus
        end
    end

    return total
end

EQUIPMENT.RARITY_COLORS = {
    common    = Color(200, 200, 200),
    uncommon  = Color(80, 200, 80),
    rare      = Color(80, 150, 255),
    epic      = Color(200, 100, 255),
    legendary = Color(255, 180, 50),
}

-- =========================================================
-- МАГАЗИН: цены предметов
-- =========================================================
EQUIPMENT.ShopPrices = {
    ["dagon"] = 300,
	["dagon_2"] = 450,
	["dagon_3"] = 600,
	["dagon_4"] = 750,
	["dagon_5"] = 900,
    ["gleipnir"] = 450,
	["arcane_boots"] = 100,
	 ["arcane_ring"]       = 50,
    ["mekansm"]           = 150,
    ["guardian_greaves"]  = 250,
    ["force_staff"]       = 125,
    ["force_boots"]       = 200,
    ["hurricane_pike"]    = 225,
	["crimson_guard"] = 225,
	    ["talisman_of_evasion"] = 150,
		  ["butterfly"] = 375,
	["crystalys"] = 175,
    ["daedalus"]  = 375,
	    ["quelling_blade"] = 50,
    ["battle_fury"]    = 325,
	    ["radiance"]   = 350,
    ["manta_style"] = 275,
	    ["skull_basher"]   = 250,
		    ["divine_rapier"] = 550,
    ["abyssal_blade"]  = 450,
    ["morbid_mask"]    = 150,
    ["satanic"]        = 400,
	    ["desolator"] = 325,
		    ["shadow_blade"] = 200,
    ["silver_edge"]  = 325,
	    ["orb_of_blight"]  = 100,

	    ["wind_lace"]      = 50,
    ["black_king_bar"] = 350,
    ["octarine_core"] = 400,
    ["hand_of_midas"] = 250,
    ["ghost_scepter"] = 200,
    ["ethereal_blade"] = 450,
    ["nullifier"] = 400,
    ["blink_dagger"]   = 250,
    ["euls_scepter_of_divinity"] = 250,
    ["wind_waker"] = 450,
    ["arcane_blink"] = 500,
    ["swift_blink"] = 500,
    ["overwhelming_blink"] = 500,
    ["orb_of_frost"]   = 100,
    ["orb_of_venom"]   = 100,
	    ["blade_mail"] = 200,
    ["buckler"] = 100,
    ["diffusal_blade"] = 200,
    ["oblivion_staff"] = 150,
    ["javelin"] = 75,
    ["assault_cuirass"] = 300,
    ["disperser"] = 300,
    ["rod_of_atos"] = 250,
    ["orchid_malevolence"] = 300,
    ["bloodthorn"] = 450,
	    ["monkey_king_bar"] = 300,
		    ["voodoo_mask"] = 100,
    ["bloodstone"] = 450,
	    ["boots_of_speed"]   = 50,
    ["phase_boots"]      = 150,
    ["power_treads"]     = 150,
    ["tranquil_boots"]   = 150,
    ["boots_of_travel"]  = 250,
    ["boots_of_travel_2"] = 450,
	    ["vanguard"] = 100,
		    ["ring_of_aquila"]    = 75,
					    ["heart_of_tarrasque"]    = 350,
						["orb_of_corrosion"]   = 125, 
							["linken_sphere"]   = 300, 
    ["ring_of_basilius"]  = 75,
    ["vladmirs_offering"] = 400, -- Morbid Mask 150 + Ring of Basilius 75 + Buckler 100 + recipe 75
    ["ristuls_devotion"] = 575, -- Vladmir's Offering 400 + Voodoo Mask 100 + recipe 75
    ["blast_rig"] = 250, -- neutral epic
    ["aviana_feather"] = 250, -- neutral epic
    ["imp_claw"] = 200, -- neutral rare
    ["philosophers_stone"] = 250, -- neutral epic
    ["weighted_dice"] = 250, -- neutral epic
    ["orb_of_destruction"] = 200, -- neutral rare
    ["essence_ring"]      = 125,
    ["giants_ring"]       = 175,
	    ["armlet_of_mordiggian"] = 200,
		   ["sabatons_of_mordiggian"] = 450,
}

-- Какие роли могут покупать экипировку
EQUIPMENT.RoleAllowed = {
    carry    = { helmet = true, amulet = true, chest = true, gloves = true, accessory = true, boots = true, weapon = true, offhand = true, ring = true },
    mid      = { helmet = true, amulet = true, chest = true, gloves = true, accessory = true, boots = true, weapon = true, offhand = true, ring = true },
    support  = { helmet = true, amulet = true, chest = true, gloves = true, accessory = true, boots = true, weapon = true, offhand = true, ring = true },
    hardlane = { helmet = true, amulet = true, chest = true, gloves = true, accessory = true, boots = true, weapon = true, offhand = true, ring = true },
}

-- Список для UI-магазина: { class, name, slot, rarity, price }
function EQUIPMENT.GetShopList()
    local list = {}
    for classname, def in pairs(EQUIPMENT.Definitions) do
        list[#list + 1] = {
            class = classname,
            name = def.name,
            slot = def.slot,
            rarity = def.rarity,
            price = EQUIPMENT.ShopPrices[classname] or 100,
            desc = def.desc,
        }
    end
    table.sort(list, function(a, b)
        if a.slot ~= b.slot then return a.slot < b.slot end
        return a.name < b.name
    end)
    return list
end
-- Список активных предметов в equipped (только с полем active)
function EQUIPMENT.GetActiveItems(equipped)
    local list = {}
    if not equipped then return list end
    for slot, classname in pairs(equipped) do
        local def = EQUIPMENT.Definitions[classname]
        if def and def.active then
            list[#list + 1] = { slot = slot, class = classname, def = def }
        end
    end
    return list
end
function EQUIPMENT.CanRoleBuy(role, slotDef)
    if not role then return false end
    local allowed = EQUIPMENT.RoleAllowed[role]
    if not allowed then return false end
    return allowed[slotDef] == true
end