BOOK_DOTA = BOOK_DOTA or {}

-- =========================================================
-- BOOK DOTA MINIMAP - static full-area radar HUD
-- =========================================================

if not CLIENT then return end

local NET_NAME = "BookDota_Minimap_Update"

local MARKER = {
    FOUNTAIN = 1,
    TOWER = 2,
    OUTPOST = 3,
    PORTAL = 4,
    ALTAR = 5,
    SANCTUM = 6,
    ROSHAN = 7,
    PLAYER = 8,
    CREEP = 9,
    WARD = 10,
    NEUTRAL_CAMP = 11,
    TREE = 12,
    ROCK = 13,
    ROCK_BORDER = 14,
    WATCHER = 15,
    SPEED_PAD = 16,
    JUMP_PAD = 17,
    PUSHER_PAD = 18
}

local mapBounds = nil
local mapMarkers = {}
local lastMapGeometry = nil
local teleportSelectionActive = false
local teleportSelectionTier = 0
local mapOverviewHeld = false
local mapPings = {}

CreateClientConVar("bookdota_minimap_size", "280", true, false)
CreateClientConVar("bookdota_minimap_background_alpha", "242", true, false)
CreateClientConVar("bookdota_minimap_marker_alpha", "255", true, false)

local function MarkerColor(color, alpha)
    return Color(color.r, color.g, color.b, math.Clamp(color.a * alpha, 0, 255))
end

net.Receive(NET_NAME, function()
    mapBounds = {
        minX = net.ReadFloat(),
        maxX = net.ReadFloat(),
        minY = net.ReadFloat(),
        maxY = net.ReadFloat()
    }

    local count = net.ReadUInt(10)
    local markers = {}

    for i = 1, count do
        markers[i] = {
            type = net.ReadUInt(5),
            team = net.ReadUInt(2),
            pos = net.ReadVector(),
            angle = net.ReadFloat(),
            isSelf = net.ReadBool(),
            entityIndex = net.ReadUInt(16),
            name = net.ReadString()
        }
    end

    mapMarkers = markers
end)

net.Receive("BookDota_MapPing", function()
    local pos = net.ReadVector()
    local kind = net.ReadUInt(1)
    local nick = net.ReadString()
    local sid = net.ReadString()
    mapPings[sid] = { pos = pos, kind = kind, nick = nick, expires = CurTime() + 15 }
end)

local COLOR = {
    background = Color(26, 44, 47, 242), -- #1a2c2f
    backgroundInner = Color(47, 63, 68, 248), -- #2f3f44
    border = Color(75, 96, 101, 255),
    grid = Color(105, 127, 130, 75),
    ally = Color(0, 205, 75, 255),
    allyBright = Color(185, 255, 85, 255),
    enemy = Color(245, 70, 70, 255),
    neutral = Color(175, 180, 170, 255),
    purple = Color(205, 75, 255, 255),
    blue = Color(65, 185, 255, 255),
    orange = Color(255, 155, 55, 255),
    roshan = Color(255, 45, 45, 255),
    text = Color(220, 235, 225, 230),
    neutralCamp = Color(255, 155, 55, 255),
    neutralVisited = Color(135, 145, 145, 255),
    hudAccent = Color(75, 145, 225, 230),
    hudEdge = Color(28, 48, 78, 255)
}

local function GetTeamColor(team, ownTeam)
    if team == 0 then return COLOR.neutral end
    if team == ownTeam then return COLOR.ally end
    return COLOR.enemy
end

local function DrawFilledDot(x, y, radius, color)
    draw.RoundedBox(radius, math.floor(x - radius), math.floor(y - radius), radius * 2, radius * 2, color)
end

local function DrawCircleMarker(x, y, radius, color, outlineColor)
    DrawFilledDot(x, y, radius, color)
    if outlineColor then
        surface.SetDrawColor(outlineColor)
        surface.DrawCircle(x, y, radius + 1, outlineColor.r, outlineColor.g, outlineColor.b, outlineColor.a)
    end
