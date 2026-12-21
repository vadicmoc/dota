BOOK_DOTA = BOOK_DOTA or {}
if not SERVER then return end

local STATE    = BOOK_DOTA.DAYNIGHT_STATE
local C        = BOOK_DOTA.DAYNIGHT_CONSTS
local SKY      = BOOK_DOTA.SKYPAINT
local LERP_VEC = BOOK_DOTA.LerpVector
local TIMINGS  = BOOK_DOTA.DAYNIGHT_TIMINGS
local PRESETS  = BOOK_DOTA.DAYNIGHT_PRESETS

util.AddNetworkString("BookDota_DayNightSync")
util.AddNetworkString("BookDota_DayNightCycle")
-- =========================================================
-- Состояние
-- =========================================================
local dn = {
    m_InitEntities = false,
    m_Time         = PRESETS.NIGHT,
    m_TargetTime   = PRESETS.NIGHT,
    m_LastPeriod   = STATE.NIGHT,
    m_LastStyle    = ".",
    m_Paused       = false,

    m_LightEnvironment = nil,
    m_EnvSun           = nil,
    m_EnvSkyPaint      = nil,

    m_BattleStartedAt = 0,
    m_IsBattle        = false,
    m_LastBlendTarget = PRESETS.NIGHT,
    m_BlendStartTime  = 0,
    m_BlendFromTime   = PRESETS.NIGHT,
}
BOOK_DOTA.DayNight = dn

-- =========================================================
-- LightStyle
-- =========================================================
local function LightStyle(style, force)
    style = tostring(style)
    if dn.m_LastStyle == style and not force then return end

    if IsValid(dn.m_LightEnvironment) then
        dn.m_LightEnvironment:Fire("FadeToPattern", style)
    else
        engine.LightStyle(0, style)
        timer.Simple(0.1, function()
            net.Start("BookDota_DayNightSync")
                net.WriteBool(true)
            net.Broadcast()
        end)
    end
-- После смены LightStyle
for _, ent in ipairs(ents.GetAll()) do
    if IsValid(ent) and ent:GetClass() ~= "worldspawn" then
        -- Пробуем разбудить физику, если она есть
        local phys = ent:GetPhysicsObject()
        if IsValid(phys) then
            phys:Wake()
            -- Можно попробовать легкий толчок или просто Wake
        end
        -- Для некоторых моделей может помочь принудительная смена цвета
        -- ent:SetColor(ent:GetColor()) 
    end
end
    dn.m_LastStyle = style
end

-- =========================================================
-- InitEntities
-- =========================================================
local function InitEntities()
    dn.m_LightEnvironment = ents.FindByClass("light_environment")[1]
    dn.m_EnvSun           = ents.FindByClass("env_sun")[1]
    dn.m_EnvSkyPaint      = ents.FindByClass("env_skypaint")[1]
-- Принудительно ставим скайбокс "painted", чтобы env_skypaint работал
if SERVER then
    RunConsoleCommand("sv_skyname", "painted")
end
    if not IsValid(dn.m_EnvSkyPaint) then
        dn.m_EnvSkyPaint = ents.Create("env_skypaint")
        if IsValid(dn.m_EnvSkyPaint) then
            dn.m_EnvSkyPaint:Spawn()
            dn.m_EnvSkyPaint:Activate()
        end
    end

    if IsValid(dn.m_EnvSkyPaint) then
        dn.m_EnvSkyPaint:SetStarTexture("skybox/starfield")
    end

    if IsValid(dn.m_LightEnvironment) then
        LightStyle("a", true)
    else
        C.STYLE_LOW = string.byte("b")
        LightStyle("b", true)
    end

    local oldCleanUp = game.CleanUpMap
    game.CleanUpMap = function(dontSend, ExtraFilters)
        ExtraFilters = ExtraFilters or {}
        table.insert(ExtraFilters, "env_skypaint")
        table.insert(ExtraFilters, "light_environment")
        oldCleanUp(dontSend or false, ExtraFilters)
    end

    dn.m_InitEntities = true
end

