BOOK_DOTA = BOOK_DOTA or {}

if not CLIENT then return end

-- =========================================================
-- ТЕМА И ШРИФТЫ
-- =========================================================
local THEME = {
    shadow      = Color(0, 0, 0, 180),
    frameOuter  = Color(45, 50, 55, 255),
    frameInner  = Color(12, 14, 16, 245),
    cornerTop   = Color(110, 120, 130, 220),
    cornerBot   = Color(30, 35, 40, 255),
    value       = Color(235, 235, 235, 255),
    title       = Color(255, 220, 120, 255),
    dim         = Color(150, 150, 160, 220),
    btn         = Color(60, 100, 60, 240),
    btnHover    = Color(80, 140, 80, 240),
    btnDeny     = Color(80, 50, 50, 240),
    btnNeut     = Color(40, 45, 55, 240),
    btnNeutHov  = Color(60, 70, 85, 240),
}

surface.CreateFont("BookDota_MM_Title", { font = "Segoe UI", size = 96, weight = 900, antialias = true })
surface.CreateFont("BookDota_MM_Sub",   { font = "Segoe UI", size = 72, weight = 700, antialias = true })
surface.CreateFont("BookDota_MM_Btn",   { font = "Segoe UI", size = 20, weight = 800, antialias = true })
surface.CreateFont("BookDota_MM_Small", { font = "Segoe UI", size = 16, weight = 600, antialias = true })

local mainFrame = nil
local BgMaterials = {}
local currentBgIndex = 1
local nextBgIndex = 2
local MenuMuted = false

local MenuTracks = {
    "dota/menu_music_1.ogg",
    "dota/menu_music_2.ogg",
    "dota/menu_music_3.ogg",
    "dota/menu_music_4.ogg",
    "dota/menu_music_5.ogg",
}

local STRIP_COUNT = 6
local ITEM_SIZE = 50
local ITEM_GAP = 10
local STRIP_WIDTH = ITEM_SIZE + 20
local STRIP_SPEED = 50
local ITEMS_PER_STRIP = 30

local Backgrounds = {
    "dota/bg1.png",
    "dota/bg2.png",
    "dota/bg3.png",
}

-- ПУЛ КАРТИНОК ПЕРСОНАЖЕЙ
local ImagesG = {
  --  "dota/g1.png",
  --  "dota/g2.png",
  --  "dota/g3.png",
  --  "dota/g4.png",
}
local ImagesB = {
  --  "dota/b1.png",
  --  "dota/b2.png",
  --  "dota/b3.png",
  --  "dota/b4.png",
}

-- Иконки предметов
local MasterItemIcons = {}
local ICON_CACHE = {}

local function GetEquipIcon(class)
    if not class or class == "" then return nil end
    if ICON_CACHE[class] ~= nil then return ICON_CACHE[class] or nil end
    local path = "dota/" .. class .. ".png"
    if not file.Exists("materials/" .. path, "GAME") then
        ICON_CACHE[class] = false
        return nil
    end
    local mat = Material(path, "noclamp smooth mips")
    if not mat or mat:IsError() then
        ICON_CACHE[class] = false
        return nil
    end
    ICON_CACHE[class] = mat
    return mat
end

if EQUIPMENT and EQUIPMENT.Definitions then
    for classname, _ in pairs(EQUIPMENT.Definitions) do
        local mat = GetEquipIcon(classname)
        if mat then table.insert(MasterItemIcons, mat) end
    end
end

for _, path in ipairs(Backgrounds) do
    local mat = Material(path)
    if mat and not mat:IsError() then
        table.insert(BgMaterials, mat)
    end
end
if #BgMaterials == 0 then
    table.insert(BgMaterials, Material("vgui/avatar_default"))
end