end

local function DrawSquareMarker(x, y, radius, color)
    surface.SetDrawColor(color)
    surface.DrawRect(x - radius, y - radius, radius * 2, radius * 2)
    surface.SetDrawColor(15, 20, 18, math.floor(color.a * 0.9))
    surface.DrawOutlinedRect(x - radius, y - radius, radius * 2, radius * 2, 1)
end

local function DrawHollowSquareMarker(x, y, radius, color)
    surface.SetDrawColor(color)
    surface.DrawOutlinedRect(
        math.floor(x - radius), math.floor(y - radius),
        math.ceil(radius * 2), math.ceil(radius * 2), 1.5
    )
end

local function DrawTriangle(x, y, angle, size, color)
    local rad = math.rad(-angle)
    local fx, fy = math.cos(rad), math.sin(rad)
    local rx, ry = -fy, fx

    local tipX, tipY = x + fx * size, y + fy * size
    local backX, backY = x - fx * size * 0.72, y - fy * size * 0.72
    local half = size * 0.72

    draw.NoTexture()
    surface.SetDrawColor(color)
    surface.DrawPoly({
        { x = tipX, y = tipY },
        { x = backX + rx * half, y = backY + ry * half },
        { x = backX - rx * half, y = backY - ry * half }
    })
end

local function DrawHollowTriangle(x, y, angle, size, color)
    local rad = math.rad(-angle)
    local fx, fy = math.cos(rad), math.sin(rad)
    local rx, ry = -fy, fx

    local tipX, tipY = x + fx * size, y + fy * size
    local backX, backY = x - fx * size * 0.72, y - fy * size * 0.72
    local half = size * 0.72
    local leftX, leftY = backX + rx * half, backY + ry * half
    local rightX, rightY = backX - rx * half, backY - ry * half

    surface.SetDrawColor(color)
    surface.DrawLine(tipX, tipY, leftX, leftY)
    surface.DrawLine(leftX, leftY, rightX, rightY)
    surface.DrawLine(rightX, rightY, tipX, tipY)
end

local function DrawPlayerArrow(x, y, angle, size, color)
    DrawTriangle(x, y, angle, size, color)
    surface.SetDrawColor(10, 20, 14, math.floor(color.a * 0.9))
    surface.DrawCircle(x, y, 1.5, 10, 20, 14, math.floor(color.a * 0.9))
end

local function DrawWardEye(x, y, color)
    surface.SetDrawColor(color)
    surface.DrawCircle(x, y, 3.2, color.r, color.g, color.b, color.a)
    surface.DrawCircle(x, y, 2.2, color.r, color.g, color.b, color.a)
    draw.RoundedBox(2, x - 1.2, y - 1.2, 2.4, 2.4, color)
end

