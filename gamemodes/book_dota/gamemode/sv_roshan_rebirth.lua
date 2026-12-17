BOOK_DOTA = BOOK_DOTA or {}
util.AddNetworkString("BookDota_RoshanRebirthFX")

-- =========================================================
-- Хелпер: достаём базовый max HP роли
-- =========================================================
local function GetRoleBaseMaxHP(ply)
    local data = BOOK_DOTA.State
        and BOOK_DOTA.State.players
        and BOOK_DOTA.State.players[ply:SteamID64()]
    if not data or not data.role then return 100 end

    local stats = BOOK_DOTA.GetRoleStats and BOOK_DOTA.GetRoleStats(data.role)
    return (stats and stats.health) or 100
end

-- =========================================================
-- Константы
-- =========================================================
local GHOST_DURATION     = 3.0
local GHOST_ALPHA        = 160
local GHOST_SPEED_MULT   = 0.5

-- =========================================================
-- Начать «призрачную» фазу
-- =========================================================
local function StartGhostPhase(ply)
    if not IsValid(ply) then return end
    if not ply:Alive() then return end
    if ply._RoshanGhostActive then return end

    ply._RoshanGhostActive = true

    -- Неуязвимость
    ply._RoshanGhostGodMode = true
    if not ply:HasGodMode() then
        ply:GodEnable()
    end

    -- Прозрачность
    ply:SetRenderMode(RENDERMODE_TRANSALPHA)
    ply:SetColor(Color(100, 255, 100, GHOST_ALPHA))

    -- Скорость ×0.5 (сохраняем текущие)
    ply._RoshanGhostSavedWalk = ply:GetWalkSpeed()
    ply._RoshanGhostSavedRun  = ply:GetRunSpeed()
    ply:SetWalkSpeed(ply._RoshanGhostSavedWalk * GHOST_SPEED_MULT)
    ply:SetRunSpeed(ply._RoshanGhostSavedRun * GHOST_SPEED_MULT)

    -- Снимаем зажатые кнопки атаки (если игрок держал ЛКМ)
    ply:ConCommand("-attack")
    ply:ConCommand("-attack2")

    ply:ChatPrint("[Roshan] Ghost form: cannot attack for " .. GHOST_DURATION .. "s.")

    -- Эффект появления призрака
    local eff = EffectData()
    eff:SetOrigin(ply:WorldSpaceCenter())
    eff:SetScale(2.5)
    eff:SetColor(200)
    util.Effect("cball_explode", eff, true, true)

    -- Таймер завершения
    local sid = ply:SteamID64()
    local timerName = "BookDota_RoshanGhost_" .. sid
    timer.Remove(timerName)

    timer.Simple(GHOST_DURATION, function()
        if not IsValid(ply) then return end
        if not ply._RoshanGhostActive then return end

        ply._RoshanGhostActive = false

        -- Возвращаем прозрачность
        ply:SetRenderMode(RENDERMODE_NORMAL)
        ply:SetColor(Color(255, 255, 255, 255))

        -- Возвращаем скорость
        if ply._RoshanGhostSavedWalk then
            ply:SetWalkSpeed(ply._RoshanGhostSavedWalk)
        end
        if ply._RoshanGhostSavedRun then
            ply:SetRunSpeed(ply._RoshanGhostSavedRun)
        end
        ply._RoshanGhostSavedWalk = nil
        ply._RoshanGhostSavedRun  = nil

        -- Снимаем неуязвимость
        if ply._RoshanGhostGodMode then
            ply._RoshanGhostGodMode = nil
            ply:GodDisable()
        end

        -- === РЕБИРС ===
        local maxHp = math.max(ply:GetMaxHealth(), 1)
        ply:SetHealth(maxHp)

        ply:ChatPrint("Rebirth!")

        ply:EmitSound("dota/Music_stingers_reincarnate.ogg", 150, 100)

        net.Start("BookDota_RoshanRebirthFX")
            net.WriteEntity(ply)
        net.Broadcast()

        local eff2 = EffectData()
        eff2:SetOrigin(ply:WorldSpaceCenter())
        eff2:SetScale(3)
        eff2:SetColor(255)
        util.Effect("cball_explode", eff2, true, true)
    end)
end