-- =========================================================
-- ФУНКЦИИ МУЗЫКИ
-- =========================================================
local function StopMenuMusic()
    if BookDotaMusic and BookDotaMusic.menuSound then
        BookDotaMusic.menuSound:Stop()
        BookDotaMusic.menuSound = nil
    end
    if BookDotaMusic and BookDotaMusic.savedTrack and IsValid(LocalPlayer()) then
        local track = BookDotaMusic.savedTrack
        local volume = BOOK_DOTA.CONFIG.MUSIC.volume or 0.5
        local userVol = 1
        local cvVol = GetConVar("bookdota_music_volume")
        if cvVol then userVol = math.Clamp(cvVol:GetFloat(), 0, 1) end

        local snd = CreateSound(LocalPlayer(), track)
        if snd then
            snd:PlayEx(volume * userVol, 100)
            BookDotaMusic.current = snd
            BookDotaMusic.track = track
        end
        BookDotaMusic.savedTrack = nil
    elseif BOOK_DOTA.Menu_SavedTrack and IsValid(LocalPlayer()) then
        local track = BOOK_DOTA.Menu_SavedTrack
        local volume = BOOK_DOTA.Menu_SavedVolume or 0.5
        local userVol = 1
        local cvVol = GetConVar("bookdota_music_volume")
        if cvVol then userVol = math.Clamp(cvVol:GetFloat(), 0, 1) end

        local snd = CreateSound(LocalPlayer(), track)
        if snd then
            snd:PlayEx(volume * userVol, 100)
            BookDotaMusic.current = snd
            BookDotaMusic.track = track
        end
        BOOK_DOTA.Menu_SavedTrack = nil
    end
end

-- =========================================================
-- ЗАКРЫТИЕ ГЛАВНОГО МЕНЮ (единая точка)
-- =========================================================
function BOOK_DOTA.CloseMainMenu()
    if IsValid(mainFrame) then
        mainFrame:Remove()
    end
    mainFrame = nil
end
_G.BookDotaCloseMainMenu = BOOK_DOTA.CloseMainMenu