local function DrawMapMarker(marker, mapX, mapY, mapW, mapH, ownTeam, bounds)
    local rangeX = math.max(bounds.maxX - bounds.minX, 1)
    local rangeY = math.max(bounds.maxY - bounds.minY, 1)

    local worldX = (marker.pos.x - bounds.minX) / rangeX
    local worldY = (marker.pos.y - bounds.minY) / rangeY

    local x = mapX + worldX * mapW
    local y = mapY + (1 - worldY) * mapH

    if x < mapX - 10 or x > mapX + mapW + 10 then return end
    if y < mapY - 10 or y > mapY + mapH + 10 then return end

    local markerAlphaCV = GetConVar("bookdota_minimap_marker_alpha")
    local markerAlpha = math.Clamp((markerAlphaCV and markerAlphaCV:GetFloat() or 255) / 255, 0, 1)
    local teamColor = MarkerColor(GetTeamColor(marker.team, ownTeam), markerAlpha)

    if marker.type == MARKER.FOUNTAIN then
        DrawCircleMarker(x, y, 6, teamColor, MarkerColor(Color(8, 15, 13, 255), markerAlpha))
    elseif marker.type == MARKER.TOWER then
        DrawCircleMarker(x, y, 4, teamColor, MarkerColor(Color(8, 15, 13, 255), markerAlpha))
    elseif marker.type == MARKER.OUTPOST then
        surface.SetDrawColor(teamColor)
        surface.DrawCircle(x, y, 4.5, teamColor.r, teamColor.g, teamColor.b, teamColor.a)
        surface.DrawCircle(x, y, 2.5, teamColor.r, teamColor.g, teamColor.b, teamColor.a)
    elseif marker.type == MARKER.PORTAL then
        DrawCircleMarker(x, y, 3.5, MarkerColor(COLOR.purple, markerAlpha), MarkerColor(Color(65, 20, 80, 255), markerAlpha))
    elseif marker.type == MARKER.ALTAR then
        -- Altar of Restoration heals in the current entity code.
        DrawSquareMarker(x, y, 4.2, MarkerColor(COLOR.blue, markerAlpha))
    elseif marker.type == MARKER.SANCTUM then
        -- Sanctum is the trade/purchase location in the current entity code.
        DrawSquareMarker(x, y, 4.2, MarkerColor(COLOR.orange, markerAlpha))
    elseif marker.type == MARKER.SPEED_PAD then
        DrawHollowSquareMarker(x, y, 1.75, MarkerColor(Color(80, 255, 115, 255), markerAlpha))
    elseif marker.type == MARKER.JUMP_PAD then
        DrawHollowSquareMarker(x, y, 1.75, MarkerColor(Color(80, 190, 255, 255), markerAlpha))
    elseif marker.type == MARKER.PUSHER_PAD then
        DrawHollowSquareMarker(x, y, 1.75, MarkerColor(Color(255, 190, 75, 255), markerAlpha))
    elseif marker.type == MARKER.ROSHAN then
        DrawTriangle(x, y, 0, 8, MarkerColor(COLOR.roshan, markerAlpha))
    elseif marker.type == MARKER.PLAYER then
        if marker.isSelf then
            DrawPlayerArrow(x, y, marker.angle, 7.5, MarkerColor(COLOR.allyBright, markerAlpha))
        elseif marker.team == ownTeam then
            DrawPlayerArrow(x, y, marker.angle, 4.8, teamColor)
        else
            DrawPlayerArrow(x, y, marker.angle, 5.5, MarkerColor(COLOR.enemy, markerAlpha))
        end
    elseif marker.type == MARKER.CREEP then
        DrawFilledDot(x, y, 2, MarkerColor(COLOR.ally, markerAlpha))
    elseif marker.type == MARKER.WARD then
        DrawWardEye(x, y, MarkerColor(COLOR.allyBright, markerAlpha))
    elseif marker.type == MARKER.WATCHER then
        local watcherColor = marker.team == ownTeam
            and Color(25, 125, 65, 255)
            or Color(145, 150, 150, 255)
        DrawWardEye(x, y, MarkerColor(watcherColor, markerAlpha))
    elseif marker.type == MARKER.NEUTRAL_CAMP then
        local campColor = marker.isSelf and COLOR.neutralVisited or COLOR.neutralCamp
        DrawHollowTriangle(x, y, 90, 3.8, MarkerColor(campColor, markerAlpha))
    elseif marker.type == MARKER.TREE then
        -- Nature markers are intentionally subdued and follow map/background
        -- opacity, not the separate unit/building marker opacity setting.
        local bgAlphaCV = GetConVar("bookdota_minimap_background_alpha")
        local natureAlpha = math.floor(math.Clamp(bgAlphaCV and bgAlphaCV:GetInt() or 242, 0, 255) * 0.48)
        local outlineAlpha = math.floor(natureAlpha * 0.65)
        surface.SetDrawColor(12, 24, 25, outlineAlpha)
        surface.DrawLine(x - 1, y - 4, x - 1, y + 4)
        surface.SetDrawColor(105, 132, 112, natureAlpha)
        surface.DrawLine(x, y - 4, x, y + 4)
    elseif marker.type == MARKER.ROCK then
        -- Same subdued opacity behavior as tree markers.
        local bgAlphaCV = GetConVar("bookdota_minimap_background_alpha")
        local natureAlpha = math.floor(math.Clamp(bgAlphaCV and bgAlphaCV:GetInt() or 242, 0, 255) * 0.48)
        local outlineAlpha = math.floor(natureAlpha * 0.65)
        surface.SetDrawColor(12, 24, 25, outlineAlpha)
        surface.DrawRect(x - 3, y - 3, 6, 6)
        surface.SetDrawColor(150, 155, 160, natureAlpha)
        surface.DrawRect(x - 2, y - 2, 4, 4)
    elseif marker.type == MARKER.ROCK_BORDER then
        -- Large, solid gray circle for the rocky boundary.
        DrawFilledDot(x, y, 7, MarkerColor(Color(150, 155, 160, 255), markerAlpha))
    end
