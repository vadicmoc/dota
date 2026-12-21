BOOK_DOTA = BOOK_DOTA or {}

-- =========================================================
-- Фазы
-- =========================================================
BOOK_DOTA.DAYNIGHT_STATE = {
    NIGHT = 0,
    DAWN  = 1,
    DAY   = 2,
    DUSK  = 3,
}

-- =========================================================
-- Константы
-- =========================================================
BOOK_DOTA.DAYNIGHT_CONSTS = {
    TIME_NOON       = 12,
    TIME_MIDNIGHT   = 0,
    TIME_DAWN_START = 4,
    TIME_DAWN_END   = 6.5,
    TIME_DUSK_START = 19,
    TIME_DUSK_END   = 20.5,

    -- ↓ Уменьшили верхнюю границу: день теперь не «m» (максимум), а «j»
    STYLE_LOW       = string.byte("a"),
    STYLE_HIGH      = string.byte("j"),
}

-- =========================================================
-- Пресеты
-- =========================================================
BOOK_DOTA.DAYNIGHT_PRESETS = {
    DAWN      = 5.25,
    AFTERNOON = 14.0,
    DUSK      = 19.5,
    NIGHT     = 23.0,
    NOON      = 12.0,
    MIDNIGHT  = 0.0,
}

-- =========================================================
-- Тайминги
-- =========================================================
BOOK_DOTA.DAYNIGHT_TIMINGS = {
    CYCLE_DURATION  = 5 * 60,   -- 5 мин день + 5 мин ночь
    TRANSITION_TIME = 7,       -- 12 секунд на плавный переход (было 3)
}

-- =========================================================
-- ConVars
-- =========================================================
local CVAR_SHARED = bit.bor(FCVAR_ARCHIVE, FCVAR_GAMEDLL, FCVAR_REPLICATED)

daynight_enabled   = CreateConVar("daynight_enabled",   "1", CVAR_SHARED, "Enable Day & Night")
daynight_paused    = CreateConVar("daynight_paused",    "0", CVAR_SHARED, "Pause progression")
daynight_realtime  = CreateConVar("daynight_realtime",  "0", CVAR_SHARED, "Use server clock (unused)")

-- =========================================================
-- SkyPaint пресеты
--   DAY — сильно приглушён: небо темнее, bottom не белый,
--         солнце мягче, HDR меньше.
-- =========================================================
BOOK_DOTA.SKYPAINT = {
    [0] = { -- NIGHT
        TopColor      = Vector(0, 0, 0),
        BottomColor   = Vector(0.015, 0.02, 0.045),
        FadeBias      = 0.1,
        HDRScale      = 0.07,
        StarScale     = 1.50,
        StarFade      = 5.0,
        StarSpeed     = 0.01,
        DuskScale     = 0,
        DuskIntensity = 0,
        DuskColor     = Vector(1, 0.36, 0),
        SunColor      = Vector(0.83, 0.45, 0.11),
        SunSize       = 0.0,
    },
    [1] = { -- DAWN
        TopColor      = Vector(0.15, 0.30, 0.55),
        BottomColor   = Vector(0.45, 0.50, 0.55),
        FadeBias      = 1,
        HDRScale      = 0.24,
        StarScale     = 1.50,
        StarFade      = 1.0,
        StarSpeed     = 0.01,
        DuskScale     = 1,
        DuskIntensity = 1,
        DuskColor     = Vector(0.9, 0.25, 0.05),
        SunColor      = Vector(0.55, 0.30, 0.15),
        SunSize       = 0.04,
    },
    [2] = { -- DAY (приглушённый)
        TopColor      = Vector(0.18, 0.38, 0.72),   -- было (0.2, 0.49, 1) — темнее
        BottomColor   = Vector(0.62, 0.72, 0.82),   -- было (0.8, 1, 1) — серо-голубой
        FadeBias      = 1,
        HDRScale      = 0.20,                        -- было 0.26
        StarScale     = 1.50,
        StarFade      = 0,
        StarSpeed     = 0.01,
        DuskScale     = 1,
        DuskIntensity = 1,
        DuskColor     = Vector(1, 0.2, 0),
        SunColor      = Vector(0.75, 0.50, 0.20),   -- было (0.83, 0.45, 0.11)
        SunSize       = 0.015,                       -- было 0.02 — меньше и не пересвечивает
    },
    [3] = { -- DUSK
        TopColor      = Vector(0.20, 0.12, 0.08),
        BottomColor   = Vector(0.35, 0.10, 0.03),
        FadeBias      = 1,
        HDRScale      = 0.32,
        StarScale     = 1.50,
        StarFade      = 5.0,
        StarSpeed     = 0.01,
        DuskScale     = 1,
        DuskIntensity = 1.90,
        DuskColor     = Vector(0.65, 0.22, 0.03),
        SunColor      = Vector(0.85, 0.30, 0.05),
        SunSize       = 0.045,
    },
}

function BOOK_DOTA.LerpVector(t, a, b)
    return Vector(
        a.x + (b.x - a.x) * t,
        a.y + (b.y - a.y) * t,
        a.z + (b.z - a.z) * t
    )
end

-- =========================================================
-- Хелпер: проверка, ночь ли сейчас
-- =========================================================
function BOOK_DOTA.IsNight()
    local dn = BOOK_DOTA.DayNight
    local consts = BOOK_DOTA.DAYNIGHT_CONSTS
    if not dn or not consts or not dn.m_Time then return false end
    return dn.m_Time >= consts.TIME_DUSK_END or dn.m_Time < consts.TIME_DAWN_START
end
-- =========================================================
-- Ночь для СИСТЕМЫ СКОРОСТИ.
-- В фазах waiting/prep ночь НЕ даёт бонус скорости,
-- чтобы не было «рывка» при переходе prep → battle.
-- =========================================================
function BOOK_DOTA.IsNightForSpeed()
    local phase = BOOK_DOTA.State and BOOK_DOTA.State.phase
    if phase == "waiting" or phase == "prep" then
        return false
    end
    -- Первые 12с баттла — переходный период, бонус не применяем.
    local dn = BOOK_DOTA.DayNight
    local T = BOOK_DOTA.DAYNIGHT_TIMINGS
    if dn and T and (CurTime() - (dn.m_BlendStartTime or 0)) < (T.TRANSITION_TIME or 12) then
        return false
    end
    return BOOK_DOTA.IsNight()
end