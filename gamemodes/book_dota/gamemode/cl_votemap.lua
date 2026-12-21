BOOK_DOTA = BOOK_DOTA or {}

surface.CreateFont("BookDota_MapVote_Title", {font="Segoe UI", size=30, weight=900, antialias=true})
surface.CreateFont("BookDota_MapVote_Name", {font="Segoe UI", size=19, weight=900, antialias=true})
surface.CreateFont("BookDota_MapVote_Info", {font="Segoe UI", size=13, weight=700, antialias=true})
surface.CreateFont("BookDota_MapVote_Count", {font="Segoe UI", size=20, weight=900, antialias=true})

local frame
local maps = {}
local secondsLeft = 0
local isAdmin = false
local selected = nil
local voteActive = false
local menuDismissed = false

local C = {
    bg = Color(9,12,16,250), panel = Color(20,25,31,245),
    panel2 = Color(29,36,44,245), edge = Color(77,88,99,255),
    accent = Color(204,170,95,255), text = Color(235,238,242),
    muted = Color(145,155,165), green = Color(90,190,115),
    red = Color(195,75,75)
}

local function GetMapMaterial(name)
    local candidates = {
        "maps/thumb/" .. name .. ".png",
        "maps/" .. name .. ".png",
        "maps/thumb/" .. name .. ".jpg"
    }
    for _, path in ipairs(candidates) do
        local mat = Material(path, "smooth")
        if mat and not mat:IsError() then return mat end
    end
    return nil
end

local function SendVote(map)
    net.Start("BookDota_MapVote_Cast")
    net.WriteString(map)
    net.SendToServer()
    selected = map
end

local function AdminAction(action, map)
    net.Start("BookDota_MapVote_Admin")
    net.WriteUInt(action, 2)
    if map then net.WriteString(map) end
    net.SendToServer()
end

