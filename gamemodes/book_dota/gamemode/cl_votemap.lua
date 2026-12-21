BOOK_DOTA = BOOK_DOTA or {}

surface.CreateFont("BookDota_MapVote_Title", {font="Segoe UI", size=30, weight=900, antialias=true})
surface.CreateFont("BookDota_MapVote_Name", {font="Segoe UI", size=17, weight=900, antialias=true})
surface.CreateFont("BookDota_MapVote_Info", {font="Segoe UI", size=12, weight=700, antialias=true})
surface.CreateFont("BookDota_MapVote_Count", {font="Segoe UI", size=18, weight=900, antialias=true})

local frame
local maps = {}
local secondsLeft = 0
local isAdmin = false
local selected = nil
local voteActive = false
local menuDismissed = false

local C = {
    bg = Color(9,12,16,248), panel = Color(20,25,31,245),
    panel2 = Color(29,36,44,245), edge = Color(77,88,99,255),
    accent = Color(204,170,95,255), text = Color(235,238,242),
    muted = Color(145,155,165), green = Color(90,190,115),
    red = Color(195,75,75)
}

local function DrawFrame(x,y,w,h)
    draw.RoundedBox(2,x-3,y-3,w+6,h+6,Color(0,0,0,210))
    draw.RoundedBox(1,x,y,w,h,C.panel)
    surface.SetDrawColor(C.edge); surface.DrawOutlinedRect(x,y,w,h,1)
    surface.SetDrawColor(C.accent); surface.DrawRect(x+2,y+2,w-4,1)
