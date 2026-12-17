BOOK_DOTA = BOOK_DOTA or {}

util.AddNetworkString("BookDota_Teleport_Status")
util.AddNetworkString("BookDota_Teleport_Request")

-- =========================================================
-- КОНФИГ
-- =========================================================
local TELEPORT_CAST_TIME  = 3.0    -- сек каста
local TELEPORT_COOLDOWN   = 60.0   -- сек кд (с момента старта каста)
local TELEPORT_CANCEL_MIN = 0.25   -- сек после старта каста, раньше нельзя отменить

-- =========================================================
-- СОСТОЯНИЕ ПО ИГРОКУ
--   [sid] = {
--       state    = "idle" | "casting" | "cooldown",
--       castEnd  = CurTime,  -- когда закончится каст
--       cdEnd    = CurTime,  -- когда закончится кд
--       castStart= CurTime,  -- для проверки cancel-окна
--   }
-- =========================================================
local TELEPORT = {}

local function GetData(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return nil end
    return BOOK_DOTA.State.players[ply:SteamID64()]
end

local function GetTeleport(ply)
    if not IsValid(ply) then return nil end
    local sid = ply:SteamID64()
    TELEPORT[sid] = TELEPORT[sid] or {
        state     = "idle",
        castEnd   = 0,
        castStart = 0,
        cdEnd     = 0,
        target    = nil,   -- ← новое поле: сущность-цель (если ТП на постройку)
    }
    return TELEPORT[sid]
end
local function GetCdFor(ply)
    local base = TELEPORT_COOLDOWN
    if EQUIPMENT and EQUIPMENT.GetTeleportCdReduction then
        local reduce = EQUIPMENT.GetTeleportCdReduction(ply) or 0
        base = math.max(base - reduce, 5) -- не меньше 5 сек
    end
    return base
end
-- =========================================================
-- СЕТЬ: отправка статуса конкретному игроку
-- =========================================================
local function SendStatus(ply)
    if not IsValid(ply) then return end
    local tp = GetTeleport(ply)
    if not tp then return end

    net.Start("BookDota_Teleport_Status")
        net.WriteString(tp.state)
        net.WriteFloat(tp.castEnd or 0)
        net.WriteFloat(tp.cdEnd or 0)
    net.Send(ply)
end

-- =========================================================
-- СБРОС ПРИ СМЕРТИ / СПАВНЕ
-- =========================================================
local function CancelCast(ply, reason)
    if not IsValid(ply) then return end
    local tp = GetTeleport(ply)
    if not tp or tp.state ~= "casting" then return end

    tp.state   = "cooldown"
    tp.castEnd = 0
    tp.cdEnd   = CurTime() + GetCdFor(ply)
    tp.target  = nil   -- ← сброс

    ply:Freeze(false)
    ply:SetNWBool("BookDota_CastingTeleport", false)
    ply:StopSound("dota/ui_portal_loop_alt.ogg")
    SendStatus(ply)

    if reason then
        ply:ChatPrint("Teleport cancelled: " .. reason)
    end
end

hook.Add("PlayerDeath", "BookDota_Teleport_DeathCancel", function(ply)
    CancelCast(ply, "you died")
    -- Обнуляем кд на смерть? Нет — пусть кд тикает. Но можно обнулить:
    -- если хочешь сбрасывать кд при смерти — раскомментируй
    -- local tp = GetTeleport(ply); if tp then tp.state = "idle"; tp.cdEnd = 0; SendStatus(ply) end
end)

hook.Add("PlayerSpawn", "BookDota_Teleport_SpawnIdle", function(ply)
    local tp = GetTeleport(ply)
    if not tp then return end
    -- Если игрок только что заспавнился из кд-фазы — оставляем кд.
    -- Если он был в касте — отменяем.
    if tp.state == "casting" then
        tp.state = "idle"
        tp.castEnd = 0
    end
    SendStatus(ply)
end)

-- =========================================================
-- ОСНОВНОЙ ЦИКЛ (Think) — завершение каста, конец кд
-- =========================================================
hook.Add("Think", "BookDota_Teleport_Think", function()
    local now = CurTime()

    for _, ply in ipairs(player.GetAll()) do
        if not IsValid(ply) then continue end
        local data = GetData(ply)
        if not data then continue end

        local tp = GetTeleport(ply)
        if not tp then continue end

        -- Завершение каста
                if tp.state == "casting" and now >= tp.castEnd then
            -- Проверка: жив ли, в команде ли, не в лобби
            if not ply:Alive()
                or ply:GetNWBool("InLobby", false)
                or not data.team
                or not data.role
            then
                CancelCast(ply, "conditions changed")
                        else
                -- Снимаем заморозку
                ply:Freeze(false)
                ply:SetNWBool("BookDota_CastingTeleport", false)
                ply:StopSound("dota/ui_portal_loop_alt.ogg")

                -- Определяем цель: если задана — ТП на постройку, иначе на спавн
                local targetEnt = tp.target

                                local finalPos, finalAng

                if IsValid(targetEnt) then
                    -- =========================================================
                    -- ТП к постройке: ищем точку СБОКУ, не в текстуре
                    -- 1) Направление от центра постройки к игроку
                    -- 2) Считаем радиус постройки (OBBSize / OBBMins)
                    -- 3) Отступаем radius + playerRadius + запас
                    -- 4) Trace hull вниз, чтобы встать на пол
                    -- 5) Если точка в стене — пробуем 8 углов вокруг постройки
                    -- =========================================================
                    local center = targetEnt:GetPos()

                    -- Радиус постройки по горизонтали
                    local r = 64
                    if targetEnt.OBBMaxs and targetEnt.OBBMins then
                        local maxs = targetEnt:OBBMaxs()
                        local mins = targetEnt:OBBMins()
                        local rx = math.max(math.abs(maxs.x), math.abs(mins.x))
                        local ry = math.max(math.abs(maxs.y), math.abs(mins.y))
                        r = math.max(rx, ry)
                    end
                    r = math.max(r, 32)

                    -- Игрок: полрадиуса 16 + запас 16
                    local offset = r + 16 + 24

                    local function TrySpot(dir)
                        local p = center + dir * offset

                        -- Сначала поднимем, потом trace вниз — чтобы не застрять в полу
                        local startPos = p + Vector(0, 0, 32)
                        local tr = util.TraceHull({
                            start  = startPos,
                            endpos = startPos + Vector(0, 0, -512),
                            mins   = Vector(-16, -16, 0),
                            maxs   = Vector(16, 16, 72),
                            mask   = MASK_PLAYERSOLID,
                            filter = ply,
                        })
                        if not tr.Hit then return nil end

                        -- Проверим, что в этой точке игрок влезает
                        local check = util.TraceHull({
                            start  = tr.HitPos + Vector(0, 0, 1),
                            endpos = tr.HitPos + Vector(0, 0, 1),
                            mins   = Vector(-16, -16, 0),
                            maxs   = Vector(16, 16, 72),
                            mask   = MASK_PLAYERSOLID,
                            filter = ply,
                        })
                        if check.StartSolid then return nil end

                        return tr.HitPos + Vector(0, 0, 1)
                    end

                    -- 1. Направление к игроку (или к центру карты, если игрок в центре)
                    local toPlayer = (ply:GetPos() - center)
                    toPlayer.z = 0
                    if toPlayer:LengthSqr() < 1 then
                        toPlayer = Vector(1, 0, 0)
                    end
                    toPlayer:Normalize()

                    -- 2. Пробуем: к игроку → 8 углов вокруг постройки
                    local candidates = { toPlayer }
                    for i = 1, 7 do
                        local ang = (i / 8) * math.pi * 2
                        candidates[#candidates + 1] = Vector(math.cos(ang), math.sin(ang), 0)
                    end

                    for _, dir in ipairs(candidates) do
                        local spot = TrySpot(dir)
                        if spot then
                            finalPos = spot
                            -- Смотрим В СТОРОНУ ОТ постройки (игрок стоит спиной к постройке — лицом от неё)
                            finalAng = Angle(0, dir:Angle().y + 180, 0)
                            break
                        end
                    end

                    -- Fallback: ставим над постройкой
                    if not finalPos then
                        finalPos = center + Vector(0, 0, 50)
                        finalAng = targetEnt:GetAngles()
                    end
                else
                    local spawnEnt = BOOK_DOTA:FindPlayerSpawn(ply)
                    if IsValid(spawnEnt) then
                        finalPos = spawnEnt:GetPos()
                        finalAng = spawnEnt:GetAngles()
                    end
                end

                if finalPos then
                                      local oldPos = ply:GetPos()
                    local pos = finalPos
                    sound.Play("dota/ui_portal_disappear.ogg", oldPos, 75, 100)
                    ply:SetPos(pos)
                    ply:SetEyeAngles(Angle(0, finalAng.y, 0))

                    timer.Simple(0.05, function()
                        if not IsValid(ply) then return end
                        local tr = util.TraceHull({
                            start  = ply:GetPos() + Vector(0, 0, 32),
                            endpos = ply:GetPos() + Vector(0, 0, -32),
                            mins   = Vector(-16, -16, 0),
                            maxs   = Vector(16, 16, 72),
                            filter = ply,
                        })
                        if tr.Hit then
                            ply:SetPos(tr.HitPos + Vector(0, 0, 16))
                        end
                    end)

              --      ply:ChatPrint("Teleported.")
                    if BOOK_DOTA.FreezeAtSpawn and BOOK_DOTA.State.phase == "waiting" then
                        BOOK_DOTA:FreezeAtSpawn(ply)
                    end
                else
                    ply:ChatPrint("Teleport failed: target gone.")
                end

                -- Уходим в кд
                tp.state   = "cooldown"
                tp.castEnd = 0
    tp.cdEnd   = now + GetCdFor(ply)
	tp.target  = nil
                SendStatus(ply)
            end
        end

        -- Конец кд
        if tp.state == "cooldown" and now >= tp.cdEnd then
            tp.state = "idle"
            tp.cdEnd = 0
            SendStatus(ply)
        end
    end
end)