-- =========================================================
-- Хук: смертельный урон с сердцем → запуск призрака
-- =========================================================
hook.Add("EntityTakeDamage", "BookDota_RoshanHeart_GhostTrigger", function(target, dmg)
    if not IsValid(target) or not target:IsPlayer() then return end
    if not target:Alive() then return end
    if target._RoshanGhostActive then
        dmg:SetDamage(0)
        dmg:SetDamageForce(Vector(0, 0, 0))
        return true
    end

    if not target:GetNWBool("HasRoshanHeart", false) then return end

    local newHP = target:Health() - dmg:GetDamage()
    if newHP > 0 then return end

    target:SetNWBool("HasRoshanHeart", false)
    dmg:SetDamage(0)
    dmg:SetDamageForce(Vector(0, 0, 0))

    StartGhostPhase(target)
    return true
end)

-- =========================================================
-- БЛОКИРОВКА АТАКИ / RELOAD В ФОРМЕ ПРИЗРАКА
--   Съедаем +attack / +attack2 / +reload через PlayerBindPress
-- =========================================================
hook.Add("PlayerBindPress", "BookDota_RoshanHeart_GhostBlockAttack", function(ply, bind, pressed)
    if not IsValid(ply) then return end
    if not ply._RoshanGhostActive then return end
    if not pressed then return end

    if bind == "+attack" or bind == "+attack2" or bind == "+reload" then
        return true
    end
end)

-- Страховка на уровне CreateMove: чистим IN_ATTACK/IN_ATTACK2/IN_RELOAD,
-- если игрок зажал кнопку ещё ДО входа в призрака
hook.Add("CreateMove", "BookDota_RoshanHeart_GhostBlockCreateMove", function(cmd)
    local ply = LocalPlayer and LocalPlayer()
    if not IsValid(ply) then return end
    if not ply._RoshanGhostActive then return end

    cmd:RemoveKey(IN_ATTACK)
    cmd:RemoveKey(IN_ATTACK2)
    cmd:RemoveKey(IN_RELOAD)
end)

-- =========================================================
-- Страховка: если игрок умер с сердцем (fallback)
-- =========================================================
hook.Add("PlayerDeath", "BookDota_RoshanHeart_Fallback", function(ply)
    if not IsValid(ply) then return end
    if not ply:GetNWBool("HasRoshanHeart", false) then return end

    ply:SetNWBool("HasRoshanHeart", false)

    timer.Simple(0.1, function()
        if not IsValid(ply) then return end
        if ply._RoshanGhostActive then return end

        if ply.Spawn then ply:Spawn() end

        local maxHp = math.max(ply:GetMaxHealth(), 1)
        ply:SetHealth(maxHp)

        net.Start("BookDota_RoshanRebirthFX")
            net.WriteEntity(ply)
        net.Broadcast()

        ply:ChatPrint("Rebirth!")
        ply:EmitSound("dota/Music_stingers_reincarnate.ogg", 150, 100)
    end)
end)

-- =========================================================
-- Защита от смерти во время призрака
-- =========================================================
hook.Add("PlayerDeath", "BookDota_RoshanHeart_GhostBlockDeath", function(ply)
    if not IsValid(ply) then return end
    if not ply._RoshanGhostActive then return end

    ply._RoshanGhostActive = false
    timer.Remove("BookDota_RoshanGhost_" .. ply:SteamID64())
end)

-- =========================================================
-- Сброс при респавне
-- =========================================================
hook.Add("PlayerSpawn", "BookDota_RoshanHeart_ResetOnSpawn", function(ply)
    if not IsValid(ply) then return end

    timer.Remove("BookDota_RoshanGhost_" .. ply:SteamID64())

    if ply._RoshanGhostActive then
        ply._RoshanGhostActive = false
        ply:SetRenderMode(RENDERMODE_NORMAL)
        ply:SetColor(Color(255, 255, 255, 255))

        if ply._RoshanGhostSavedWalk then ply:SetWalkSpeed(ply._RoshanGhostSavedWalk) end
        if ply._RoshanGhostSavedRun  then ply:SetRunSpeed(ply._RoshanGhostSavedRun)  end
        ply._RoshanGhostSavedWalk = nil
        ply._RoshanGhostSavedRun  = nil
    end

    if ply._RoshanGhostGodMode then
        ply._RoshanGhostGodMode = nil
    end
end)

-- =========================================================
-- Чистка при дисконнекте
-- =========================================================
hook.Add("PlayerDisconnected", "BookDota_RoshanHeart_Cleanup", function(ply)
    if not IsValid(ply) then return end
    timer.Remove("BookDota_RoshanGhost_" .. ply:SteamID64())
end)