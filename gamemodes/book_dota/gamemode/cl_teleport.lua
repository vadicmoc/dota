BOOK_DOTA = BOOK_DOTA or {}

-- =========================================================
-- СОСТОЯНИЕ
-- =========================================================
local TP = {
    state   = "idle",    -- "idle" | "casting" | "cooldown"
    castEnd = 0,
    cdEnd   = 0,
}

local CAST_TIME       = 3.0     -- для прогресс-бара (синхронизировано с сервером)
local COOLDOWN_TIME   = 60.0

BOOK_DOTA.TeleportStatus = TP

-- =========================================================
-- СЕТЬ
-- =========================================================
net.Receive("BookDota_Teleport_Status", function()
    local state   = net.ReadString()
    local castEnd = net.ReadFloat()
    local cdEnd   = net.ReadFloat()

    TP.state   = state or "idle"
    TP.castEnd = castEnd or 0
    TP.cdEnd   = cdEnd or 0
end)


-- =========================================================
-- ШРИФТЫ
-- =========================================================
surface.CreateFont("BookDota_TP_Num", {
    font = "Segoe UI", size = 22, weight = 900, antialias = true
})
surface.CreateFont("BookDota_TP_Small", {
    font = "Segoe UI", size = 11, weight = 800, antialias = true
})
surface.CreateFont("BookDota_TP_Key", {
    font = "Segoe UI", size = 14, weight = 900, antialias = true
})

-- Возвращает отображаемое имя текущего бинда телепорта
-- Возвращает отображаемое имя текущего бинда телепорта (капсом)
local function GetTPKeyName()
    local cv = GetConVar("bookdota_bind_tp")
    if not cv then return "T" end
    local code = tonumber(cv:GetString())
    if not code then return "T" end
    local name = input.GetKeyName(code)
    if not name or name == "" then return "T" end
    return string.upper(name)
end

-- Подбирает шрифт под длину клавиши (короткие — крупно, длинные — мельче)
local function GetTPKeyFont(keyName)
    if #keyName <= 2 then return "BookDota_TP_Num" end
    return "BookDota_TP_Key"
end
-- =========================================================
-- ИКОНКА ТЕЛЕПОРТА (рисуем вручную — не требует материала)
-- =========================================================
local function DrawTeleportIcon(cx, cy, size, col)
    -- Внешнее кольцо
    surface.SetDrawColor(col.r, col.g, col.b, col.a)
    surface.DrawOutlinedRect(cx - size / 2, cy - size / 2, size, size, 1)

    -- Внутренний ромб (портал)
    local s = size * 0.32
    surface.DrawLine(cx - s, cy,        cx,      cy - s)
    surface.DrawLine(cx,      cy - s,   cx + s,  cy)
    surface.DrawLine(cx + s,  cy,        cx,      cy + s)
    surface.DrawLine(cx,      cy + s,   cx - s,  cy)

    -- Стрелки «наружу» по углам
    local a = size * 0.46
    surface.DrawLine(cx - a, cy - a, cx - a + 3, cy - a)
    surface.DrawLine(cx - a, cy - a, cx - a, cy - a + 3)

    surface.DrawLine(cx + a, cy - a, cx + a - 3, cy - a)
    surface.DrawLine(cx + a, cy - a, cx + a, cy - a + 3)

    surface.DrawLine(cx - a, cy + a, cx - a + 3, cy + a)
    surface.DrawLine(cx - a, cy + a, cx - a, cy + a - 3)

    surface.DrawLine(cx + a, cy + a, cx + a - 3, cy + a)
    surface.DrawLine(cx + a, cy + a, cx + a, cy + a - 3)
end
-- =========================================================
-- PNG-иконка телепорта
-- =========================================================
local TP_ICON_PATH = "dota/scroll.png"
local TP_ICON_MAT = nil
local TP_ICON_TRIED = false

local function GetTPIcon()
    if TP_ICON_TRIED then return TP_ICON_MAT end
    TP_ICON_TRIED = true

    if not file.Exists("materials/" .. TP_ICON_PATH, "GAME") then
        TP_ICON_MAT = nil
        return nil
    end

    local mat = Material(TP_ICON_PATH, "noclamp smooth mips")
    if not mat or mat:IsError() then
        TP_ICON_MAT = nil
        return nil
    end

    TP_ICON_MAT = mat
    return mat