local function BuildMenu()
    if IsValid(frame) then frame:Remove() end
    if not voteActive or menuDismissed then return end

    local sw, sh = ScrW(), ScrH()
    local f = vgui.Create("DFrame")
    frame = f
    f:SetPos(0, 0)
    f:SetSize(sw, sh)
    f:SetTitle("")
    f:ShowCloseButton(false)
    f:SetDraggable(false)
    f:MakePopup()
    f.Paint = function(_,w,h)
        draw.RoundedBox(0,0,0,w,h,C.bg)
        surface.SetDrawColor(C.edge); surface.DrawOutlinedRect(0,0,w,h,2)
        surface.SetDrawColor(C.accent); surface.DrawRect(36,76,w-72,2)
        draw.SimpleText("VOTE FOR THE NEXT BATTLEFIELD","BookDota_MapVote_Title",w/2,17,C.accent,TEXT_ALIGN_CENTER,TEXT_ALIGN_TOP)
        draw.SimpleText("Choose one map  •  Highest number of votes wins","BookDota_MapVote_Info",w/2,54,C.muted,TEXT_ALIGN_CENTER,TEXT_ALIGN_TOP)
        draw.SimpleText("TIME LEFT  "..string.format("%02d:%02d",math.floor(secondsLeft/60),math.floor(secondsLeft%60)),"BookDota_MapVote_Count",w-82,29,C.text,TEXT_ALIGN_RIGHT,TEXT_ALIGN_TOP)
    end
    f.OnKeyCodePressed = function(self,key)
        if key == KEY_ESCAPE then
            menuDismissed = true
            self:Remove()
            return true
        end
    end

    local close = vgui.Create("DButton",f)
    close:SetSize(42,42)
    close:SetPos(sw-58,18)
    close:SetText("×")
    close:SetFont("DermaLarge")
    close:SetTextColor(C.text)
    close.Paint = function(self,w,h)
        draw.RoundedBox(3,0,0,w,h,self:IsHovered() and C.red or C.panel2)
        surface.SetDrawColor(C.edge); surface.DrawOutlinedRect(0,0,w,h,1)
    end
    close.DoClick = function() menuDismissed = true f:Remove() end

    local margin, gap = 48, 20
    local cols = 3
    local cardW = math.floor((sw - margin*2 - gap*(cols-1))/cols)
    local gridTop = 96
    local bottomSpace = isAdmin and 82 or 34
    local cardH = math.floor((sh-gridTop-bottomSpace-gap)/2)
    local scroll = vgui.Create("DScrollPanel",f)
    scroll:SetPos(margin,gridTop)
    scroll:SetSize(sw-margin*2,sh-gridTop-bottomSpace)
    local canvas = scroll:GetCanvas()

    for i, entry in ipairs(maps) do
        local mapName = entry.name
        local col, row = (i-1)%cols, math.floor((i-1)/cols)
        local card = vgui.Create("DButton",canvas)
        card:SetPos(col*(cardW+gap),row*(cardH+gap))
        card:SetSize(cardW,cardH)
        card:SetText("")
        card._avatarPanels = {}
        local mat = GetMapMaterial(mapName)

        card.Think = function(self)
            local liveEntry = entry
            for _, current in ipairs(maps) do
                if current.name == mapName then liveEntry = current break end
            end
            local voters = liveEntry.voters or {}
            local wanted = {}
            local maxAvatars = math.max(1, math.floor((cardW-160)/28))
            for idx = 1, math.min(#voters,maxAvatars) do
                local sid = tostring(voters[idx])
                wanted[sid] = true
                if not IsValid(self._avatarPanels[sid]) then
                    local avatar = vgui.Create("AvatarImage",self)
                    avatar:SetSize(24,24)
                    avatar:SetSteamID(sid,64)
                    self._avatarPanels[sid] = avatar
                end
                local avatar = self._avatarPanels[sid]
                avatar:SetPos(cardW-96-(idx-1)*28,cardH-34)
            end
            for sid, avatar in pairs(self._avatarPanels) do
                if not wanted[sid] then
                    if IsValid(avatar) then avatar:Remove() end
                    self._avatarPanels[sid] = nil
                end
            end
        end

        card.Paint = function(self,w,h)
            local liveEntry = entry
            for _, current in ipairs(maps) do
                if current.name == mapName then liveEntry = current break end
            end
            local active = selected == mapName
            draw.RoundedBox(3,0,0,w,h,active and Color(46,57,65) or C.panel2)
            surface.SetDrawColor(active and C.accent or C.edge)
            surface.DrawOutlinedRect(0,0,w,h,active and 2 or 1)

            local footerH = 78
            local imageH = h-footerH
            if mat then
                surface.SetMaterial(mat)
                surface.SetDrawColor(255,255,255,255)
                surface.DrawTexturedRect(5,5,w-10,imageH-5)
            else
                draw.RoundedBox(0,5,5,w-10,imageH-5,Color(13,18,24))
                surface.SetDrawColor(45,55,65,255)
                for x=10,w-12,26 do surface.DrawLine(x,10,x,imageH) end
                for y=14,imageH,26 do surface.DrawLine(5,y,w-5,y) end
                draw.SimpleText("NO PREVIEW","BookDota_MapVote_Info",w/2,imageH/2,C.muted,TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
            end

            draw.RoundedBox(0,3,h-footerH,w-6,footerH-3,C.panel)
            draw.SimpleText(mapName,"BookDota_MapVote_Name",14,h-72,C.text,TEXT_ALIGN_LEFT,TEXT_ALIGN_TOP)
            local nav = liveEntry.nav and "NAV ✓" or "NAV —"
            local normal = liveEntry.normal and "NORMAL ✓" or "NORMAL —"
            local defense = liveEntry.defense and "DEFENCE ✓" or "DEFENCE —"
            draw.SimpleText(nav.."   "..normal.."   "..defense,"BookDota_MapVote_Info",14,h-43,C.muted,TEXT_ALIGN_LEFT,TEXT_ALIGN_CENTER)
            draw.SimpleText(tostring(liveEntry.votes or 0),"BookDota_MapVote_Count",w-14,h-17,C.accent,TEXT_ALIGN_RIGHT,TEXT_ALIGN_CENTER)
            if self:IsHovered() then
                surface.SetDrawColor(255,255,255,20)
                surface.DrawRect(2,2,w-4,h-4)
            end
        end

        card.DoClick = function()
            if isAdmin and input.IsKeyDown(KEY_LSHIFT) then
                AdminAction(1,mapName)
            else
                SendVote(mapName)
            end
        end
        card.DoRightClick = function()
            if isAdmin then AdminAction(1,mapName) end
        end
    end

    if isAdmin then
        local forceVote = vgui.Create("DButton",f)
        forceVote:SetPos(margin,sh-62)
        forceVote:SetSize(240,38)
        forceVote:SetText("")
        forceVote.Paint = function(self,w,h)
            draw.RoundedBox(3,0,0,w,h,self:IsHovered() and Color(55,85,65) or Color(32,58,43))
            surface.SetDrawColor(C.green); surface.DrawOutlinedRect(0,0,w,h,1)
            draw.SimpleText("FORCE PLAYER VOTE","BookDota_MapVote_Info",w/2,h/2,C.text,TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
        end
        forceVote.DoClick = function() AdminAction(3) end

        local finish = vgui.Create("DButton",f)
        finish:SetPos(margin+252,sh-62)
        finish:SetSize(210,38)
        finish:SetText("")
        finish.Paint = function(self,w,h)
            draw.RoundedBox(3,0,0,w,h,self:IsHovered() and Color(105,65,45) or Color(65,45,34))
            surface.SetDrawColor(C.accent); surface.DrawOutlinedRect(0,0,w,h,1)
            draw.SimpleText("END VOTE NOW","BookDota_MapVote_Info",w/2,h/2,C.text,TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
        end
        finish.DoClick = function() AdminAction(2) end

        local hint = vgui.Create("DLabel",f)
        hint:SetPos(margin+480,sh-62)
        hint:SetSize(sw-margin-480,38)
        hint:SetFont("BookDota_MapVote_Info")
        hint:SetTextColor(C.muted)
        hint:SetText("RMB on a card: force this map  •  LMB: vote")
    end
end

local pendingOpen = false

net.Receive("BookDota_MapVote_Open", function()
    -- The server sends Open immediately before Update. Wait for the map
    -- payload so BuildMenu never creates an empty full-screen window.
    pendingOpen = true
    menuDismissed = false
end)

net.Receive("BookDota_MapVote_Update", function()
    maps = net.ReadTable() or {}
    secondsLeft = net.ReadFloat()
    isAdmin = net.ReadBool()
    voteActive = #maps > 0

    if voteActive then
        if pendingOpen then
            pendingOpen = false
            BuildMenu()
        elseif not IsValid(frame) and not menuDismissed then
            BuildMenu()
        end
    else
        pendingOpen = false
        menuDismissed = false
        if IsValid(frame) then frame:Remove() end
    end
end)

hook.Add("Think","BookDota_MapVote_Timer",function()
    if not voteActive then return end
    secondsLeft = math.max(0,secondsLeft - FrameTime())
    if IsValid(frame) then frame:InvalidateLayout(false) end
end)