-- =========================================================
-- HandlePeriods
-- =========================================================
local function HandlePeriods()
    local t = dn.m_Time
    if t >= C.TIME_DUSK_END or t < C.TIME_DAWN_START then
        if dn.m_LastPeriod ~= STATE.NIGHT then
            if IsValid(dn.m_EnvSun) then dn.m_EnvSun:Fire("TurnOff", "", 0) end
            dn.m_LastPeriod = STATE.NIGHT
        end
    elseif t >= C.TIME_DUSK_START then
        if dn.m_LastPeriod ~= STATE.DUSK then
            dn.m_LastPeriod = STATE.DUSK
        end
    elseif t >= C.TIME_DAWN_END then
        if dn.m_LastPeriod ~= STATE.DAY then
            if IsValid(dn.m_EnvSun) then dn.m_EnvSun:Fire("TurnOn", "", 0) end
            dn.m_LastPeriod = STATE.DAY
        end
    elseif t >= C.TIME_DAWN_START then
        if dn.m_LastPeriod ~= STATE.DAWN then
            if IsValid(dn.m_EnvSun) then dn.m_EnvSun:Fire("TurnOn", "", 0) end
            dn.m_LastPeriod = STATE.DAWN
        end
    end
end

-- =========================================================
-- LightUpdate
-- =========================================================
local function LightUpdate()
    if GetGlobalBool("BookDota_DarkMoon", false) then
        LightStyle("a")
        return
    end

    local dawnMid = (C.TIME_DAWN_END + C.TIME_DAWN_START) / 2
    local duskMid = (C.TIME_DUSK_END + C.TIME_DUSK_START) / 2
    local t = dn.m_Time
    local frac = 0

    if t >= dawnMid and t < C.TIME_NOON then
        frac = math.EaseInOut((t - dawnMid) / (C.TIME_NOON - dawnMid), 0, 1)
    elseif t >= C.TIME_NOON and t < duskMid then
        frac = 1 - math.EaseInOut((t - C.TIME_NOON) / (duskMid - C.TIME_NOON), 1, 0)
    end

    local styleChar = string.char(math.floor(
        C.STYLE_LOW + (C.STYLE_HIGH - C.STYLE_LOW) * frac + 0.5
    ))
    LightStyle(styleChar)
end

-- =========================================================
-- SunUpdate
-- =========================================================
local function SunUpdate()
    if not IsValid(dn.m_EnvSun) then return end
    if GetGlobalBool("BookDota_DarkMoon", false) then
        dn.m_EnvSun:Fire("TurnOff", "", 0)
        return
    end
    local t = dn.m_Time

    if t >= C.TIME_DAWN_START and t <= C.TIME_DUSK_END then
        dn.m_EnvSun:Fire("TurnOn", "", 0)
        local sunFrac = 1 - ((t - C.TIME_DAWN_START) / (C.TIME_DUSK_END - C.TIME_DAWN_START))
        local angle = Angle(-180 * sunFrac, 15, 0)
        dn.m_EnvSun:SetKeyValue("sun_dir", tostring(angle:Forward()))
    else
        dn.m_EnvSun:Fire("TurnOff", "", 0)
    end
end