end

-- Универсальная отрисовка иконки TP: PNG если есть, иначе старая DrawTeleportIcon
local function DrawTPVisual(cx, cy, size, col)
    local mat = GetTPIcon()
    if mat then
        surface.SetMaterial(mat)
        surface.SetDrawColor(col.r, col.g, col.b, col.a)
        surface.DrawTexturedRect(cx - size / 2, cy - size / 2, size, size)
        return
    end
    DrawTeleportIcon(cx, cy, size, col)
end
-- =========================================================
-- HUD: КВАДРАТИК С ИКОНКОЙ / КД
--   Ставим справа от портрета персонажа (левый нижний HUD)
-- =========================================================
local BOX_SIZE = 64

-- Параметры должны совпадать с cl_hud.lua, чтобы выровнять по портрету:
--   PORTRAIT_SIZE = 96
--   PORTRAIT_GAP  = 16
--   X             = 20
--   BOTTOM_PAD    = 20
local HUD_X         = 45
local HUD_BAR_W     = 270
local HUD_GAP       = 16
local HUD_PORTRAIT  = 96
local HUD_BOTTOM    = 20

local function GetHUDPosition(id, defaultX, defaultY)
    if BOOK_DOTA.HUDLayout and BOOK_DOTA.HUDLayout.GetPosition then
        return BOOK_DOTA.HUDLayout.GetPosition(id, defaultX, defaultY)
    end
    return defaultX, defaultY
end

