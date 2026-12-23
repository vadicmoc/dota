BOOK_DOTA = BOOK_DOTA or {}

-- =========================================================
-- КАТЕГОРИИ (слоты 1..5)
-- =========================================================
-- =========================================================
-- КАТЕГОРИИ (слоты 1..7). Слот 1 = Artifacts + Ranged
-- =========================================================
local SLOT_CATEGORIES = {
    [1] = { "Artifacts", "Ranged", "Other" },
    [2] = { "Combat" },
    [3] = { "Agility" },
    [4] = { "Support" },
    [5] = { "Special" },
    [6] = { "Summoning" },
    [7] = { "Admin" },
}

-- Удобный доступ к «главному» имени слота (для отрисовки)
local function GetSlotTitle(slot)
    local cats = SLOT_CATEGORIES[slot]
    if type(cats) == "table" then
        return table.concat(cats, " / ")
    end
    return cats or "?"
end

-- =========================================================
-- СОСТОЯНИЕ
-- =========================================================
local slotWeapons = {}

-- Курсор (то, что сейчас подсвечено)
local cursorSlot = nil
local cursorIndex = 1
local cursorActive = false
local confirmPending = false

-- Время, до которого показывается панель
local menuShowUntil = 0

-- =========================================================
-- СБОР ОРУЖИЯ ПО СЛОТАМ
-- =========================================================
local function RebuildSlotWeapons(ply)
    slotWeapons = {}
    for slot = 1, #SLOT_CATEGORIES do
        slotWeapons[slot] = {}
    end

    for _, wep in ipairs(ply:GetWeapons()) do
        if not IsValid(wep) then continue end
        local class = wep:GetClass()
        local stored = weapons.GetStored(class)
        if not stored then continue end
        if stored.Category ~= "Library of the Banished" then continue end

        local sub = tostring(stored.SubCategory or "")

        local assigned = false
        for slot, cats in ipairs(SLOT_CATEGORIES) do
            local matched = false
            if type(cats) == "table" then
                for _, cat in ipairs(cats) do
                    if string.lower(sub) == string.lower(cat) then
                        matched = true
                        break
                    end
                end
            else
                matched = (string.lower(sub) == string.lower(cats))
            end

            if matched then
                slotWeapons[slot] = slotWeapons[slot] or {}
                table.insert(slotWeapons[slot], wep)
                assigned = true
                break
            end
        end

        -- Отсутствующая или неизвестная категория — Other.
        if not assigned then
            table.insert(slotWeapons[6], wep)
        end
    end