-- =========================================================
-- НАЖАТИЕ T (сервер)
--   Логика:
--     - state == idle      -> начать каст
--     - state == casting   -> отменить (если прошло >= TELEPORT_CANCEL_MIN)
--     - state == cooldown  -> проигнорировать
-- =========================================================
net.Receive("BookDota_Teleport_Request", function(_, ply)
    if not IsValid(ply) then return end

    local data = GetData(ply)
    if not data or not data.team or not data.role then return end
    if ply:GetNWBool("InLobby", false) then return end
    if not ply:Alive() then return end

    -- В фазе ended не разрешаем
    local phase = BOOK_DOTA.State.phase
    if phase == "ended" then return end

    local tp = GetTeleport(ply)
    if not tp then return end

    local now = CurTime()

    if tp.state == "idle" then
        -- Старт каста
        tp.state     = "casting"
        tp.castStart = now
        tp.castEnd   = now + TELEPORT_CAST_TIME
        tp.cdEnd     = 0

        -- Замораживаем: ни двигаться, ни стрелять
        ply:Freeze(true)
        ply:SetNWBool("BookDota_CastingTeleport", true)
		ply:EmitSound("dota/ui_portal_loop_alt.ogg", 75, 100) -- <-- НОВОЕ (циклический звук)
        -- Принудительно убираем зажатые IN_ATTACK / IN_ATTACK2,
        -- если игрок зажал ЛКМ до начала каста (страховка)
        ply:ConCommand("-attack")
        ply:ConCommand("-attack2")

        SendStatus(ply)

        ply:ChatPrint(string.format("Teleporting in %.0fs...", TELEPORT_CAST_TIME))
    elseif tp.state == "casting" then
        -- Отмена (только после короткого окна)
        if now - (tp.castStart or 0) < TELEPORT_CANCEL_MIN then
            return
        end
        CancelCast(ply, "manual")

    elseif tp.state == "cooldown" then
    local left = math.max(0, tp.cdEnd - now)
    ply:ChatPrint(string.format("Teleport on cooldown: %.0fs", left))
    ply:EmitSound("dota/ui_deny_cooldown.ogg", 70, 100) -- <-- НОВОЕ
end
end)

