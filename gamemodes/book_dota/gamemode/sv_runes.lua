BOOK_DOTA = BOOK_DOTA or {}

-- =========================================================
-- Обёртки над HUD-эффектами (lotb_effects_net.lua)
-- Если файл не подключён — тихо работаем без HUD.
-- =========================================================
local function ShowRuneEffect(ply, runeId, def, duration)
    if type(ApplyBookEffect) ~= "function" then return end
    if not IsValid(ply) or not duration or duration <= 0 then return end
    ApplyBookEffect(ply, "rune_" .. runeId, def.name, duration, def.color)
end

local function HideRuneEffect(ply, runeId)
    if type(RemoveBookEffect) ~= "function" then return end
    if not IsValid(ply) then return end
    RemoveBookEffect(ply, "rune_" .. runeId)
end

-- =========================================================
-- Применение эффекта руны
-- =========================================================
function BOOK_DOTA:ApplyRune(ply, runeId)
    if not IsValid(ply) or not ply:Alive() then return end
    local def = BOOK_DOTA.Runes.TYPES[runeId]
    if not def then return end

    -- Таблица звуков подбора
    local runeSounds = {
        haste    = "dota/Items_rune_haste.ogg",
        regen    = "dota/Items_rune_regen.ogg",
        arcane   = "dota/Items_rune_arcane.ogg",
        dd       = "dota/Items_rune_dd.ogg",
        bounty   = "dota/Items_rune_bounty.ogg",
        invis    = "dota/Items_rune_invis.ogg",
        illusion = "dota/Items_rune_illusion.ogg",
    }

    local soundPath = runeSounds[runeId] or "dota/rune_pickup.ogg"
    ply:EmitSound(soundPath, 100, 100)
    
    ply:ChatPrint("You picked up " .. def.name .. " rune!")

    local dur = def.duration or 0

    -- =========================================================
    -- HASTE (20s): +50% скорости
    --   Скорость управляется тикером Equip_DynamicSpeed через
    --   ply._HasteUntil (см. RecomputeSpeed в sv_lotb_equipment.lua).
    --   Здесь только продлеваем таймер и обновляем HUD.
    -- =========================================================
    if runeId == "haste" then
        ply._HasteUntil = CurTime() + dur

        -- Мгновенный отклик, чтобы не ждать следующего тика (0.25с)
        if EQUIPMENT and EQUIPMENT.RecomputeSpeed then
            EQUIPMENT.RecomputeSpeed(ply)
        end

        ShowRuneEffect(ply, "haste", def, dur)
        timer.Simple(dur, function()
            if not IsValid(ply) then return end
            -- Если таймер успел продлиться другим подбором — этот вызов устарел
            if not ply._HasteUntil or CurTime() < ply._HasteUntil - 0.1 then return end
            ply._HasteUntil = nil

            -- Мгновенный откат скорости
            if EQUIPMENT and EQUIPMENT.RecomputeSpeed then
                EQUIPMENT.RecomputeSpeed(ply)
            end
            HideRuneEffect(ply, "haste")
        end)

    -- =========================================================
    -- REGEN (10s): тиковое восстановление HP
    -- =========================================================
    elseif runeId == "regen" then
        local maxHp  = ply:GetMaxHealth()
        local ticks  = 20
        local amount = math.ceil(maxHp / ticks)
        local name   = "BookDota_RuneRegen_" .. ply:SteamID64()
        timer.Remove(name)
        timer.Create(name, dur / ticks, ticks, function()
            if not IsValid(ply) or not ply:Alive() then
                timer.Remove(name)
                return
            end
            ply:SetHealth(math.min(ply:Health() + amount, maxHp))
        end)

        ShowRuneEffect(ply, "regen", def, dur)
        timer.Simple(dur, function()
            if IsValid(ply) then HideRuneEffect(ply, "regen") end
        end)

    -- =========================================================
    -- ARCANE: инстант. HUD не нужен.
    -- =========================================================
    elseif runeId == "arcane" then
        local data = BOOK_DOTA.State and BOOK_DOTA.State.players[ply:SteamID64()]
        if data then
            local stats = BOOK_DOTA.GetRoleStats and BOOK_DOTA.GetRoleStats(data.role) or {}
            ply:SetAmmo(stats.manaAmmo or 100, "book_mana")
        end
        ply.EquipActiveCdEnd = 0

    -- =========================================================
    -- DOUBLE DAMAGE (20s): флаг, применяется в Equip_DamageBonus
    -- =========================================================
    elseif runeId == "dd" then
        ply._DoubleDamageUntil = CurTime() + dur
        ShowRuneEffect(ply, "dd", def, dur)
        timer.Simple(dur, function()
            if not IsValid(ply) then return end
            if ply._DoubleDamageUntil and CurTime() >= ply._DoubleDamageUntil - 0.1 then
                ply._DoubleDamageUntil = nil
                HideRuneEffect(ply, "dd")
            end
        end)

    -- =========================================================
    -- BOUNTY: инстант. HUD не нужен.
    -- =========================================================
    elseif runeId == "bounty" then
        local data = BOOK_DOTA.State and BOOK_DOTA.State.players[ply:SteamID64()]
        if data then
            local minutes = BOOK_DOTA.State.matchStart and
                math.max(0, math.floor((CurTime() - BOOK_DOTA.State.matchStart) / 60)) or 0
            local gold = 20 + minutes * 5
            data.gold = (data.gold or 0) + gold
            ply:ChatPrint("Bounty! +" .. gold .. " gold")
        end

    -- =========================================================
    -- INVIS (15s): невидимость, снимается при атаке
    -- =========================================================
    elseif runeId == "invis" then
        ply:SetNWBool("BookDota_Invis", true)
        ply:SetRenderMode(RENDERMODE_TRANSALPHA)
        ply:SetColor(Color(255, 255, 255, 40))

        ShowRuneEffect(ply, "invis", def, dur)
        timer.Simple(dur, function()
            if not IsValid(ply) then return end
            ply:SetNWBool("BookDota_Invis", false)
            ply:SetColor(Color(255, 255, 255, 255))
            ply:SetRenderMode(RENDERMODE_NORMAL)
            HideRuneEffect(ply, "invis")
        end)

    -- =========================================================
    -- ILLUSION: 0.15s инвулн + 2 иллюзии на 10s. HUD показывает время жизни иллюзий.
    -- =========================================================
    elseif runeId == "illusion" then
        if def.invulnTime and def.invulnTime > 0 then
            local oldGod = ply:HasGodMode()
            ply:GodEnable()
            ply._MantaInvuln = true
            timer.Simple(def.invulnTime, function()
                if not IsValid(ply) then return end
                if not ply._MantaInvuln then return end
                ply._MantaInvuln = nil
                if not oldGod then ply:GodDisable() end
            end)
        end

        local myPos   = ply:GetPos()
        local myAng   = Angle(0, ply:EyeAngles().y, 0)
        local right   = ply:GetRight()
        local forward = ply:GetForward()

        local offsets = {
            right * 60  + forward * 10,
            -right * 60 + forward * 10,
        }

        local life  = def.illusionLife or 10
        local count = math.min(def.illusionCount or 2, #offsets)

        for i = 1, count do
            local spawnPos = myPos + offsets[i]
            local skel = ents.Create("npc_blademaster")
            if IsValid(skel) then
                skel:SetPos(spawnPos + Vector(0, 0, 5))
                skel:SetAngles(myAng)
                skel.OwnerPlayer = ply
                skel:Spawn()
                skel:Activate()

                timer.Simple(life, function()
                    if IsValid(skel) then
                        skel:RemoveMinion()
                    end
                end)

                local eff = EffectData()
                eff:SetOrigin(spawnPos + Vector(0, 0, 40))
                eff:SetScale(2)
                eff:SetColor(200)
                util.Effect("cball_explode", eff, true, true)
            end
        end

        -- HUD: показываем длительность жизни иллюзий
        ShowRuneEffect(ply, "illusion", def, life)
        timer.Simple(life, function()
            if IsValid(ply) then HideRuneEffect(ply, "illusion") end
        end)
    end

end

-- =========================================================
-- Invisibility снимается при атаке
-- =========================================================
hook.Add("PlayerFireBullets", "BookDota_Rune_InvisReveal", function(ply)
    if ply:GetNWBool("BookDota_Invis", false) then
        ply:SetNWBool("BookDota_Invis", false)
        ply:SetColor(Color(255, 255, 255, 255))
        ply:SetRenderMode(RENDERMODE_NORMAL)
        HideRuneEffect(ply, "invis")
    end
end)

-- =========================================================
-- Сброс на смерть: чистим ВСЕ руны — и флаги, и HUD
-- =========================================================
hook.Add("PlayerDeath", "BookDota_Rune_ResetOnDeath", function(ply)
    ply:SetNWBool("BookDota_Invis", false)

    ply._DoubleDamageUntil = nil
    ply._HasteUntil        = nil
    -- _HasteBaseW / _HasteBaseR больше не используются

    -- Мгновенный откат скорости при смерти (если Haste был активен)
    if EQUIPMENT and EQUIPMENT.RecomputeSpeed then
        EQUIPMENT.RecomputeSpeed(ply)
    end

    HideRuneEffect(ply, "haste")
    HideRuneEffect(ply, "regen")
    HideRuneEffect(ply, "dd")
    HideRuneEffect(ply, "invis")
    HideRuneEffect(ply, "illusion")
end)