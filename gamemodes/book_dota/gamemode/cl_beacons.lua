BOOK_DOTA = BOOK_DOTA or {}
-- =========================================================
-- НАСТРОЙКИ ОТОБРАЖЕНИЯ
-- =========================================================
local cvBeaconMode = CreateClientConVar(
    "bookdota_beacon_mode", "0", true, false,
    "0=always, 1=disabled, 2=hold to show, 3=hold to hide, 4=toggle"
)
local cvBeaconKey = CreateClientConVar(
    "bookdota_bind_beacon", tostring(KEY_H), true, false,
    "Beacon toggle key"
)

local beaconsToggled = true

local function ShouldShowBeacons()
    local mode = tonumber(cvBeaconMode:GetString()) or 0
    if mode == 0 then return true end
    if mode == 1 then return false end

    local key = tonumber(cvBeaconKey:GetString()) or KEY_H
    if mode == 2 then return input.IsKeyDown(key) end
    if mode == 3 then return not input.IsKeyDown(key) end
    if mode == 4 then return beaconsToggled end

    return true
end

local lastBeaconToggle = 0

hook.Add("PlayerButtonDown", "BookDota_BeaconToggle", function(ply, button)
    if ply ~= LocalPlayer() then return end

    local mode = tonumber(cvBeaconMode:GetString()) or 0
    if mode ~= 4 then return end

    local key = tonumber(cvBeaconKey:GetString()) or KEY_H
    if button ~= key then return end

    if vgui.CursorVisible() and IsValid(vgui.GetKeyboardFocus()) then return end

    -- ДЕБАУНС: PlayerButtonDown на сетевых клиентах может приходить дважды.
    -- 0.15s — с запасом больше, чем двойной тап человека, но меньше, чем
    -- игрок успевает осознанно передумать.
    local now = CurTime()
    if now - lastBeaconToggle < 0.15 then
        return
    end
    lastBeaconToggle = now

    beaconsToggled = not beaconsToggled
end)

hook.Add("InitPostEntity", "BookDota_BeaconReset", function()
    beaconsToggled = true
end)
-- =========================================================
-- НАСТРОЙКИ
-- =========================================================
local MAX_DIST = 25000       -- макс. дистанция отрисовки маяка
local FADE_START = 5000      -- с какой дистанции начинается затухание
local ICON_SIZE = 32

-- Цвета команд
local TEAM_COLORS = {
    [0] = Color(200, 200, 200),  -- Нейтральный
    [2] = Color(255, 60, 60),
    [3] = Color(60, 255, 60),
}

-- Иконки (используем стандартные из GMod)
local ICON_TOWER    = Material("icon16/bricks.png")
local ICON_FOUNTAIN = Material("icon16/heart.png")
local ICON_OUTPOST  = Material("icon16/flag_blue.png")
-- =========================================================
-- ОТРИСОВКА
-- =========================================================
hook.Add("HUDPaint", "BookDota_MapBeacons", function()
    if not ShouldShowBeacons() then return end

    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    if not ply:Alive() then return end

    local myTeam = ply:Team()
    if myTeam ~= 2 and myTeam ~= 3 then return end

    local eyePos = ply:EyePos()

    -- Собираем все башни и фонтаны
    local targets = {}
    
    for _, ent in ipairs(ents.FindByClass("thaum_tower")) do
        targets[#targets + 1] = { ent = ent, icon = ICON_TOWER, class = "tower" }
    end
    
    for _, ent in ipairs(ents.FindByClass("thaum_fountain")) do
        targets[#targets + 1] = { ent = ent, icon = ICON_FOUNTAIN, class = "fountain" }
    end
	    for _, ent in ipairs(ents.FindByClass("thaum_avanpost")) do
        targets[#targets + 1] = { ent = ent, icon = ICON_OUTPOST, class = "outpost" }
    end
    for _, data in ipairs(targets) do
        local ent = data.ent
        if not IsValid(ent) then continue end
        
        -- Если башня/фонтан мертвы, не рисуем
        if ent.Health and ent:Health() <= 0 then continue end

        -- Проверяем команду
                if not ent.GetTeamId then continue end
        local entTeam = ent:GetTeamId()
        if entTeam ~= 0 and entTeam ~= 2 and entTeam ~= 3 then continue end

        -- Проверяем дистанцию
        local pos = ent:WorldSpaceCenter()
        local dist = eyePos:Distance(pos)
        if dist > MAX_DIST then continue end

        -- Проверяем, виден ли на экране
        local scr = pos:ToScreen()
        if not scr.visible then continue end

        -- Цвет (свой — зеленый/красный, чужой — тоже, но можно сделать темнее)
        local col = TEAM_COLORS[entTeam] or Color(255, 255, 255)
        
        -- Прозрачность (затухание на расстоянии)
        local alpha = 255
        if dist > FADE_START then
            alpha = math.floor(255 * (1 - (dist - FADE_START) / (MAX_DIST - FADE_START)))
        end
        alpha = math.Clamp(alpha, 0, 255)
        
        -- Если игрок смотрит прямо на энтити, можно скрыть маяк, чтобы не мешал
        -- (опционально, можно убрать)
        local tr = ply:GetEyeTrace()
        if tr.Entity == ent then
            alpha = math.min(alpha, 50) -- почти невидимый
        end

        if alpha <= 5 then continue end

        local finalCol = Color(col.r, col.g, col.b, alpha)
        local bgCol = Color(0, 0, 0, alpha * 0.6)

        -- =========================================================
        -- РИСУЕМ ИКОНКУ
        -- =========================================================
        local iconSize = ICON_SIZE
        local ix = scr.x - iconSize / 2
        local iy = scr.y - iconSize / 2

        -- Фон (кружок)
        draw.RoundedBox(iconSize / 2, ix - 2, iy - 2, iconSize + 4, iconSize + 4, bgCol)

        -- Сама иконка
        surface.SetMaterial(data.icon)
        surface.SetDrawColor(finalCol)
        surface.DrawTexturedRect(ix, iy, iconSize, iconSize)

        -- =========================================================
        -- ПОЛОСКА HP (если видна)
        -- =========================================================
                -- =========================================================
        -- ПОЛОСКА HP (если видна)
        -- =========================================================
        local hp = ent:Health()
        local maxHp = ent:GetMaxHealth()
        
        if maxHp and maxHp > 0 and hp > 0 then
            local frac = math.Clamp(hp / maxHp, 0, 1)
            
            local barW = 48
            local barH = 6
            local bx = scr.x - barW / 2
            local by = iy + iconSize + 2

            -- Фон полосы
            draw.RoundedBox(2, bx - 1, by - 1, barW + 2, barH + 2, Color(0, 0, 0, alpha))
            
            -- Заполнение
            local isInvuln = false
            if ent.GetInvulnerable then
                isInvuln = ent:GetInvulnerable()
            end
            local hpCol = isInvuln 
                and Color(150, 150, 150, alpha) 
                or  Color(col.r, col.g, col.b, alpha)

            draw.RoundedBox(1, bx, by, barW * frac, barH, hpCol)
        end
            -- Лейбл (Tower A, Outpost B, Fountain)
        local label = ent:GetNWString("BookDota_Label", "")
        if label ~= "" then
            draw.SimpleTextOutlined(
                label,
                "DermaDefaultBold",
                scr.x, iy + iconSize + 22,
                finalCol,
                TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP,
                1, Color(0, 0, 0, 255)
            )
        end
	end
	
end)