-- =========================================================
-- SkyPaintUpdate
-- =========================================================
local function SkyPaintUpdate()
    if not IsValid(dn.m_EnvSkyPaint) then return end

    if GetGlobalBool("BookDota_DarkMoon", false) then
        dn.m_EnvSkyPaint:SetTopColor(Vector(0, 0, 0))
        dn.m_EnvSkyPaint:SetBottomColor(Vector(0, 0, 0))
        dn.m_EnvSkyPaint:SetSunColor(Vector(0, 0, 0))
        dn.m_EnvSkyPaint:SetDuskColor(Vector(0, 0, 0))
        dn.m_EnvSkyPaint:SetFadeBias(0.1)
        dn.m_EnvSkyPaint:SetHDRScale(0)
        dn.m_EnvSkyPaint:SetDuskScale(0)
        dn.m_EnvSkyPaint:SetDuskIntensity(0)
        dn.m_EnvSkyPaint:SetSunSize(0)
        dn.m_EnvSkyPaint:SetStarFade(0)
        dn.m_EnvSkyPaint:SetStarScale(0)
        dn.m_EnvSkyPaint:SetStarSpeed(0)
        return
    end

    if IsValid(dn.m_EnvSun) then
        dn.m_EnvSkyPaint:SetSunNormal(dn.m_EnvSun:GetInternalVariable("m_vDirection"))
    end

    local cur, nxt = STATE.NIGHT, STATE.NIGHT
    local frac = 0
    local ease = 0.3
    local t = dn.m_Time
    local dawnMid = (C.TIME_DAWN_START + C.TIME_DAWN_END) / 2
    local duskMid = (C.TIME_DUSK_START + C.TIME_DUSK_END) / 2

    if t >= C.TIME_DAWN_START and t < dawnMid then
        cur, nxt = STATE.NIGHT, STATE.DAWN
        frac = math.EaseInOut((t - C.TIME_DAWN_START) / (dawnMid - C.TIME_DAWN_START), ease, ease)
    elseif t >= dawnMid and t < C.TIME_DAWN_END then
        cur, nxt = STATE.DAWN, STATE.DAY
        frac = math.EaseInOut((t - dawnMid) / (C.TIME_DAWN_END - dawnMid), ease, ease)
    elseif t >= C.TIME_DAWN_END and t < C.TIME_DUSK_START then
        cur, nxt = STATE.DAY, STATE.DAY
        frac = 0
    elseif t >= C.TIME_DUSK_START and t < duskMid then
        cur, nxt = STATE.DAY, STATE.DUSK
        frac = math.EaseInOut((t - C.TIME_DUSK_START) / (duskMid - C.TIME_DUSK_START), ease, ease)
    elseif t >= duskMid and t < C.TIME_DUSK_END then
        cur, nxt = STATE.DUSK, STATE.NIGHT
        frac = math.EaseInOut((t - duskMid) / (C.TIME_DUSK_END - duskMid), ease, ease)
    end

    local a, b = SKY[cur], SKY[nxt]

    dn.m_EnvSkyPaint:SetTopColor(    LERP_VEC(frac, a.TopColor,    b.TopColor))
    dn.m_EnvSkyPaint:SetBottomColor( LERP_VEC(frac, a.BottomColor, b.BottomColor))
    dn.m_EnvSkyPaint:SetSunColor(    LERP_VEC(frac, a.SunColor,    b.SunColor))
    dn.m_EnvSkyPaint:SetDuskColor(   LERP_VEC(frac, a.DuskColor,   b.DuskColor))

    dn.m_EnvSkyPaint:SetFadeBias(     a.FadeBias      + (b.FadeBias      - a.FadeBias)      * frac)
    dn.m_EnvSkyPaint:SetHDRScale(     a.HDRScale      + (b.HDRScale      - a.HDRScale)      * frac)
    dn.m_EnvSkyPaint:SetDuskScale(    a.DuskScale     + (b.DuskScale     - a.DuskScale)     * frac)
    dn.m_EnvSkyPaint:SetDuskIntensity(a.DuskIntensity + (b.DuskIntensity - a.DuskIntensity) * frac)
    dn.m_EnvSkyPaint:SetSunSize(      a.SunSize       + (b.SunSize       - a.SunSize)       * frac)

    local starFade = (nxt == STATE.NIGHT) and b.StarFade or a.StarFade
    dn.m_EnvSkyPaint:SetStarFade(starFade)
    dn.m_EnvSkyPaint:SetStarScale(b.StarScale)
    dn.m_EnvSkyPaint:SetStarSpeed(b.StarSpeed)
end

-- =========================================================
-- StartBlend
-- =========================================================
local function StartBlend(targetTime)
    if dn.m_LastBlendTarget == targetTime then return end
    dn.m_LastBlendTarget = targetTime
    dn.m_BlendFromTime  = dn.m_Time
    dn.m_BlendStartTime = CurTime()
    dn.m_TargetTime     = targetTime
end

