BOOK_DOTA = BOOK_DOTA or {}

-- =========================================================
-- Хранилище: [steamid жертвы] = { [steamid ассистера] = time }
-- =========================================================
local DAMAGE_TRACKER = {}

local ASSIST_WINDOW  = (BOOK_DOTA.CONFIG and BOOK_DOTA.CONFIG.ASSIST_WINDOW)  or 30
local ASSIST_GOLD    = (BOOK_DOTA.CONFIG and BOOK_DOTA.CONFIG.ASSIST_BASE_GOLD) or 5
local ASSIST_PERCENT = (BOOK_DOTA.CONFIG and BOOK_DOTA.CONFIG.ASSIST_GOLD_SHARE) or 0.25

local function GetData(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return nil end
    return BOOK_DOTA.State.players[ply:SteamID64()]
end

local function SameTeam(a, b)
    local da, db = GetData(a), GetData(b)
    if not da or not db then return false end
    if not da.team or not db.team then return false end
    return da.team == db.team
end

-- =========================================================
-- 1. Трекаем урон
-- =========================================================
hook.Add("EntityTakeDamage", "BookDota_AssistTracker", function(target, dmg)
    if not IsValid(target) or not target:IsPlayer() then return end
    if BOOK_DOTA.State.phase ~= "battle" then return end

    local attacker = dmg:GetAttacker()
    if not IsValid(attacker) or not attacker:IsPlayer() then return end
    if attacker == target then return end
    if dmg:GetDamage() <= 0 then return end

    -- Только между врагами
    if SameTeam(target, attacker) then return end

    local victimSid = target:SteamID64()
    local attackerSid = attacker:SteamID64()

    DAMAGE_TRACKER[victimSid] = DAMAGE_TRACKER[victimSid] or {}
    DAMAGE_TRACKER[victimSid][attackerSid] = CurTime()
end)

-- =========================================================
-- 2. Сбор ассистентов (вызывается из основного хука смерти)
--    Возвращает массив steamid тех, кто ассистил
-- =========================================================
function BOOK_DOTA:CollectAssists(victim, killer)
    if not IsValid(victim) then return {} end

    local victimSid = victim:SteamID64()
    local entries = DAMAGE_TRACKER[victimSid]
    if not entries then return {} end

    local now = CurTime()
    local victimData = GetData(victim)
    if not victimData or not victimData.team then
        DAMAGE_TRACKER[victimSid] = nil
        return {}
    end

    local result = {}

    for sid, t in pairs(entries) do
        -- окно
        if now - t <= ASSIST_WINDOW then
            -- не киллер
            local isKiller = IsValid(killer) and killer:SteamID64() == sid

            if not isKiller then
                -- ассистер должен быть валиден, жив и в команде киллера
                local assistPly = player.GetBySteamID64(sid)
                if IsValid(assistPly) and assistPly:Alive() then
                    local ad = GetData(assistPly)
                    if ad and ad.team and ad.team == victimData.team
                        and killer and killer:IsPlayer() then
                        -- команда ассистера должна совпадать с командой киллера
                        local kd = GetData(killer)
                        if kd and kd.team and ad.team ~= kd.team then
                            -- ассистер из команды жертвы — не считается (бывает у френдли-фаера, но у нас его нет — на всякий случай)
                        else
                            result[#result + 1] = assistPly
                        end
                    else
                        result[#result + 1] = assistPly
                    end
                end
            end
        end
    end

    DAMAGE_TRACKER[victimSid] = nil
    return result
end

-- =========================================================
-- 3. Начисление награды (вызывается из основного хука смерти)
--    Возвращает список начисленных (для KillFeed)
-- =========================================================
function BOOK_DOTA:AwardAssists(victim, killer, killerGold)
    if not IsValid(victim) or not IsValid(killer) then return {} end

    local assists = BOOK_DOTA:CollectAssists(victim, killer)
    if #assists == 0 then return {} end

    local bonusPerAssist = math.floor(killerGold * ASSIST_PERCENT)
    local totalPerAssist = ASSIST_GOLD + bonusPerAssist

    local awarded = {}

    for _, ply in ipairs(assists) do
        local data = GetData(ply)
        if not data then continue end

        data.assists = (data.assists or 0) + 1
        data.gold    = (data.gold or 0) + totalPerAssist

        if BOOK_DOTA and BOOK_DOTA.NotifyGoldGain then
            BOOK_DOTA:NotifyGoldGain(ply, totalPerAssist)
        end

        ply:EmitSound("dota/ui_coins.ogg", 75, 100)
        ply:ChatPrint(string.format("Assist: +%d gold", totalPerAssist))

        awarded[#awarded + 1] = {
            sid  = ply:SteamID64(),
            nick = ply:Nick(),
            gold = totalPerAssist,
        }
    end

    return awarded
end

-- =========================================================
-- 4. Чистка при дисконнекте и рестарте
-- =========================================================
hook.Add("PlayerDisconnected", "BookDota_AssistCleanup", function(ply)
    if not IsValid(ply) then return end
    local sid = ply:SteamID64()
    DAMAGE_TRACKER[sid] = nil
    for _, entries in pairs(DAMAGE_TRACKER) do
        entries[sid] = nil
    end
end)

hook.Add("Initialize", "BookDota_AssistReset", function()
    DAMAGE_TRACKER = {}
end)