hook.Add("HUDPaint", "BookDota_Teleport_HUD", function()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    if ply:GetNWBool("InLobby", false) then return end
    local t = ply:Team()
    if t ~= 2 and t ~= 3 then return end
    if not ply:Alive() then return end

        local now = CurTime()
    local keyName = GetTPKeyName()

    -- Цвет команды

    -- Цвет команды
    local teamCol = t == 2 and Color(200, 40, 40) or Color(60, 200, 80)
    local bgCol   = Color(12, 14, 16, 240)
    local frameCol= Color(45, 50, 55, 255)
    local borderCol = teamCol

    -- =====================================================
    -- ПОЗИЦИЯ: справа от портрета персонажа, по центру его
    -- высоты (портрет 96px, бокс 64px → сдвиг 16px вниз)
    -- =====================================================
    local portraitX = HUD_X + HUD_BAR_W + HUD_GAP
    local portraitY = ScrH() - HUD_BOTTOM - HUD_PORTRAIT

    local defaultBX = portraitX + HUD_PORTRAIT + HUD_GAP
    local defaultBY = portraitY + (HUD_PORTRAIT - BOX_SIZE) / 2
    local bx, by = GetHUDPosition("teleport", defaultBX, defaultBY)

    -- Тень + рамка
    draw.RoundedBox(4, bx - 3, by - 3, BOX_SIZE + 6, BOX_SIZE + 6, Color(0, 0, 0, 180))
    draw.RoundedBox(3, bx - 1, by - 1, BOX_SIZE + 2, BOX_SIZE + 2, frameCol)
    draw.RoundedBox(2, bx,     by,     BOX_SIZE,     BOX_SIZE,     bgCol)

    -- Верхняя цветная полоска команды
    surface.SetDrawColor(borderCol)
    surface.DrawRect(bx, by, BOX_SIZE, 2)

    -- Нижняя/боковые «уголки»
    surface.SetDrawColor(Color(110, 120, 130, 220))
    surface.DrawRect(bx, by, BOX_SIZE, 1)
    surface.SetDrawColor(Color(70, 78, 86, 230))
    surface.DrawRect(bx - 5, by + 4, 3, BOX_SIZE - 8)
    surface.DrawRect(bx + BOX_SIZE + 2, by + 4, 3, BOX_SIZE - 8)

    local cx = bx + BOX_SIZE / 2
    local cy = by + BOX_SIZE / 2

    -- =====================================================
    -- РЕЖИМ: ИКОНКА / КАСТ / КД (СВИТОК)
    -- =====================================================
    if TP.state == "casting" then
        -- Прогресс каста
        local left = math.max(0, TP.castEnd - now)
        local frac = 1 - math.Clamp(left / CAST_TIME, 0, 1)

        -- Заливка прогресса снизу вверх
        local fillH = BOX_SIZE * frac
        draw.RoundedBox(0, bx, by + BOX_SIZE - fillH, BOX_SIZE, fillH,
            Color(teamCol.r, teamCol.g, teamCol.b, 60))

        -- Иконка
      --  DrawTeleportIcon(cx, cy - 6, BOX_SIZE * 0.55, Color(255, 255, 255, 240))
DrawTPVisual(cx, cy - 6, BOX_SIZE * 0.55, Color(255, 255, 255, 240))
        -- Цифра секунд
        draw.SimpleTextOutlined(
            string.format("%.1f", left),
            "BookDota_TP_Num",
            cx, by + BOX_SIZE - 12,
            Color(255, 255, 255, 240),
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
            1, Color(0, 0, 0, 255)
        )

        -- Подпись
               -- Подпись с актуальной клавишей. Для длинных биндов (MOUSE1 и т.п.)
        -- сжимаем текст, чтобы он не вылезал за пределы квадратика.
        local castLabel = keyName .. ": CANCEL"
        surface.SetFont("BookDota_TP_Small")
        if surface.GetTextSize(castLabel) > BOX_SIZE - 4 then
            castLabel = "CANCEL"
        end
        draw.SimpleTextOutlined(
            castLabel,
            "BookDota_TP_Small",
            cx, by + 8,
            Color(255, 200, 120, 220),
            TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP,
            1, Color(0, 0, 0, 220)
        )

    elseif TP.state == "cooldown" then
        local left = math.max(0, TP.cdEnd - now)

        -- Приглушённая иконка
    --    DrawTeleportIcon(cx, cy - 6, BOX_SIZE * 0.55, Color(120, 120, 130, 120))
DrawTPVisual(cx, cy - 6, BOX_SIZE * 0.55, Color(255, 255, 255, 240))
        -- Затемнение
        draw.RoundedBox(2, bx, by, BOX_SIZE, BOX_SIZE, Color(0, 0, 0, 120))

        -- Цифра КД
        local text
        if left >= 60 then
            text = string.format("%d:%02d", math.floor(left / 60), math.floor(left % 60))
        else
            text = tostring(math.ceil(left))
        end

        draw.SimpleTextOutlined(
            text,
            "BookDota_TP_Num",
            cx, cy,
            Color(255, 255, 255, 240),
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
            1, Color(0, 0, 0, 255)
        )

        -- Подпись
        draw.SimpleTextOutlined(
            "COOLDOWN",
            "BookDota_TP_Small",
            cx, by + 8,
            Color(180, 180, 190, 220),
            TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP,
            1, Color(0, 0, 0, 220)
        )

    else
        -- idle — просто иконка
    --    DrawTeleportIcon(cx, cy - 4, BOX_SIZE * 0.55, Color(255, 255, 255, 240))
DrawTPVisual(cx, cy - 4, BOX_SIZE * 0.55, Color(255, 255, 255, 240))        -- Подпись-хоткей
              -- Подпись-хоткей с актуальной клавишей
        draw.SimpleTextOutlined(
            keyName,
            GetTPKeyFont(keyName),
            cx, by + BOX_SIZE - 12,
            teamCol,
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
            1, Color(0, 0, 0, 255)
        )
    end

-- =========================================================
-- МАКСИМУМ МАНЫ
--   Приоритет:
--   1) Серверное значение через NWInt (см. ниже — надо добавить)
--   2) GetRoleStats(role).manaAmmo + EquipBuffs.mana + Level mana
--   3) GetRoleStats(role).manaAmmo
--   4) дефолт 96
-- =========================================================
local manaMax = 96

local data = BOOK_DOTA.State
    and BOOK_DOTA.State.players
    and BOOK_DOTA.State.players[ply:SteamID64()]

-- 1) Пробуем взять с сервера через NWInt (см. правку sv_lotb_equipment.lua)
local nwMax = ply:GetNWInt("BookDota_MaxMana", 0)
if nwMax and nwMax > 0 then
    manaMax = nwMax
