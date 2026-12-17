BOOK_DOTA = BOOK_DOTA or {}
if not CLIENT then return end

local L = BOOK_DOTA.Levels
local LOCAL = { level = 1, xp = 0, need = 0 }

surface.CreateFont("BookDota_Level_Lvl", {
    font = "Segoe UI", size = 22, weight = 900, antialias = true
})
surface.CreateFont("BookDota_Level_XP", {
    font = "Segoe UI", size = 12, weight = 800, antialias = true
})
surface.CreateFont("BookDota_Level_Floater", {
    font = "Segoe UI", size = 18, weight = 900, antialias = true
})

net.Receive("BookDota_LevelSync", function()
    LOCAL.level = net.ReadUInt(8)
    LOCAL.xp    = net.ReadUInt(16)
    LOCAL.need  = net.ReadUInt(16)
end)

net.Receive("BookDota_LevelUp", function()
    local newLevel = net.ReadUInt(8)
    chat.AddText(Color(255,255,255),
        "You reached level ", Color(255,220,120), tostring(newLevel), "!")
    surface.PlaySound("dota/ui_buy.ogg")
end)

-- =========================================================
-- Флоатер "+XP"
-- =========================================================
local XPFloaters = {}
local MAX_FLOATERS = 8

net.Receive("BookDota_XPGain", function()
    local amount = net.ReadUInt(16)
    local _level = net.ReadUInt(8)
    if amount <= 0 then return end

    local lp = LocalPlayer()
    if not IsValid(lp) then return end

    local pos = lp:WorldSpaceCenter()
        + Vector(math.Rand(-20, 20), math.Rand(-20, 20), math.Rand(50, 70))

    if #XPFloaters >= MAX_FLOATERS then
        table.remove(XPFloaters, 1)
    end

    XPFloaters[#XPFloaters + 1] = {
        pos = pos,
        amount = amount,
        startTime = CurTime(),
        life = CurTime() + 1.3,
    }
end)

hook.Add("HUDPaint", "BookDota_Level_DrawFloaters", function()
    local now = CurTime()
    for i = #XPFloaters, 1, -1 do
        local f = XPFloaters[i]
        if now > f.life then
            table.remove(XPFloaters, i)
        else
            local t = (now - f.startTime) / 1.3
            local pos = f.pos + Vector(0, 0, 60 * t)
            local scr = pos:ToScreen()
            if scr.visible then
                local alpha = 255
                if t > 0.6 then alpha = math.floor(255 * (1 - (t - 0.6) / 0.4)) end
                alpha = math.Clamp(alpha, 0, 255)
                draw.SimpleTextOutlined(
                    "+" .. f.amount .. " XP",
                    "BookDota_Level_Floater",
                    scr.x, scr.y,
                    Color(180, 120, 255, alpha),
                    TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
                    2, Color(0, 0, 0, alpha)
                )
            end
        end
    end
end)

-- =========================================================
-- Мини-индикатор уровня ПОВЕРХ портрета.
-- Рисуется через отдельную VGUI-панель, потому что DModelPanel
-- (портрет) — тоже VGUI, и HUDPaint всегда оказывается ПОД ним.
-- Панель создаётся один раз и следует за портретом.
-- =========================================================
BOOK_DOTA.GetLevelProgress = function()
    return LOCAL.level, LOCAL.xp, LOCAL.need
end

local levelPanel = nil

local function EnsureLevelPanel()
    if IsValid(levelPanel) then return end

    levelPanel = vgui.Create("DPanel")
    _G.BookDotaLevelPanel = levelPanel
    levelPanel:SetSize(96, 32)
    levelPanel:SetMouseInputEnabled(false)
    levelPanel:SetKeyboardInputEnabled(false)
    levelPanel:SetVisible(false)
    levelPanel:SetZPos(999)  -- поверх портрета

    levelPanel.Paint = function(self, w, h)
        local lvl, xp, need = LOCAL.level, LOCAL.xp, LOCAL.need
        if not lvl then return end

        local frac = (need > 0) and math.Clamp(xp / need, 0, 1) or 1

        -- Фон
        draw.RoundedBox(4, -2, -2, w + 4, h + 4, Color(0, 0, 0, 200))
        draw.RoundedBox(3, 0, 0, w, h, Color(18, 22, 26, 235))
        surface.SetDrawColor(45, 50, 55, 255)
        surface.DrawOutlinedRect(0, 0, w, h, 1)

        -- Текст "LVL N"
        draw.SimpleTextOutlined(
            "LVL " .. lvl,
            "BookDota_Level_Lvl",
            8, h / 2,
            Color(255, 220, 120),
            TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER,
            1, Color(0, 0, 0, 255)
        )

        -- XP-bar
        local barX, barY = 8, h - 9
        local barW, barH = w - 16, 4
        draw.RoundedBox(1, barX, barY, barW, barH, Color(35, 35, 35, 230))
        if frac > 0 then
            draw.RoundedBox(1, barX, barY, barW * frac, barH, Color(180, 120, 255))
        end

        -- Текст "xp / need"
        if need > 0 then
            draw.SimpleText(
                tostring(xp) .. " / " .. tostring(need),
                "BookDota_Level_XP",
                w - 8, 10,
                Color(180, 180, 190),
                TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER
            )
        else
            draw.SimpleText("MAX", "BookDota_Level_XP",
                w - 8, 10,
                Color(255, 220, 120),
                TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
    end
end

local function HideLevelPanel()
    if IsValid(levelPanel) then
        levelPanel:SetVisible(false)
    end
end

-- =========================================================
-- Обновление позиции/видимости панели.
-- Вызывается каждый кадр из Think — дёшево.
-- =========================================================
hook.Add("Think", "BookDota_Level_BadgeFollowPortrait", function()
    local ply = LocalPlayer()
    if not IsValid(ply) then HideLevelPanel(); return end

    -- Те же условия, что и для показа портрета в cl_hud.lua
    if BOOK_DOTA.ScoreboardOpen
        or ply:GetNWBool("InLobby", false)
        or not ply:Alive()
        or (ply:Team() ~= 2 and ply:Team() ~= 3)
    then
        HideLevelPanel()
        return
    end

    -- Ждём, пока портрет создан и показан
    local portrait = _G.BookDotaPortraitPanel
    if not IsValid(portrait) or not portrait:IsVisible() then
        HideLevelPanel()
        return
    end

    EnsureLevelPanel()

    -- Ставим бейдж над портретом: по X — как портрет, по Y — на 36px выше
    local px, py = portrait:GetPos()
    local offsetY = -78
    levelPanel:SetPos(px, py - offsetY)
    levelPanel:SetVisible(true)
end)