-- =========================================================
-- Think
-- =========================================================
hook.Add("Think", "BookDota_DayNightThink", function()
    if daynight_enabled:GetInt() < 1 then return end
    if not dn.m_InitEntities then InitEntities() end

    local phase = BOOK_DOTA.State and BOOK_DOTA.State.phase or "waiting"

    if phase == "waiting" or phase == "prep" or phase == "ended" then
        dn.m_IsBattle = false
        StartBlend(PRESETS.NIGHT)
    else
        local wasBattle = dn.m_IsBattle
        dn.m_IsBattle = true

        if not wasBattle then
            dn.m_BattleStartedAt = CurTime()
            StartBlend(PRESETS.NOON)
        else
            local elapsed  = CurTime() - dn.m_BattleStartedAt
            local cycleNum = math.floor(elapsed / TIMINGS.CYCLE_DURATION)
            local targetTime = (cycleNum % 2 == 0) and PRESETS.NOON or PRESETS.NIGHT
            StartBlend(targetTime)
        end
    end

    -- Плавный blend
    local blendElapsed = CurTime() - dn.m_BlendStartTime
    local blendFrac    = math.Clamp(blendElapsed / TIMINGS.TRANSITION_TIME, 0, 1)
    blendFrac          = math.EaseInOut(blendFrac, 0, 1)

    local from = dn.m_BlendFromTime
    local to   = dn.m_TargetTime
    local diff = to - from

    if math.abs(diff) > 12 then
        if diff > 0 then diff = diff - 24 else diff = diff + 24 end
    end

    dn.m_Time = (from + diff * blendFrac) % 24
    if dn.m_Time < 0 then dn.m_Time = dn.m_Time + 24 end

    SetGlobalFloat("daynight_time", dn.m_Time)

    HandlePeriods()
    LightUpdate()
    SunUpdate()
    SkyPaintUpdate()

   if CurTime() >= (dn._nextTimeSync or 0) then
        dn._nextTimeSync = CurTime() + 0.75

        net.Start("BookDota_DayNightSync")
            net.WriteBool(false)
            net.WriteFloat(dn.m_Time)
        net.Broadcast()
    end

    -- Параметры цикла меняются ещё реже — раз в секунду
    if CurTime() >= (dn._nextCycleSync or 0) then
        dn._nextCycleSync = CurTime() + 1.0

        net.Start("BookDota_DayNightCycle")
            net.WriteFloat(dn.m_BattleStartedAt or 0)
            net.WriteFloat(dn.m_BlendStartTime  or 0)
            net.WriteFloat(dn.m_BlendFromTime   or 0)
            net.WriteFloat(dn.m_TargetTime      or 0)
        net.Broadcast()
    end
end)

-- =========================================================
-- API
-- =========================================================
function BOOK_DOTA:DayNightGetTime() return dn.m_Time end

function BOOK_DOTA:DayNightSetTime(t)
    dn.m_Time       = math.Clamp(tonumber(t) or 0, 0, 24)
    dn.m_TargetTime = dn.m_Time
    dn.m_BlendStartTime  = CurTime()
    dn.m_BlendFromTime   = dn.m_Time
    dn.m_LastBlendTarget = dn.m_Time

    SetGlobalFloat("daynight_time", dn.m_Time)

    HandlePeriods()
    LightUpdate()
    SunUpdate()
    SkyPaintUpdate()
if CurTime() >= (dn._nextSync or 0) then
    dn._nextSync = CurTime() + 0.25
    net.Start("BookDota_DayNightSync")
        net.WriteBool(false)
        net.WriteFloat(dn.m_Time)
    net.Broadcast()
	end
end

-- =========================================================
-- Консольные команды
-- =========================================================
local function GuardAdmin(ply)
    if IsValid(ply) and not (ply:IsSuperAdmin() or ply:IsAdmin()) then
        ply:ChatPrint("[Dota] Admin only.")
        return false
    end
    return true
end

local function Notify(ply, msg)
    if IsValid(ply) then ply:PrintMessage(HUD_PRINTCONSOLE, msg) else print(msg) end
end