end
-- ПЛОСКИЙ СПИСОК (все слоты подряд)
-- =========================================================
local function BuildFlatList()
    local flat = {}
    for slot = 1, #SLOT_CATEGORIES do
        local list = slotWeapons[slot] or {}
        for i, wep in ipairs(list) do
            flat[#flat + 1] = { slot = slot, index = i, wep = wep }
        end
    end
    return flat
end

local function FindCursorPos(flat)
    if not cursorSlot then return 0 end
    for i, e in ipairs(flat) do
        if e.slot == cursorSlot and e.index == cursorIndex then
            return i
        end
    end
    return 0
end

local function SetCursorFromFlat(flat, pos)
    if #flat == 0 then return end
    if pos < 1 then pos = #flat end
    if pos > #flat then pos = 1 end

    local e = flat[pos]
    cursorSlot = e.slot
    cursorIndex = e.index
end

-- =========================================================
-- СКРОЛЛ — ДВИГАЕМ КУРСОР
-- =========================================================
local function MoveCursor(ply, direction)
    RebuildSlotWeapons(ply)
    local flat = BuildFlatList()
    if #flat == 0 then return end

    cursorActive = true

    if not cursorSlot then
        if direction < 0 then
            SetCursorFromFlat(flat, #flat)
        else
            SetCursorFromFlat(flat, 1)
        end
    else
        local pos = FindCursorPos(flat)
        if pos == 0 then
            SetCursorFromFlat(flat, 1)
        else
            SetCursorFromFlat(flat, pos + direction)
        end
    end

    menuShowUntil = CurTime() + 0.8
end

-- =========================================================
-- ПОДТВЕРЖДЕНИЕ (ЛКМ)
-- =========================================================
local function ConfirmSelection(ply)
    if not cursorActive then return end
    if not cursorSlot then return end

    RebuildSlotWeapons(ply)
    local list = slotWeapons[cursorSlot] or {}
    local wep = list[cursorIndex]
    if IsValid(wep) then
        RunConsoleCommand("use", wep:GetClass())
    end

    -- Панель скрываем сразу.
    -- cursorActive НЕ сбрасываем — иначе цифры перестают переключать
    -- оружие внутри слота (курсор "забывает", где он был).
    confirmPending = false
    menuShowUntil = 0
end
-- =========================================================
-- ЦИФРЫ (1..5) — БЫСТРЫЙ ВЫБОР ПЕРВОГО ОРУЖИЯ В СЛОТЕ
-- =========================================================
-- =========================================================
-- ЦИФРЫ (1..5) — БЫСТРЫЙ ВЫБОР / ПЕРЕКЛЮЧЕНИЕ ВНУТРИ СЛОТА
-- =========================================================
local function QuickSelectSlot(ply, slot)
    RebuildSlotWeapons(ply)
    local list = slotWeapons[slot] or {}
    if #list == 0 then return end

    -- Если курсор уже стоит на этом слоте — переключаем на следующее оружие (по кругу)
    if cursorActive and cursorSlot == slot then
        cursorIndex = cursorIndex + 1
        if cursorIndex > #list then
            cursorIndex = 1
        end
    else
        -- Иначе выбираем первое оружие в слоте
        cursorSlot = slot
        cursorIndex = 1
        cursorActive = true
    end

    ConfirmSelection(ply)
end
-- =========================================================
-- БЫСТРЫЙ СВАП (с показом меню)
-- =========================================================
function BOOK_DOTA:FastSwapWithMenu(direction)
    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    RebuildSlotWeapons(ply)
    local flat = BuildFlatList()
    if #flat == 0 then return end

    -- Находим текущее оружие в руках
    local currentWep = ply:GetActiveWeapon()
    local pos = 0

    if IsValid(currentWep) then
        for i, e in ipairs(flat) do
            if e.wep == currentWep then
                pos = i
                break
            end
        end
    end

    -- Если не нашли (например, в руках что-то не из библиотеки) — начинаем с 1
    if pos == 0 then
        if direction < 0 then pos = #flat else pos = 1 end
    else
        pos = pos + direction
    end

    -- Зацикливаем
    if pos > #flat then pos = 1 end
    if pos < 1 then pos = #flat end

    -- Устанавливаем курсор
    local e = flat[pos]
    cursorSlot = e.slot
    cursorIndex = e.index
    cursorActive = true

    -- Переключаем оружие
    RunConsoleCommand("use", e.wep:GetClass())

    -- Показываем меню на короткое время (например, 1 секунда)
    menuShowUntil = CurTime() + 0.4
end
-- =========================================================
-- ПЕРЕХВАТ КЛАВИШ
-- =========================================================
hook.Add("PlayerButtonDown", "BookDota_WeaponSlotKeys", function(ply, button)
    if ply ~= LocalPlayer() then return end
    if vgui.CursorVisible() and IsValid(vgui.GetKeyboardFocus()) then return end
    if ply:GetNWBool("InLobby", false) then return end

    local t = ply:Team()
    if t ~= 2 and t ~= 3 then return end

    -- Цифры — быстрый выбор
    local slot = nil
    if button == KEY_1 then slot = 1
    elseif button == KEY_2 then slot = 2
    elseif button == KEY_3 then slot = 3
    elseif button == KEY_4 then slot = 4
    elseif button == KEY_5 then slot = 5
	elseif button == KEY_6 then slot = 6
    end
    if not slot then return end

    QuickSelectSlot(ply, slot)
end)
-- =========================================================
-- БЛОКИРОВКА ЛКМ НА ВРЕМЯ ВЫБОРА
-- =========================================================
hook.Add("CreateMove", "BookDota_BlockAttackWhileSelecting", function(cmd)
    if not cursorActive then
        confirmPending = false
        return
    end

    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    if ply:GetNWBool("InLobby", false) then return end

    local t = ply:Team()
    if t ~= 2 and t ~= 3 then return end

    -- Панель скрыта — НЕ сбрасываем cursorActive (иначе цифры
    -- перестанут переключать оружие в слоте). Просто выходим.
    if CurTime() > menuShowUntil then
        confirmPending = false
        return
    end

    -- Блокируем выстрел
    local attackDown = cmd:KeyDown(IN_ATTACK)
    cmd:RemoveKey(IN_ATTACK)
    cmd:RemoveKey(IN_ATTACK2)

    -- Подтверждение один раз на нажатие
    if attackDown and not confirmPending then
        confirmPending = true
        timer.Simple(0, function()
            ConfirmSelection(LocalPlayer())
        end)
    end
end)
-- =========================================================
hook.Add("PlayerBindPress", "BookDota_WeaponScroll", function(ply, bind, pressed)

    if ply ~= LocalPlayer() then return end
    if not pressed then return end
    if vgui.CursorVisible() and IsValid(vgui.GetKeyboardFocus()) then return end
    if ply:GetNWBool("InLobby", false) then return end

    local t = ply:Team()
    if t ~= 2 and t ~= 3 then return end

    if bind == "invnext" then
        MoveCursor(ply, 1)
        return true
    elseif bind == "invprev" then
        MoveCursor(ply, -1)
        return true
    end
end)

-- =========================================================
-- БЛОКИРУЕМ СТАНДАРТНЫЙ CHudWeaponSelection
-- =========================================================
function GM:HUDDrawWeaponSelection()
    -- Ничего не рисуем, у нас свой
end

-- =========================================================
-- ШРИФТЫ
-- =========================================================
surface.CreateFont("BookDota_WepSel_Title", {
    font = "Segoe UI", size = 18, weight = 900, antialias = true
})
surface.CreateFont("BookDota_WepSel_Item", {
    font = "Segoe UI", size = 15, weight = 700, antialias = true
})
surface.CreateFont("BookDota_WepSel_Num", {
    font = "Segoe UI", size = 13, weight = 900, antialias = true
})

-- =========================================================
-- ЦВЕТА
-- =========================================================
-- =========================================================
-- ЦВЕТА ПО КОМАНДЕ
-- =========================================================
local TEAM_THEMES = {
    [2] = { -- DIRE
        panel   = Color(15, 10, 12, 235),
        border  = Color(110, 30, 30, 230),
        title   = Color(220, 120, 120, 255),
        num     = Color(180, 90, 90, 230),
        numSel  = Color(255, 200, 120, 255),
        rowSel  = Color(80, 30, 30, 200),
        item    = Color(210, 200, 200, 230),
        itemSel = Color(255, 220, 150, 255),
        footer  = Color(180, 140, 140, 200),
    },
    [3] = { -- RADIANT
        panel   = Color(10, 15, 12, 235),
        border  = Color(30, 110, 30, 230),
        title   = Color(120, 220, 120, 255),
        num     = Color(90, 180, 90, 230),
        numSel  = Color(200, 255, 120, 255),
        rowSel  = Color(30, 80, 30, 200),
        item    = Color(200, 210, 200, 230),
        itemSel = Color(220, 255, 150, 255),
        footer  = Color(140, 180, 140, 200),
    },
}

local DEFAULT_THEME = TEAM_THEMES[2]

local function GetTeamTheme(ply)
    if not IsValid(ply) then return DEFAULT_THEME end
    return TEAM_THEMES[ply:Team()] or DEFAULT_THEME
end

-- =========================================================
-- HUD
-- =========================================================
hook.Add("PostDrawHUD", "BookDota_WeaponSelectionHUD", function()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    if CurTime() > menuShowUntil then return end
    if not cursorSlot then return end

    local theme = GetTeamTheme(ply)

    RebuildSlotWeapons(ply)

    -- Только непустые слоты
        local visibleSlots = {}
    for slot = 1, table.Count(SLOT_CATEGORIES) do
        if #(slotWeapons[slot] or {}) > 0 then
            visibleSlots[#visibleSlots + 1] = slot
        end
    end
    if #visibleSlots == 0 then return end

    local rowH = 24
    local slotTitleH = 22
    local slotGap = 8
    local padX = 14
    local padY = 10
    local titleH = 26
    local footerH = 22

    local totalH = titleH + padY + footerH
    for _, slot in ipairs(visibleSlots) do
        totalH = totalH + slotTitleH + #(slotWeapons[slot]) * rowH + slotGap
    end

    local panelW = 260
    local scrW, scrH = ScrW(), ScrH()
    local x = scrW - panelW - 20
    local y = scrH - totalH - 20
    if BOOK_DOTA.HUDLayout and BOOK_DOTA.HUDLayout.GetPosition then
        x, y = BOOK_DOTA.HUDLayout.GetPosition("weaponselect", x, y)
    end

    -- Панель
    draw.RoundedBox(6, x - 2, y - 2, panelW + 4, totalH + 4, Color(0, 0, 0, 180))
    draw.RoundedBox(5, x, y, panelW, totalH, theme.panel)
    surface.SetDrawColor(theme.border)
    surface.DrawOutlinedRect(x, y, panelW, totalH, 1)

    -- Заголовок
    draw.SimpleTextOutlined(
        "WEAPON SELECT",
        "BookDota_WepSel_Title",
        x + padX, y + padY,
        theme.title,
        TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP,
        1, Color(0, 0, 0, 200)
    )
    surface.SetDrawColor(theme.border)
    surface.DrawRect(x + padX, y + titleH, panelW - padX * 2, 1)

    -- Слоты
    local curY = y + titleH + padY

    for _, slot in ipairs(visibleSlots) do
        local list = slotWeapons[slot] or {}
  local catName = GetSlotTitle(slot)

        draw.SimpleTextOutlined(
            slot .. "  •  " .. string.upper(catName),
            "BookDota_WepSel_Num",
            x + padX, curY,
            theme.numSel,
            TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP,
            1, Color(0, 0, 0, 180)
        )
        curY = curY + slotTitleH

        for i, wep in ipairs(list) do
            if not IsValid(wep) then continue end

            local isCursor = (cursorSlot == slot and cursorIndex == i)

            if isCursor then
                draw.RoundedBox(3, x + 4, curY, panelW - 8, rowH, theme.rowSel)
                surface.SetDrawColor(theme.border)
                surface.DrawOutlinedRect(x + 4, curY, panelW - 8, rowH, 1)
            end

            local stored = weapons.GetStored(wep:GetClass())
            local name = stored and stored.PrintName or wep:GetClass()

            draw.SimpleTextOutlined(
                name,
                "BookDota_WepSel_Item",
                x + padX + 12, curY + rowH / 2,
                isCursor and theme.itemSel or theme.item,
                TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER,
                1, Color(0, 0, 0, 200)
            )

            curY = curY + rowH
        end

        curY = curY + slotGap
    end

    -- Футер
    local footerY = y + totalH - footerH / 2
    surface.SetDrawColor(theme.border)
    surface.DrawRect(x + padX, y + totalH - footerH, panelW - padX * 2, 1)

    draw.SimpleTextOutlined(
        "Scroll to browse   •   LMB to select",
        "BookDota_WepSel_Num",
        x + panelW / 2, footerY,
        theme.footer,
        TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
        1, Color(0, 0, 0, 180)
    )
end)

-- =========================================================
-- БЛОКИРОВКА +ATTACK / +ATTACK2 НА УРОВНЕ BINDPRESS
-- =========================================================
-- =========================================================
-- БЛОКИРОВКА +ATTACK И ПОДТВЕРЖДЕНИЕ ЧЕРЕЗ BINDPRESS
-- =========================================================
hook.Add("PlayerBindPress", "BookDota_BlockAttackBind", function(ply, bind, pressed)
    if ply ~= LocalPlayer() then return end
    if not cursorActive then
        confirmPending = false
        return
    end

    -- Не работаем в лобби или вне матча
    if ply:GetNWBool("InLobby", false) then return end
    local t = ply:Team()
    if t ~= 2 and t ~= 3 then return end

    -- Если меню уже скрыто — сбрасываем подтверждение
    if CurTime() > menuShowUntil then
        confirmPending = false
        return
    end

    -- Съедаем нажатие ЛКМ / ПКМ, чтобы свэп не активировал PrimaryAttack
    if bind == "+attack" or bind == "+attack2" then
        -- Подтверждение выбора (один раз на нажатие)
        if pressed and not confirmPending and bind == "+attack" then
            confirmPending = true
            timer.Simple(0, function()
                ConfirmSelection(LocalPlayer())
            end)
        end
        return true  -- блокируем передачу в оружие
    end
end)