else
    -- 2) Fallback: считаем сами
    if data and data.role and BOOK_DOTA.GetRoleStats then
        local stats = BOOK_DOTA.GetRoleStats(data.role)
        if stats and stats.manaAmmo and stats.manaAmmo > 0 then
            manaMax = stats.manaAmmo
        end
    end

    -- Бонус от экипировки (EquipData приходит с сервера через Equip_SyncFull)
    local eq = BOOK_DOTA.EquipData
    if eq and eq.buffs then
        manaMax = manaMax + (eq.buffs.mana or 0)
    end
end

-- Текущая мана
local mana = ply:GetAmmoCount("book_mana")
if manaMax <= 0 then manaMax = 1 end
local manaFrac = math.Clamp(mana / manaMax, 0, 1)

    -- Настройки полосы маны
    -- Настройки полосы маны
    local MANA_W = 10
    local MANA_H = BOX_SIZE
    local MANA_GAP = 15

    -- Позиция: слева от кнопки TP
    local mx, my = GetHUDPosition("mana", defaultBX - MANA_W - MANA_GAP, defaultBY)

    -- Цвета (светло-голубой)
    local manaBase = Color(60, 160, 255, 245)
    local manaTop  = Color(150, 220, 255, 180)
    local manaBot  = Color(30, 80, 180, 170)
    local manaLabel = Color(100, 180, 255, 255)

    -- Тень + рамка
    draw.RoundedBox(3, mx - 3, my - 3, MANA_W + 6, MANA_H + 6, Color(0, 0, 0, 180))
    draw.RoundedBox(2, mx - 1, my - 1, MANA_W + 2, MANA_H + 2, frameCol)
    draw.RoundedBox(1, mx, my, MANA_W, MANA_H, bgCol)

    -- Заливка (растёт снизу вверх)
    if manaFrac > 0 then
        local fillH = (MANA_H - 4) * manaFrac
        if fillH > 0 then
            -- Основная заливка
            draw.RoundedBox(1, mx + 2, my + MANA_H - 2 - fillH, MANA_W - 4, fillH, manaBase)

            -- Блик сверху (если достаточно высоты)
            if fillH > 3 then
                draw.RoundedBox(1, mx + 3, my + MANA_H - 2 - fillH, MANA_W - 6, 3, manaTop)
            end
            -- Тень снизу
            if fillH > 3 then
                draw.RoundedBox(0, mx + 3, my + MANA_H - 4, MANA_W - 6, 2, manaBot)
            end
        end
    end

    -- Уголки
    surface.SetDrawColor(Color(110, 120, 130, 220))
    surface.DrawRect(mx, my, MANA_W, 1)
    surface.SetDrawColor(Color(30, 35, 40, 255))
    surface.DrawRect(mx, my + MANA_H - 1, MANA_W, 1)

    -- Текст с количеством маны (сверху над полосой, или снизу, если места мало)
    draw.SimpleTextOutlined(
        mana,
        "BookDota_TP_Num",
        mx + MANA_W / 2, my - 12,
        manaLabel,
        TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
        1, Color(0, 0, 0, 255)
    )

end)
-- =========================================================
hook.Add("CreateMove", "BookDota_Teleport_BlockMove", function(cmd)
    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    if not ply:GetNWBool("BookDota_CastingTeleport", false) then return end

    -- Очищаем кнопки движения
    cmd:RemoveKey(IN_FORWARD)
    cmd:RemoveKey(IN_BACK)
    cmd:RemoveKey(IN_MOVELEFT)
    cmd:RemoveKey(IN_MOVERIGHT)
    cmd:RemoveKey(IN_JUMP)
    cmd:RemoveKey(IN_DUCK)

    -- Очищаем атаку
    cmd:RemoveKey(IN_ATTACK)
    cmd:RemoveKey(IN_ATTACK2)

    -- Обнуляем velocity на всякий случай
    cmd:SetForwardMove(0)
    cmd:SetSideMove(0)
    cmd:SetUpMove(0)
end)
-- Синхронизируем блокировку свапа с сервером (уже есть PlayerSwitchWeapon на сервере,
-- но клиентский сайд-эффект — быстрее)
hook.Add("PlayerBindPress", "BookDota_Teleport_BlockWeaponKeys", function(ply, bind, pressed)
    if not IsValid(ply) then return end
    if not ply:GetNWBool("BookDota_CastingTeleport", false) then return end

    -- 1..5 — быстрый выбор оружия, lastinv — предыдущее
    if bind == "slot1" or bind == "slot2" or bind == "slot3"
        or bind == "slot4" or bind == "slot5" or bind == "lastinv"
    then
        return true
    end
end)