-- =========================================================
-- dota_phase — показать текущую фазу и оставшееся время
-- =========================================================
concommand.Add("dota_phase", function(ply)
    if not GuardAdmin(ply) then return end

    local S = BOOK_DOTA.State
    local phase = (S and S.phase) or "waiting"
    local now = CurTime()

    local text
    if phase == "waiting" then
        text = "[Dota] Phase: WAITING (no timer)"
    elseif phase == "prep" then
        local left = math.max(0, (S.phaseEnd or now) - now)
        text = string.format("[Dota] Phase: PREP (%.0fs left)", left)
    elseif phase == "battle" then
        local left = math.max(0, (S.phaseEnd or now) - now)
        local m = math.floor(left / 60)
        local s = math.floor(left % 60)
        text = string.format("[Dota] Phase: BATTLE (%02d:%02d left)", m, s)
    elseif phase == "ended" then
        text = "[Dota] Phase: ENDED"
    else
        text = "[Dota] Phase: " .. tostring(phase)
    end

    Notify(ply, text)
end)

-- =========================================================
-- dota_addtime <секунды> — добавить (или отнять) время фазы
--   Пример: dota_addtime 30   |   dota_addtime -10
-- =========================================================
concommand.Add("dota_addtime", function(ply, _, args)
    if not GuardAdmin(ply) then return end

    local amount = tonumber(args[1])
    if not amount then
        Notify(ply, "[Dota] Usage: dota_addtime <seconds>   (+ add / - subtract). Example: dota_addtime -30")
        return
    end
    amount = math.floor(amount)

    local ok, extra = BOOK_DOTA:ModifyPhaseTime(amount)
    if not ok then
        Notify(ply, "[Dota] " .. tostring(extra or "Failed."))
        return
    end

    local sign = amount >= 0 and "+" or ""
    Notify(ply, string.format(
        "[Dota] Phase time %s%ds → %ds left (phase: %s)",
        sign, amount, math.floor(extra), BOOK_DOTA.State.phase
    ))
end)

-- =========================================================
-- dota_time <phase|0..24> — установить время суток
--   Пример: dota_time day   |   dota_time night   |   dota_time 14.5
--   Фазы: day, noon, afternoon, dusk, night, midnight, dawn
-- =========================================================
concommand.Add("dota_time", function(ply, _, args)
    if not GuardAdmin(ply) then return end

    local raw = (args[1] or ""):lower()
    if raw == "" then
        Notify(ply, "[DayNight] Usage: dota_time <day|noon|afternoon|dusk|night|midnight|dawn|0..24>")
        return
    end

    local map = {
        day       = PRESETS.NOON,
        noon      = PRESETS.NOON,
        afternoon = PRESETS.AFTERNOON,
        dusk      = PRESETS.DUSK,
        night     = PRESETS.NIGHT,
        midnight  = PRESETS.MIDNIGHT,
        dawn      = PRESETS.DAWN,
    }

    local target = map[raw] or tonumber(raw)
    if not target then
        Notify(ply, "[DayNight] Unknown time: " .. raw)
        return
    end
    if target < 0 or target > 24 then
        Notify(ply, "[DayNight] Time must be in range 0..24.")
        return
    end

    BOOK_DOTA:DayNightSetTime(target)
    Notify(ply, string.format("[DayNight] Time → %.2fh", BOOK_DOTA:DayNightGetTime()))
end)

-- =========================================================
-- dota_night — мгновенно ночь
-- =========================================================
concommand.Add("dota_night", function(ply)
    if not GuardAdmin(ply) then return end
    BOOK_DOTA:DayNightSetTime(PRESETS.NIGHT)
    Notify(ply, string.format("[DayNight] Time → night (%.2fh)", PRESETS.NIGHT))
end)

-- =========================================================
-- dota_day — мгновенно день
-- =========================================================
concommand.Add("dota_day", function(ply)
    if not GuardAdmin(ply) then return end
    BOOK_DOTA:DayNightSetTime(PRESETS.NOON)
    Notify(ply, string.format("[DayNight] Time → day (%.2fh)", PRESETS.NOON))
end)