end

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
    local fw, fh = math.min(1120, sw - 50), math.min(760, sh - 50)
    local f = vgui.Create("DFrame")
    frame = f
    f:SetSize(fw, fh); f:Center(); f:SetTitle(""); f:ShowCloseButton(false); f:MakePopup()
    f.Paint = function(_,w,h)
        draw.RoundedBox(0,0,0,w,h,C.bg)
        surface.SetDrawColor(C.edge); surface.DrawOutlinedRect(0,0,w,h,2)
        surface.SetDrawColor(C.accent); surface.DrawRect(12,56,w-24,1)
        draw.SimpleText("VOTE FOR THE NEXT BATTLEFIELD","BookDota_MapVote_Title",w/2,15,C.accent,TEXT_ALIGN_CENTER,TEXT_ALIGN_TOP)
        draw.SimpleText("Choose one map  •  Highest number of votes wins","BookDota_MapVote_Info",w/2,47,C.muted,TEXT_ALIGN_CENTER,TEXT_ALIGN_TOP)
        draw.SimpleText("TIME LEFT  "..string.format("%02d:%02d",math.floor(secondsLeft/60),math.floor(secondsLeft%60)),"BookDota_MapVote_Count",w-22,18,C.text,TEXT_ALIGN_RIGHT,TEXT_ALIGN_TOP)
    end
    f.OnKeyCodePressed = function(self,key) if key == KEY_ESCAPE then self:SetVisible(false) return true end end

    local close = vgui.Create("DButton",f)
    close:SetSize(28,28); close:SetPos(fw-38,fh- fh + 8); close:SetText("×")
    close:SetFont("DermaLarge"); close:SetTextColor(C.text)
    close.Paint = function(self,w,h) draw.RoundedBox(2,self:IsHovered() and C.red or C.panel2,0,0,w,h) end
    close.DoClick = function() menuDismissed = true f:Remove() end

    local margin, gap = 22, 12
    local cols = 3
    local cardW = (fw - margin*2 - gap*(cols-1))/cols
    local gridTop = 72
    local bottomSpace = isAdmin and 62 or 24
    local cardH = math.floor((fh-gridTop-bottomSpace-26)/2)
    local rows = math.ceil(#maps/cols)
    local scroll = vgui.Create("DScrollPanel",f)
    scroll:SetPos(margin,gridTop); scroll:SetSize(fw-margin*2,fh-gridTop-bottomSpace-12)
    local canvas = scroll:GetCanvas()
    for i, entry in ipairs(maps) do
        local mapName = entry.name
        local col, row = (i-1)%cols, math.floor((i-1)/cols)
        local card = vgui.Create("DButton",canvas)
        card:SetPos(col*(cardW+gap),row*(cardH+gap))
        card:SetSize(cardW,cardH); card:SetText("")
        local mat = GetMapMaterial(mapName)
        card.Paint = function(self,w,h)
            local liveEntry = entry
            for _, current in ipairs(maps) do
                if current.name == mapName then liveEntry = current break end
            end
            local active = selected == mapName
            draw.RoundedBox(2,0,0,w,h,active and Color(46,57,65) or C.panel2)
            surface.SetDrawColor(active and C.accent or C.edge); surface.DrawOutlinedRect(0,0,w,h,active and 2 or 1)
            local imageH = h-58
            if mat then
                surface.SetMaterial(mat); surface.SetDrawColor(255,255,255,255); surface.DrawTexturedRect(4,4,w-8,imageH-4)
            else
                draw.RoundedBox(0,4,4,w-8,imageH-4,Color(13,18,24))
                surface.SetDrawColor(45,55,65,255)
                for x=8,w-12,22 do surface.DrawLine(x,8,x,imageH) end
                for y=12,imageH,22 do surface.DrawLine(4,y,w-4,y) end
                draw.SimpleText("NO PREVIEW","BookDota_MapVote_Info",w/2,imageH/2,C.muted,TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
            end
            draw.RoundedBox(0,3,h-55,w-6,52,C.panel)
            draw.SimpleText(mapName,"BookDota_MapVote_Name",10,h-49,C.text,TEXT_ALIGN_LEFT,TEXT_ALIGN_TOP)
            local nav = liveEntry.nav and "NAV ✓" or "NAV —"
            local normal = liveEntry.normal and "NORMAL ✓" or "NORMAL —"
            local defense = liveEntry.defense and "DEFENCE ✓" or "DEFENCE —"
            draw.SimpleText(nav.."   "..normal.."   "..defense,"BookDota_MapVote_Info",10,h-25,C.muted,TEXT_ALIGN_LEFT,TEXT_ALIGN_CENTER)
            draw.SimpleText(tostring(liveEntry.votes or 0),"BookDota_MapVote_Count",w-12,h-39,C.accent,TEXT_ALIGN_RIGHT,TEXT_ALIGN_CENTER)
            if self:IsHovered() then
                surface.SetDrawColor(255,255,255,25); surface.DrawRect(2,2,w-4,h-4)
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
        forceVote:SetPos(margin,fh-48); forceVote:SetSize(220,30); forceVote:SetText("")
        forceVote.Paint = function(self,w,h)
            draw.RoundedBox(2,self:IsHovered() and Color(55,85,65) or Color(32,58,43),0,0,w,h)
            surface.SetDrawColor(C.green); surface.DrawOutlinedRect(0,0,w,h,1)
            draw.SimpleText("FORCE PLAYER VOTE","BookDota_MapVote_Info",w/2,h/2,C.text,TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
        end
        forceVote.DoClick = function() AdminAction(3) end

        local finish = vgui.Create("DButton",f)
        finish:SetPos(margin+230,fh-48); finish:SetSize(190,30); finish:SetText("")
        finish.Paint = function(self,w,h)
            draw.RoundedBox(2,self:IsHovered() and Color(105,65,45) or Color(65,45,34),0,0,w,h)
            surface.SetDrawColor(C.accent); surface.DrawOutlinedRect(0,0,w,h,1)
            draw.SimpleText("END VOTE NOW","BookDota_MapVote_Info",w/2,h/2,C.text,TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
        end
        finish.DoClick = function() AdminAction(2) end

        local hint = vgui.Create("DLabel",f)
        hint:SetPos(440,fh-48); hint:SetSize(fw-460,30)
        hint:SetFont("BookDota_MapVote_Info"); hint:SetTextColor(C.muted)
        hint:SetText("RMB on a card: force this map  •  LMB: vote")
    end
end

net.Receive("BookDota_MapVote_Open", function()
    voteActive = true
    BuildMenu()
end)

net.Receive("BookDota_MapVote_Update", function()
    local wasActive = voteActive
    maps = net.ReadTable() or {}
    secondsLeft = net.ReadFloat()
    isAdmin = net.ReadBool()
    voteActive = #maps > 0
    if voteActive then
        if not wasActive then menuDismissed = false end
        if not IsValid(frame) then BuildMenu() end
    else
        menuDismissed = false
        if IsValid(frame) then frame:Remove() end
    end
end)

hook.Add("Think","BookDota_MapVote_Timer",function()
    if not voteActive then return end
    secondsLeft = math.max(0,secondsLeft - FrameTime())
    if IsValid(frame) then frame:InvalidateLayout(false) end
end)
