BOOK_DOTA = BOOK_DOTA or {}

BOOK_DOTA.Levels = BOOK_DOTA.Levels or {}

-- Максимальный уровень
BOOK_DOTA.Levels.MAX_LEVEL = 30

-- =========================================================
-- Кривая опыта: сколько НУЖНО добрать ДО следующего уровня.
-- Индекс = текущий уровень (1..29). Индекс 30 = nil (кап).
-- =========================================================
BOOK_DOTA.Levels.XP_TO_NEXT = {
    [1]  = 240,
    [2]  = 400,
    [3]  = 520,
    [4]  = 600,
    [5]  = 680,
    [6]  = 760,
    [7]  = 800,
    [8]  = 900,
    [9]  = 1000,
    [10] = 1100,
    [11] = 1200,
    [12] = 1300,
    [13] = 1400,
    [14] = 1500,
    [15] = 1600,
    [16] = 1700,
    [17] = 1800,
    [18] = 1900,
    [19] = 2000,
    [20] = 2200,
    [21] = 2400,
    [22] = 2600,
    [23] = 2800,
    [24] = 3000,
    [25] = 4000,
    [26] = 5000,
    [27] = 6000,
    [28] = 7000,
    [29] = 7500,
}

-- Суммарный XP для достижения уровня N (пре-считаем на загрузке)
BOOK_DOTA.Levels.XP_TOTAL = { [1] = 0 }
do
    local acc = 0
    for lvl = 1, BOOK_DOTA.Levels.MAX_LEVEL - 1 do
        acc = acc + (BOOK_DOTA.Levels.XP_TO_NEXT[lvl] or 0)
        BOOK_DOTA.Levels.XP_TOTAL[lvl + 1] = acc
    end
end

-- =========================================================
-- Бонусы за уровень по ролям (за КАЖДЫЙ уровень свыше 1).
-- Значения балансируй сам.
-- =========================================================
BOOK_DOTA.Levels.PER_LEVEL = {
    carry    = { health = 2, mana = 1, armor = 4, damage = 1 },
    mid      = { health = 2, mana = 3, armor = 1, damage = 1 },
    support  = { health = 2, mana = 4, armor = 1, damage = 0 },
    hardlane = { health = 3, mana = 2, armor = 3, damage = 0.5 },
}

-- Радиус шаринга опыта (союзники рядом с местом смерти получают XP)
BOOK_DOTA.Levels.XP_SHARE_RADIUS = 1000

-- Сколько опыта даёт смерть героя (по уровням жертвы).
-- Индекс = уровень жертвы. Для >30 — берём 30.
-- =========================================================
-- Опыт за убийство героя (формула из Dota 2):
--   BaseXP = (100 + 0.13 * XP_жертвы) / n
--   StreakXP = f(streak) * level_жертвы
--   TotalXP = BaseXP + StreakXP
-- =========================================================

-- Коэффициенты бонусного опыта за серию убийств жертвы.
-- Индекс = длина серии жертвы (lifeKills). 0/1/2 — без бонуса.
-- Для 10+ — берём 110.
BOOK_DOTA.Levels.STREAK_XP_COEF = {
    [0]  = 0,
    [1]  = 0,
    [2]  = 0,
    [3]  = 13.75,
    [4]  = 20,
    [5]  = 28.75,
    [6]  = 40,
    [7]  = 53.75,
    [8]  = 70,
    [9]  = 88.75,
    [10] = 110,
}

function BOOK_DOTA.Levels.GetStreakXpCoef(streak)
    streak = math.max(0, math.floor(streak or 0))
    if streak >= 10 then return 110 end
    return BOOK_DOTA.Levels.STREAK_XP_COEF[streak] or 0
end

-- Базовый опыт за убийство героя (до деления на n союзников).
-- xpVictim — суммарный опыт, накопленный жертвой (data.xpTotal).
function BOOK_DOTA.Levels.GetBaseHeroKillXp(xpVictim)
    xpVictim = math.max(0, tonumber(xpVictim) or 0)
    return 100 + 0.13 * xpVictim
end

-- Полный XP за убийство героя (base + streak), ещё ДО деления на n.
function BOOK_DOTA.Levels.GetHeroKillXp(xpVictim, victimLevel, victimStreak)
    local base = BOOK_DOTA.Levels.GetBaseHeroKillXp(xpVictim)
    local coef = BOOK_DOTA.Levels.GetStreakXpCoef(victimStreak)
    local streakXp = coef * math.max(1, victimLevel or 1)
    return base + streakXp
end

-- Множитель XP, если жертва сильно "отстаёт" от убийцы (catch-up).
BOOK_DOTA.Levels.XP_CATCHUP_ENABLED = false

-- =========================================================
-- Хелперы
-- =========================================================
function BOOK_DOTA.Levels.GetXpToNext(level)
    if level >= BOOK_DOTA.Levels.MAX_LEVEL then return nil end
    return BOOK_DOTA.Levels.XP_TO_NEXT[level] or 0
end

function BOOK_DOTA.Levels.GetXpTotalForLevel(level)
    level = math.Clamp(level, 1, BOOK_DOTA.Levels.MAX_LEVEL)
    return BOOK_DOTA.Levels.XP_TOTAL[level] or 0
end


function BOOK_DOTA.Levels.GetPerLevel(role)
    return BOOK_DOTA.Levels.PER_LEVEL[role]
        or BOOK_DOTA.Levels.PER_LEVEL.carry
        or { health = 2, mana = 2, armor = 1, damage = 1 }
end

-- Суммарные бонусы от уровня (level 1 = 0 бонусов)
function BOOK_DOTA.Levels.GetBonuses(role, level)
    level = math.Clamp(level or 1, 1, BOOK_DOTA.Levels.MAX_LEVEL)
    local n = level - 1
    if n <= 0 then
        return { health = 0, mana = 0, armor = 0, damage = 0 }
    end
    local per = BOOK_DOTA.Levels.GetPerLevel(role)
    return {
        health = (per.health or 0) * n,
        mana   = (per.mana   or 0) * n,
        armor  = (per.armor  or 0) * n,
        damage = (per.damage or 0) * n,
    }
end

-- =========================================================
-- Хелпер: получить бонусы уровня в формате buffs (для EQUIPMENT)
-- Возвращает таблицу с полями health/armor/speed/damage/mana.
-- speed = 0 (уровень не даёт скорость, но форма совпадает с предметами).
-- =========================================================
function BOOK_DOTA.Levels.GetBuffsForPlayer(ply)
    local empty = { health = 0, armor = 0, speed = 0, damage = 0, mana = 0 }
    if not IsValid(ply) then return empty end

    local data = BOOK_DOTA.State
        and BOOK_DOTA.State.players
        and BOOK_DOTA.State.players[ply:SteamID64()]
    if not data or not data.role then return empty end

    local bonuses = BOOK_DOTA.Levels.GetBonuses(data.role, data.level or 1)
    return {
        health = bonuses.health or 0,
        armor  = bonuses.armor  or 0,
        speed  = 0,
        damage = bonuses.damage or 0,
        mana   = bonuses.mana   or 0,
    }
end