-- =========================================================
-- TELEPORT DESTINATION HOLOGRAMS
-- Blue translucent copy of the channeling player, visible to everyone.
-- Material and color are applied to the clientside model itself.
-- Avoid global render overrides: they can leak into sky/world rendering.
-- =========================================================
local teleportGhosts = {}
local GHOST_MATERIAL = "models/debug/debugwhite"
local GHOST_COLOR = Color(31, 184, 255, 87)

local function RemoveTeleportGhost(casterIndex)
    local ghost = teleportGhosts[casterIndex]
    if not ghost then return end
    if IsValid(ghost.model) then ghost.model:Remove() end
    teleportGhosts[casterIndex] = nil
end

net.Receive("BookDota_Teleport_Ghost", function()
    local enabled = net.ReadBool()
    local casterIndex = net.ReadUInt(16)

    if not enabled then
        RemoveTeleportGhost(casterIndex)
        return
    end

    local targetIndex = net.ReadUInt(16)
    local targetPos = net.ReadVector()
    local caster = Entity(casterIndex)
    if not IsValid(caster) then return end

    RemoveTeleportGhost(casterIndex)

    local modelPath = caster:GetModel()
    if not modelPath or modelPath == "" then return end

    local ghostModel = ClientsideModel(modelPath, RENDERGROUP_TRANSLUCENT)
    if not IsValid(ghostModel) then return end

    ghostModel:SetNoDraw(true)
    ghostModel:SetSkin(caster:GetSkin() or 0)
    ghostModel:SetMaterial(GHOST_MATERIAL)
    ghostModel:SetColor(GHOST_COLOR)
    ghostModel:SetRenderMode(RENDERMODE_TRANSALPHA)

    for _, bodygroup in ipairs(caster:GetBodyGroups() or {}) do
        ghostModel:SetBodygroup(bodygroup.id, caster:GetBodygroup(bodygroup.id))
    end

    teleportGhosts[casterIndex] = {
        caster = caster,
        targetIndex = targetIndex,
        targetPos = targetPos,
        model = ghostModel
    }
end)

hook.Add("PostDrawTranslucentRenderables", "BookDota_Teleport_GhostRender", function()
    for casterIndex, ghost in pairs(teleportGhosts) do
        local caster = ghost.caster
        local model = ghost.model

        if not IsValid(caster) or not IsValid(model) then
            RemoveTeleportGhost(casterIndex)
            continue
        end

        local target = ghost.targetIndex > 0 and Entity(ghost.targetIndex) or nil
        local basePos = IsValid(target) and target:GetPos() or ghost.targetPos
        if not isvector(basePos) then
            RemoveTeleportGhost(casterIndex)
            continue
        end

        local topZ = 48
        if IsValid(target) and target.OBBMaxs then
            topZ = math.max(target:OBBMaxs().z, 24) + 10
        end

        model:SetPos(basePos + Vector(0, 0, topZ))
        model:SetAngles(Angle(0, caster:EyeAngles().y, 0))
        model:SetupBones()
        model:DrawModel()
    end
end)

hook.Add("EntityRemoved", "BookDota_Teleport_GhostCleanup", function(ent)
    local index = ent:EntIndex()
    RemoveTeleportGhost(index)

    for casterIndex, ghost in pairs(teleportGhosts) do
        if ghost.targetIndex == index then
            RemoveTeleportGhost(casterIndex)
        end
    end
end)

hook.Add("ShutDown", "BookDota_Teleport_GhostShutdown", function()
    for casterIndex in pairs(teleportGhosts) do
        RemoveTeleportGhost(casterIndex)
    end
end)

-- =========================================================
-- СБРОС ПРИ ЗАХОДЕ
-- =========================================================
hook.Add("InitPostEntity", "BookDota_Teleport_Reset", function()
    TP.state   = "idle"
    TP.castEnd = 0
    TP.cdEnd   = 0
end)