-- =========================================================
-- ОТКРЫТИЕ ГЛАВНОГО МЕНЮ
-- =========================================================
function BOOK_DOTA.OpenMainMenu()
    -- Защита от повторного открытия
    if IsValid(mainFrame) then return end

    local f = vgui.Create("DPanel")
    mainFrame = f
    f:SetSize(ScrW(), ScrH())
    f:SetPos(0, 0)
    f:MakePopup()
    f:SetPaintBackground(false)
    f:SetZPos(50)

    currentBgIndex = 1
    nextBgIndex = 2
    if nextBgIndex > #BgMaterials then nextBgIndex = 1 end
    BOOK_DOTA.MenuOpen = true

    -- Включаем музыку
    local menuTrack = MenuTracks[math.random(#MenuTracks)]
    if menuTrack and IsValid(LocalPlayer()) then
        if BookDotaMusic and BookDotaMusic.current then
            BookDotaMusic.current:Stop()
            BookDotaMusic.savedTrack = BookDotaMusic.track
            BookDotaMusic.track = nil
            BookDotaMusic.current = nil
        end
        local snd = CreateSound(LocalPlayer(), menuTrack)
        if snd then
            snd:PlayEx(MenuMuted and 0 or 0.5, 100)
            BookDotaMusic.menuSound = snd
        end
    end

    local bgChangeTime = CurTime() + 20
    local fadeStartTime = -1
    local fadeDuration = 2.0
    local fadeProgress = 0

    -- =========================================================
    -- ЛЕНТЫ С ПРЕДМЕТАМИ
    -- =========================================================
    local strips = {}
    if #MasterItemIcons > 0 then
        for i = 1, STRIP_COUNT do
            local isLeft = (i <= 3)
            local index = isLeft and i or (i - 3)
            local direction = (index % 2 == 1) and 1 or -1
            local startX = isLeft and (20 + (index - 1) * (STRIP_WIDTH + 15)) or (ScrW() - 20 - STRIP_WIDTH - (index - 1) * (STRIP_WIDTH + 15))

            local stripItems = {}
            for j = 1, ITEMS_PER_STRIP do
                table.insert(stripItems, MasterItemIcons[math.random(#MasterItemIcons)])
            end

            local strip = vgui.Create("DPanel", f)
            strip:SetPos(startX, 100)
            strip:SetSize(STRIP_WIDTH, ScrH() - 200)
            strip:SetZPos(-1)
            strip.Paint = function(self, w, h)
                local totalH = h
                local totalItemsH = #stripItems * (ITEM_SIZE + ITEM_GAP)
                local offset = (CurTime() * STRIP_SPEED * direction) % totalItemsH
                if direction < 0 then offset = offset - totalItemsH end

                for count = -1, math.ceil(totalH / totalItemsH) do
                    local loopOffsetY = offset + (count * totalItemsH)
                    for j, mat in ipairs(stripItems) do
                        local yPos = loopOffsetY + (j - 1) * (ITEM_SIZE + ITEM_GAP)
                        if yPos > -ITEM_SIZE and yPos < h + ITEM_SIZE then
                            local drawY = yPos
                            local drawX = (w - ITEM_SIZE) / 2
                            draw.RoundedBox(6, drawX, drawY, ITEM_SIZE, ITEM_SIZE, Color(20, 24, 28, 220))
                            surface.SetMaterial(mat)
                            surface.SetDrawColor(255, 255, 255, 200)
                            surface.DrawTexturedRect(drawX + 4, drawY + 4, ITEM_SIZE - 8, ITEM_SIZE - 8)
                            surface.SetDrawColor(70, 80, 90, 255)
                            surface.DrawOutlinedRect(drawX, drawY, ITEM_SIZE, ITEM_SIZE, 1)
                        end
                    end
                end
            end
            table.insert(strips, strip)
        end
    end

    -- =========================================================
    -- ПЕРСОНАЖИ
    -- =========================================================
    local centerX = ScrW() / 2
    local bottomY = ScrH() - 100

    local function CreateCharImage(path, xOffset, yOffset, scale, aspectRatio)
        local mat = Material(path)
        if not mat or mat:IsError() then return end
        local aspect = aspectRatio or 0.7
        local finalH = 600 * scale
        local finalW = finalH * aspect

        local panel = vgui.Create("DPanel", f)
        panel:SetPos(centerX + xOffset - finalW / 2, bottomY - finalH + yOffset)
        panel:SetSize(finalW, finalH)
        panel:SetMouseInputEnabled(false)
        panel:SetZPos(0)

        panel.Paint = function(self, w2, h2)
            surface.SetMaterial(mat)
            surface.SetDrawColor(255, 255, 255, 255)
            surface.DrawTexturedRect(0, 0, w2, h2)
        end

        local baseY, baseX = panel:GetY(), panel:GetX()
        local speed = math.random(10, 20) / 10
        local phase = math.random(0, 360)
        local hookName = "CharFloat_" .. tostring(CurTime()) .. "_" .. math.random(1000, 9999)

        panel.OnRemove = function() hook.Remove("Think", hookName) end
        hook.Add("Think", hookName, function()
            if not IsValid(panel) then hook.Remove("Think", hookName); return end
            panel:SetPos(baseX, baseY + math.sin(CurTime() * speed + phase) * 8)
        end)
    end

    local leftLayout = {
        { xOff = -650, yOff = -120, scale = 0.85, aspect = 0.68 },
        { xOff = -480, yOff = -80,  scale = 0.80, aspect = 0.9 },
        { xOff = -320, yOff = -40,  scale = 0.95, aspect = 0.6 },
        { xOff = -160, yOff = 0,    scale = 1.35, aspect = 0.4 },
    }
    local rightLayout = {
        { xOff = 650, yOff = -120, scale = 0.85, aspect = 0.85 },
        { xOff = 580, yOff = -80,  scale = 0.70, aspect = 1.05 },
        { xOff = 320, yOff = -40,  scale = 1.1,  aspect = 0.7 },
        { xOff = 160, yOff = 0,    scale = 1.0,  aspect = 1 },
    }

    for i, path in ipairs(ImagesG) do
        if leftLayout[i] then CreateCharImage(path, leftLayout[i].xOff, leftLayout[i].yOff, leftLayout[i].scale, leftLayout[i].aspect) end
    end
    for i, path in ipairs(ImagesB) do
        if rightLayout[i] then CreateCharImage(path, rightLayout[i].xOff, rightLayout[i].yOff, rightLayout[i].scale, rightLayout[i].aspect) end
    end

    -- =========================================================
    -- ФОН
    -- =========================================================
    f.Paint = function(self, w, h)
        local now = CurTime()
        if fadeStartTime < 0 and now >= bgChangeTime then
            fadeStartTime = now
            nextBgIndex = currentBgIndex + 1
            if nextBgIndex > #BgMaterials then nextBgIndex = 1 end
        end
        if fadeStartTime >= 0 then
            fadeProgress = math.Clamp((now - fadeStartTime) / fadeDuration, 0, 1)
            if fadeProgress >= 1 then
                currentBgIndex = nextBgIndex
                fadeStartTime = -1
                bgChangeTime = now + 20
            end
        end
        local matCurrent = BgMaterials[currentBgIndex]
        if matCurrent then
            surface.SetMaterial(matCurrent)
            surface.SetDrawColor(255, 255, 255, 255)
            surface.DrawTexturedRect(0, 0, w, h)
        end
        if fadeStartTime >= 0 then
            local matNext = BgMaterials[nextBgIndex]
            if matNext then
                surface.SetMaterial(matNext)
                surface.SetDrawColor(255, 255, 255, math.floor(fadeProgress * 255))
                surface.DrawTexturedRect(0, 0, w, h)
            end
        end
        surface.SetDrawColor(0, 0, 0, 150)
        surface.DrawRect(0, 0, w, h)
    end

    -- =========================================================
    -- ОВЕРЛЕЙ (ТЕКСТ И ЛОГО)
    -- =========================================================
    local uiOverlay = vgui.Create("DPanel", f)
    uiOverlay:Dock(FILL)
    uiOverlay:SetMouseInputEnabled(false)
    uiOverlay:SetZPos(10)
    uiOverlay.Paint = function(self, w, h)
        local barHeight = 100
        draw.RoundedBox(0, 0, 0, w, barHeight, Color(10, 12, 14, 255))
        surface.SetDrawColor(THEME.cornerTop)
        surface.DrawRect(0, barHeight - 2, w, 2)

        draw.RoundedBox(0, 0, h - barHeight, w, barHeight, Color(10, 12, 14, 255))
        surface.SetDrawColor(THEME.cornerTop)
        surface.DrawRect(0, h - barHeight, w, 2)

        local iconSize = 80
        local iconX = (w - iconSize) / 2
        local iconY = barHeight + 15
        local logoMat = Material("dota/logo.png")
        if logoMat and not logoMat:IsError() then
            surface.SetMaterial(logoMat)
            surface.SetDrawColor(255, 255, 255, 255)
            surface.DrawTexturedRect(iconX, iconY, iconSize, iconSize)
        else
            draw.SimpleText("LOTB", "BookDota_MM_Sub", iconX + iconSize/2, iconY + iconSize/2, Color(180, 0, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        local textX = w / 2
        local textY = iconY + iconSize + 10
        local colorWhite = Color(255, 255, 255, 255)
        local colorPurple = Color(180, 0, 255, 255)

        local function DrawGlowText(text, font, x, y, color)
            for i = 1, 3 do
                local offset = i * 1.1
                local alpha = math.floor(60 - i * 12)
                local glowCol = Color(color.r, color.g, color.b, alpha)
                draw.SimpleText(text, font, x + offset, y, glowCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
                draw.SimpleText(text, font, x - offset, y, glowCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
                draw.SimpleText(text, font, x, y + offset, glowCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
                draw.SimpleText(text, font, x, y - offset, glowCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
            end
            draw.SimpleText(text, font, x, y, color, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
        end

        DrawGlowText("Library of the Banished", "BookDota_MM_Sub", textX, textY, colorWhite)
        DrawGlowText("Defence of the Ancients", "BookDota_MM_Title", textX, textY + 45, colorPurple)
    end

    f.OnRemove = function()
        BOOK_DOTA.MenuOpen = false
        mainFrame = nil
        StopMenuMusic()
    end

    -- =========================================================
    -- КНОПКИ
    -- =========================================================
    local btnW, btnH = 190, 56
    local btnGap = 15
    local baseX = f:GetWide() - btnW - 40
    local baseY = f:GetTall() - 78

    local function MakeButton(x, text, bgCol, bgHover, onClick)
        local b = vgui.Create("DButton", f)
        b:SetPos(x, baseY)
        b:SetSize(btnW, btnH)
        b:SetText("")
        b:SetZPos(11)
        b.DrawText = function() end
        b.DrawTextOver = function() end

        b.Paint = function(self, w, h)
            local bg = self:IsHovered() and bgHover or bgCol
            draw.RoundedBox(4, 0, 0, w, h, bg)
            surface.SetDrawColor(self:IsHovered() and THEME.cornerTop or THEME.frameOuter)
            surface.DrawOutlinedRect(0, 0, w, h, 1)
            surface.SetDrawColor(THEME.cornerTop)
            surface.DrawRect(2, 2, w - 4, 1)
            draw.SimpleText(text, "BookDota_MM_Btn", w / 2, h / 2, THEME.value, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        b.DoClick = function()
            surface.PlaySound("dota/Ui_buttonclick.ogg")
            onClick()
        end
        return b
    end

    -- 1. LEAVE
    MakeButton(baseX, "LEAVE", THEME.btnDeny, Color(120, 60, 60, 240), function()
        StopMenuMusic()
        RunConsoleCommand("disconnect")
    end)

    local isDefense = (BOOK_DOTA.GAME_MODE == 4)

    if isDefense then
        MakeButton(baseX - (btnW + btnGap), "JOIN DEFENSE", THEME.btn, THEME.btnHover, function()
            StopMenuMusic()
            BOOK_DOTA.UIFlow = "roleselect"
            BOOK_DOTA.CloseMainMenu()
            OpenRoleSelect(3)
        end)
    else
        MakeButton(baseX - (btnW + btnGap), "JOIN BATTLE", THEME.btn, THEME.btnHover, function()
            StopMenuMusic()
            BOOK_DOTA.UIFlow = "teamselect"
            BOOK_DOTA.CloseMainMenu()
            OpenTeamSelect()
        end)
    end

    -- 3. MUTE / UNMUTE
    local muteBtn
    muteBtn = MakeButton(baseX - (btnW + btnGap) * 2, MenuMuted and "UNMUTE MUSIC" or "MUTE MUSIC", THEME.btnNeut, THEME.btnNeutHov, function()
        MenuMuted = not MenuMuted
        if BookDotaMusic and BookDotaMusic.menuSound then
            if MenuMuted then
                BookDotaMusic.menuSound:Stop()
            else
                BookDotaMusic.menuSound:PlayEx(0.5, 100)
            end
        end
        if IsValid(muteBtn) then
            muteBtn:SetText(MenuMuted and "UNMUTE MUSIC" or "MUTE MUSIC")
        end
    end)

    -- 4. HELP (F4)
    MakeButton(baseX - (btnW + btnGap) * 3, "BINDS & HELP", THEME.btnNeut, THEME.btnNeutHov, function()
        RunConsoleCommand("bookdota_info")
    end)

    -- 5. STATISTICS (F3)
    MakeButton(baseX - (btnW + btnGap) * 4, "STATISTICS", THEME.btnNeut, THEME.btnNeutHov, function()
        RunConsoleCommand("bookdota_stats_open")
    end)
end

-- =========================================================
-- СЕТЬ: единый UI-флоу
-- =========================================================
net.Receive("BookDota_UIFlow", function()
    local flow = net.ReadString()
    BOOK_DOTA.UIFlow = flow

    if flow == "main" then
        if IsValid(mainFrame) then return end
        BOOK_DOTA.OpenMainMenu()
    elseif flow == "teamselect" then
        BOOK_DOTA.CloseMainMenu()
        OpenTeamSelect()
    elseif flow == "roleselect" then
        BOOK_DOTA.CloseMainMenu()
        -- конкретную команду клиент сам передаёт в OpenRoleSelect,
        -- сервер лишь сигналит, что нужно вернуть выбор роли.
        -- (используется только при defense-режиме)
        if BOOK_DOTA.GAME_MODE == 4 then
            OpenRoleSelect(3)
        end
    elseif flow == "game" then
        BOOK_DOTA.CloseMainMenu()
        if IsValid(_G._BookDotaRoleSelectFrame) then
            _G._BookDotaRoleSelectFrame:Remove()
        end
    end
end)

-- =========================================================
-- FAILSAFE: только если UI должен быть main, а его нет
-- =========================================================
hook.Add("Think", "BookDota_MainMenu_Failsafe", function()
    if CurTime() < (BOOK_DOTA._nextMenuCheck or 0) then return end
    BOOK_DOTA._nextMenuCheck = CurTime() + 2

    if BOOK_DOTA.UIFlow ~= "main" then return end
    if IsValid(mainFrame) then return end
    if IsValid(vgui.GetKeyboardFocus()) then return end
    if IsValid(_G._BookDotaInfoFrame) then return end

    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    if not ply:GetNWBool("InLobby", false) then return end
    if ply:Team() == 2 or ply:Team() == 3 then return end

    net.Start("BookDota_RequestMainMenu")
    net.SendToServer()
end)

-- =========================================================
-- CLEANUP
-- =========================================================
hook.Add("InitPostEntity", "BookDota_MainMenu_Cleanup", function()
    BOOK_DOTA.CloseMainMenu()
end)

-- =========================================================
-- Команда для ручного открытия главного меню (отладка)
-- =========================================================
concommand.Add("bookdota_menu", function()
    BOOK_DOTA.UIFlow = "main"
    BOOK_DOTA.OpenMainMenu()
end)