end

hook.Add("HUDPaint", "BookDota_FullAreaMinimap", function()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    local ownTeam = ply:Team()
    if ownTeam ~= 2 and ownTeam ~= 3 then return end
    if ply:GetNWBool("InLobby", false) then return end
    if not mapBounds then return end

    local sizeCV = GetConVar("bookdota_minimap_size")
    local size = math.Clamp(sizeCV and sizeCV:GetInt() or 280, 160, 480)
    local defaultX = ScrW() - size - 24
    local defaultY = ScrH() - size - 24
    local layout = BOOK_DOTA and BOOK_DOTA.HUDLayout
    local x, y = defaultX, defaultY

    if layout and layout.GetPosition then
        x, y = layout.GetPosition("minimap", defaultX, defaultY)
    end

    -- Keep the complete HUD panel on-screen even with large saved offsets.
    x = math.Clamp(x, 5, ScrW() - size - 5)
    y = math.Clamp(y, 5, ScrH() - size - 5)

    -- Compact, framed HUD panel without a title or text.
    local bgAlphaCV = GetConVar("bookdota_minimap_background_alpha")
    local bgAlpha = math.Clamp(bgAlphaCV and bgAlphaCV:GetInt() or 242, 0, 255)
    draw.RoundedBox(6, x - 5, y - 5, size + 10, size + 10, Color(0, 0, 0, math.floor(bgAlpha * 0.85)))
    draw.RoundedBox(5, x - 2, y - 2, size + 4, size + 4, Color(COLOR.hudEdge.r, COLOR.hudEdge.g, COLOR.hudEdge.b, bgAlpha))
    draw.RoundedBox(4, x, y, size, size, Color(COLOR.background.r, COLOR.background.g, COLOR.background.b, bgAlpha))

    local inset = 8
    local innerX, innerY = x + inset, y + inset
    local innerW, innerH = size - inset * 2, size - inset * 2

    -- Preserve the world aspect ratio while keeping the complete play area visible.
    local rangeX = math.max(mapBounds.maxX - mapBounds.minX, 1)
    local rangeY = math.max(mapBounds.maxY - mapBounds.minY, 1)
    local scale = math.min(innerW / rangeX, innerH / rangeY)
    local mapW, mapH = rangeX * scale, rangeY * scale
    local mapX = innerX + (innerW - mapW) * 0.5
    local mapY = innerY + (innerH - mapH) * 0.5

    draw.RoundedBox(2, innerX, innerY, innerW, innerH, Color(COLOR.backgroundInner.r, COLOR.backgroundInner.g, COLOR.backgroundInner.b, bgAlpha))

    -- Subtle radar grid.
    surface.SetDrawColor(COLOR.grid.r, COLOR.grid.g, COLOR.grid.b, math.floor(COLOR.grid.a * bgAlpha / 255))
    for i = 1, 3 do
        local gx = mapX + mapW * (i / 4)
        local gy = mapY + mapH * (i / 4)
        surface.DrawLine(gx, mapY, gx, mapY + mapH)
        surface.DrawLine(mapX, gy, mapX + mapW, gy)
    end

    lastMapGeometry = {
        x = x, y = y, size = size,
        mapX = mapX, mapY = mapY, mapW = mapW, mapH = mapH,
        bounds = mapBounds, ownTeam = ownTeam
    }

    -- Highlight the player's current visual visibility radius.
    -- The circle is projected in world units, so its scale matches the full-area map.
    local visibilityRadius = tonumber(BOOK_DOTA.FogVisibilityRadius) or 1800
    local playerPos = ply:GetPos()
    local playerMapX = mapX + ((playerPos.x - mapBounds.minX) / rangeX) * mapW
    local playerMapY = mapY + (1 - (playerPos.y - mapBounds.minY) / rangeY) * mapH
    local visibilityPixelRadius = visibilityRadius * scale

    if visibilityPixelRadius > 0 then
        local circle = {}
        local segments = 64
        circle[#circle + 1] = { x = playerMapX, y = playerMapY }

        for i = 0, segments do
            local angle = (i / segments) * math.pi * 2
            circle[#circle + 1] = {
                x = playerMapX + math.cos(angle) * visibilityPixelRadius,
                y = playerMapY + math.sin(angle) * visibilityPixelRadius
            }
        end

        -- Clip the illuminated area to the minimap's inner frame.
        render.SetScissorRect(innerX, innerY, innerX + innerW, innerY + innerH, true)
        draw.NoTexture()
        surface.SetDrawColor(185, 225, 195, 24)
        surface.DrawPoly(circle)
        surface.SetDrawColor(205, 245, 215, 145)
        surface.DrawCircle(playerMapX, playerMapY, visibilityPixelRadius,
            205, 245, 215, 145)
        render.SetScissorRect(0, 0, 0, 0, false)
    end

    -- Static structures and moving units are already ordered by the server;
    -- players are sent after structures so their arrows stay visible.
    for _, marker in ipairs(mapMarkers) do
        DrawMapMarker(marker, mapX, mapY, mapW, mapH, ownTeam, mapBounds)
    end

    local pingNow = CurTime()
    for sid, ping in pairs(mapPings) do
        if pingNow >= ping.expires then
            mapPings[sid] = nil
        else
            local wx = (ping.pos.x - mapBounds.minX) / math.max(mapBounds.maxX - mapBounds.minX, 1)
            local wy = (ping.pos.y - mapBounds.minY) / math.max(mapBounds.maxY - mapBounds.minY, 1)
            local px, py = mapX + wx * mapW, mapY + (1 - wy) * mapH
            local alpha = math.floor(100 + math.abs(math.sin(pingNow * 5)) * 155)
            local col = ping.kind == 1 and Color(255, 65, 65, alpha) or Color(255, 220, 80, alpha)
            surface.SetDrawColor(col)
            if ping.kind == 1 then
                surface.DrawLine(px - 5, py - 5, px + 5, py + 5)
                surface.DrawLine(px - 5, py + 5, px + 5, py - 5)
            else
                surface.DrawLine(px, py - 7, px, py + 7)
                surface.DrawLine(px - 7, py, px + 7, py)
                surface.DrawCircle(px, py, 5, col.r, col.g, col.b, alpha)
            end
            draw.SimpleTextOutlined(string.sub(ping.nick or "?", 1, 12), "DermaDefaultBold",
                px, py + 10, Color(255,255,255,alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP,
                1, Color(0,0,0,alpha))
        end
    end

    if teleportSelectionActive or mapOverviewHeld then
        if teleportSelectionActive then
        surface.SetDrawColor(100, 190, 255, 255)
        surface.DrawOutlinedRect(x - 2, y - 2, size + 4, size + 4, 2)
        draw.SimpleTextOutlined(
            "SELECT TELEPORT DESTINATION",
            "DermaDefaultBold",
            x + size / 2, y - 20,
            Color(190, 225, 255),
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
            1, Color(0, 0, 0, 240)
        )
        draw.SimpleTextOutlined(
            "LMB: Select   |   RMB: Cancel",
            "DermaDefault",
            x + size / 2, math.min(y + size + 17, ScrH() - 28),
            Color(210, 220, 230),
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
            1, Color(0, 0, 0, 240)
        )
        draw.SimpleTextOutlined(
            "Double tap TP key: Fountain",
            "DermaDefault",
            x + size / 2, math.min(y + size + 31, ScrH() - 12),
            Color(190, 210, 235),
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
            1, Color(0, 0, 0, 240)
        )

        end
        local mx, my = input.GetCursorPos()
        local hovered = nil
        local bestDist = 14 * 14
        for _, marker in ipairs(mapMarkers) do
            local wx = (marker.pos.x - mapBounds.minX) / math.max(mapBounds.maxX - mapBounds.minX, 1)
            local wy = (marker.pos.y - mapBounds.minY) / math.max(mapBounds.maxY - mapBounds.minY, 1)
            local px = mapX + wx * mapW
            local py = mapY + (1 - wy) * mapH
            local dist = (px - mx) * (px - mx) + (py - my) * (py - my)
            if dist < bestDist then
                bestDist = dist
                hovered = marker
            end
        end

        if hovered and hovered.type ~= MARKER.TREE and hovered.type ~= MARKER.ROCK
            and hovered.type ~= MARKER.ROCK_BORDER and hovered.name and hovered.name ~= "" then
            surface.SetFont("DermaDefaultBold")
            local tw, th = surface.GetTextSize(hovered.name)
            local boxW = math.max(110, tw + 18)
            local boxX = math.Clamp(mx + 14, 4, ScrW() - boxW - 4)
            local boxY = math.Clamp(my + 14, 4, ScrH() - 34)
            draw.RoundedBox(3, boxX, boxY, boxW, 26, Color(8, 12, 18, 240))
            surface.SetDrawColor(95, 125, 155, 255)
            surface.DrawOutlinedRect(boxX, boxY, boxW, 26, 1)
            draw.SimpleText(hovered.name, "DermaDefaultBold", boxX + 9, boxY + 13,
                Color(235, 240, 245), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    -- HUD-style edge accents and clean perimeter; no map label.
    surface.SetDrawColor(COLOR.border)
    surface.DrawOutlinedRect(x, y, size, size, 1)

    surface.SetDrawColor(COLOR.hudAccent)
    local corner = 13
    surface.DrawLine(x + 2, y + corner, x + 2, y + 2)
    surface.DrawLine(x + 2, y + 2, x + corner, y + 2)
    surface.DrawLine(x + size - corner, y + 2, x + size - 2, y + 2)
    surface.DrawLine(x + size - 2, y + 2, x + size - 2, y + corner)
    surface.DrawLine(x + 2, y + size - corner, x + 2, y + size - 2)
    surface.DrawLine(x + 2, y + size - 2, x + corner, y + size - 2)
    surface.DrawLine(x + size - corner, y + size - 2, x + size - 2, y + size - 2)
    surface.DrawLine(x + size - 2, y + size - 2, x + size - 2, y + size - corner)
end)

 
-- =========================================================
-- INTERACTIVE TELEPORT SELECTION ON THE MINIMAP
-- =========================================================
local function GetTravelTier()
    local equipped = BOOK_DOTA and BOOK_DOTA.EquipData and BOOK_DOTA.EquipData.equipped or {}
    local tier = 0
    for _, classname in pairs(equipped) do
        local def = EQUIPMENT and EQUIPMENT.Definitions and EQUIPMENT.Definitions[classname]
        if def and def.teleport_target_players then
            tier = 2
        elseif def and def.teleport_target_creeps then
            tier = math.max(tier, 1)
        end
    end
    return tier
end

function BOOK_DOTA.BeginTeleportSelection()
    local status = BOOK_DOTA.TeleportStatus
    if status and status.state == "cooldown" then
        chat.AddText(Color(230, 100, 100), "[Dota] Teleport is on cooldown.")
        surface.PlaySound("dota/ui_deny_cooldown.ogg")
        return false
    end
    if status and status.state == "casting" then
        chat.AddText(Color(230, 180, 100), "[Dota] Teleport is already in progress.")
        return false
    end

    teleportSelectionTier = GetTravelTier()
    teleportSelectionActive = true
    gui.EnableScreenClicker(true)
    surface.PlaySound("dota/Ui_buttonrollover.ogg")
    return true
end

function BOOK_DOTA.CancelTeleportSelection()
    if not teleportSelectionActive then return end
    teleportSelectionActive = false
    gui.EnableScreenClicker(false)
    surface.PlaySound("dota/Ui_buttonclickrelease.ogg")
end

local function GetMarkerAtCursor(mx, my)
    local g = lastMapGeometry
    if not g or not g.bounds then return nil end

    local best, bestDist = nil, 14 * 14
    for _, marker in ipairs(mapMarkers) do
        local selectable = marker.team == g.ownTeam
            and marker.entityIndex and marker.entityIndex > 0
            and ((marker.type == MARKER.CREEP and teleportSelectionTier >= 1)
                or (marker.type == MARKER.PLAYER and teleportSelectionTier >= 2 and not marker.isSelf)
                or marker.type == MARKER.TOWER)
        if not selectable then continue end

        local wx = (marker.pos.x - g.bounds.minX) / math.max(g.bounds.maxX - g.bounds.minX, 1)
        local wy = (marker.pos.y - g.bounds.minY) / math.max(g.bounds.maxY - g.bounds.minY, 1)
        local px = g.mapX + wx * g.mapW
        local py = g.mapY + (1 - wy) * g.mapH
        local dist = (px - mx) * (px - mx) + (py - my) * (py - my)
        if dist < bestDist then
            best, bestDist = marker, dist
        end
    end
    return best
end

hook.Add("GUIMousePressed", "BookDota_MinimapTeleportMouse", function(mouseCode)
    if not teleportSelectionActive then return end

    if mouseCode == MOUSE_RIGHT then
        BOOK_DOTA.CancelTeleportSelection()
        return true
    end

    if mouseCode ~= MOUSE_LEFT then return end

    local g = lastMapGeometry
    if not g or not g.bounds then return true end

    local mx, my = input.GetCursorPos()
    if mx < g.mapX or mx > g.mapX + g.mapW
        or my < g.mapY or my > g.mapY + g.mapH then
        return true
    end

    local marker = GetMarkerAtCursor(mx, my)
    local targetMode, targetIndex = 0, 0

    if marker and marker.team == g.ownTeam and marker.entityIndex and marker.entityIndex > 0 then
        if marker.type == MARKER.CREEP and teleportSelectionTier >= 1 then
            targetMode = 1
            targetIndex = marker.entityIndex
        elseif marker.type == MARKER.PLAYER and teleportSelectionTier >= 2 and not marker.isSelf then
            targetMode = 2
            targetIndex = marker.entityIndex
        elseif marker.type == MARKER.TOWER then
            targetMode = 3
            targetIndex = marker.entityIndex
        end
    end

    net.Start("BookDota_Teleport_Select")
        net.WriteUInt(targetMode, 2)
        if targetMode == 0 then
            local wx = (mx - g.mapX) / math.max(g.mapW, 1)
            local wy = 1 - (my - g.mapY) / math.max(g.mapH, 1)
            local worldX = Lerp(wx, g.bounds.minX, g.bounds.maxX)
            local worldY = Lerp(wy, g.bounds.minY, g.bounds.maxY)
            net.WriteVector(Vector(worldX, worldY, 0))
        else
            net.WriteUInt(targetIndex, 16)
        end
    net.SendToServer()

    teleportSelectionActive = false
    gui.EnableScreenClicker(false)
    surface.PlaySound("dota/Ui_buttonclick.ogg")
    return true
end)

hook.Add("ShutDown", "BookDota_MinimapTeleportCleanup", function()
    if teleportSelectionActive then
        teleportSelectionActive = false
        gui.EnableScreenClicker(false)
    end
end)

hook.Add("Think", "BookDota_MinimapTeleportStateGuard", function()
    if not teleportSelectionActive then return end
    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:Alive() or ply:GetNWBool("InLobby", false) then
        teleportSelectionActive = false
        gui.EnableScreenClicker(false)
    end
end)

hook.Add("PlayerButtonDown", "BookDota_MinimapTeleportCancelKey", function(ply, button)
    if ply ~= LocalPlayer() or not teleportSelectionActive then return end
    if button == MOUSE_RIGHT or button == KEY_ESCAPE then
        BOOK_DOTA.CancelTeleportSelection()
    end
end)


-- Hold Map Overview (C by default) to inspect the map and place team pings.
local function GetMapOverviewKey()
    local cv = GetConVar("bookdota_bind_map_overview")
    return tonumber(cv and cv:GetString()) or KEY_C
end

hook.Add("PlayerButtonDown", "BookDota_MapOverviewHold", function(ply, key)
    if ply ~= LocalPlayer() or key ~= GetMapOverviewKey() then return end
    if not IsValid(ply) or not ply:Alive() or (ply:Team() ~= 2 and ply:Team() ~= 3)
        or ply:GetNWBool("InLobby", false) then return end
    mapOverviewHeld = true
    gui.EnableScreenClicker(true)
end)

hook.Add("PlayerButtonUp", "BookDota_MapOverviewRelease", function(ply, key)
    if ply ~= LocalPlayer() or key ~= GetMapOverviewKey() then return end
    mapOverviewHeld = false
    if not teleportSelectionActive then gui.EnableScreenClicker(false) end
end)

hook.Add("GUIMousePressed", "BookDota_MapOverviewPing", function(mouseCode)
    if not mapOverviewHeld or teleportSelectionActive then return end
    if mouseCode ~= MOUSE_LEFT and mouseCode ~= MOUSE_RIGHT then return end
    local g = lastMapGeometry
    if not g or not g.bounds then return true end
    local mx, my = input.GetCursorPos()
    if mx < g.mapX or mx > g.mapX + g.mapW or my < g.mapY or my > g.mapY + g.mapH then return true end
    if CurTime() < (BOOK_DOTA._nextMapPing or 0) then return true end
    BOOK_DOTA._nextMapPing = CurTime() + 1
    local wx = (mx - g.mapX) / math.max(g.mapW, 1)
    local wy = 1 - (my - g.mapY) / math.max(g.mapH, 1)
    local pos = Vector(Lerp(wx, g.bounds.minX, g.bounds.maxX), Lerp(wy, g.bounds.minY, g.bounds.maxY), 0)
    local kind = mouseCode == MOUSE_RIGHT and 1 or 0
    net.Start("BookDota_MapPing")
        net.WriteVector(pos)
        net.WriteUInt(kind, 1)
    net.SendToServer()
    surface.PlaySound(kind == 1 and "dota/Ui_ping_attack_layer.ogg" or "dota/ui_ping.ogg")
    return true
end)

hook.Add("ShutDown", "BookDota_MapOverviewCleanup", function()
    mapOverviewHeld = false
    if not teleportSelectionActive then gui.EnableScreenClicker(false) end
end)