-- =========================================================
-- ЧИСТКА ПРИ ДИСКОННЕКТЕ
-- =========================================================
hook.Add("PlayerDisconnected", "BookDota_Teleport_Cleanup", function(ply)
    if not IsValid(ply) then return end
    TELEPORT[ply:SteamID64()] = nil
end)

hook.Add("Initialize", "BookDota_Teleport_Reset", function()
    TELEPORT = {}
end)

-- =========================================================
-- БЛОКИРОВКА АТАКИ ВО ВРЕМЯ КАСТА (серверная страховка)
-- =========================================================
hook.Add("PlayerBindPress", "BookDota_Teleport_BlockAttack", function(ply, bind, pressed)
    if not IsValid(ply) then return end
    if not ply:GetNWBool("BookDota_CastingTeleport", false) then return end

    if bind == "+attack" or bind == "+attack2" then
        return true -- съедаем нажатие
    end
end)

hook.Add("PlayerSwitchWeapon", "BookDota_Teleport_BlockSwitch", function(ply, old, new)
    if not IsValid(ply) then return end
    if not ply:GetNWBool("BookDota_CastingTeleport", false) then return end
    return true -- запрещаем менять оружие
end)

hook.Add("PlayerSpawn", "BookDota_Teleport_SpawnCleanup", function(ply)
    -- На всякий случай, если игрок умер/респавнился посреди каста
    ply:SetNWBool("BookDota_CastingTeleport", false)
end)

-- =========================================================
-- ВНЕШНИЙ API: начать ТП на постройку
--   Возвращает true, если каст начат.
-- =========================================================
function BOOK_DOTA:StartTeleportTo(ply, targetEnt)
    if not IsValid(ply) or not IsValid(targetEnt) then return false end

    local data = GetData(ply)
    if not data or not data.team or not data.role then return false end
    if ply:GetNWBool("InLobby", false) then return false end
    if not ply:Alive() then return false end

    local phase = BOOK_DOTA.State.phase
    if phase == "ended" then return false end

    local tp = GetTeleport(ply)
    if not tp then return false end

    if tp.state ~= "idle" then
        -- уже в касте или в кд — не начинаем
        return false
    end

    local now = CurTime()

    tp.state     = "casting"
    tp.castStart = now
    tp.castEnd   = now + TELEPORT_CAST_TIME
    tp.cdEnd     = 0
    tp.target    = targetEnt

    ply:Freeze(true)
    ply:SetNWBool("BookDota_CastingTeleport", true)
    ply:EmitSound("dota/ui_portal_loop_alt.ogg", 75, 100)
    ply:ConCommand("-attack")
    ply:ConCommand("-attack2")

    SendStatus(ply)

    ply:ChatPrint(string.format("Teleporting in %.0fs...", TELEPORT_CAST_TIME))
    return true
end