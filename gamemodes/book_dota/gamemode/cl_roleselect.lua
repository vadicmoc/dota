BOOK_DOTA = BOOK_DOTA or {}

if not CLIENT then return end

local selectFrame = nil
local selectedRole = nil
local selectedTeam = nil

-- Экспортируем фрейм для cleanup из cl_mainmenu
_G._BookDotaRoleSelectFrame = nil

-- =========================================================
-- ЦВЕТА
-- =========================================================
local COL_BG        = Color(12, 6, 18, 250)
local COL_PANEL     = Color(26, 14, 38, 235)
local COL_BORDER    = Color(110, 70, 140)
local COL_TEXT      = Color(225, 210, 240)
local COL_TEXT_DIM  = Color(140, 125, 160)
local COL_ATTACKER  = Color(200, 40, 40)   -- Dire
local COL_DEFENDER  = Color(60, 200, 80)   -- Radiant
local COL_SELECTED  = Color(85, 40, 115, 245)
local COL_HOVER     = Color(60, 30, 80, 235)

-- =========================================================
-- ЗАПРОС СТАТИСТИКИ С СЕРВЕРА
-- =========================================================
local teamStats = { [2] = 0, [3] = 0 }
local roleStats = { [2] = {}, [3] = {} }
local TEAM_BALANCE_MAX_DIFF = 1

local function IsTeamAllowed(team)
    if not BOOK_DOTA.CONFIG then return true end
    local maxDiff = BOOK_DOTA.CONFIG.TEAM_BALANCE_MAX_DIFF or TEAM_BALANCE_MAX_DIFF

    local myTeam = team
    local otherTeam = (myTeam == 2) and 3 or 2

    local my = teamStats[myTeam] or 0
    local other = teamStats[otherTeam] or 0

    local afterMy = my + 1
    local afterOther = other

    return math.abs(afterMy - afterOther) <= maxDiff
end

net.Receive("BookDota_TeamStats", function()
    local a = net.ReadUInt(8)
    local d = net.ReadUInt(8)
    teamStats[2] = a
    teamStats[3] = d

    if IsValid(selectFrame) then
        local ac = selectFrame._attackerCount
        local dc = selectFrame._defenderCount
        if IsValid(ac) then ac:SetText("Players: " .. (teamStats[2] or 0)) end
        if IsValid(dc) then dc:SetText("Players: " .. (teamStats[3] or 0)) end
    end
end)

net.Receive("BookDota_RoleStats", function()
    roleStats = { [2] = {}, [3] = {} }

    local n = net.ReadUInt(8)
    for i = 1, n do
        local role = net.ReadString()
        local c2 = net.ReadUInt(8)
        local l2 = net.ReadUInt(8)
        local c3 = net.ReadUInt(8)
        local l3 = net.ReadUInt(8)

        roleStats[2][role] = { count = c2, limit = l2 }
        roleStats[3][role] = { count = c3, limit = l3 }
    end
end)

-- =========================================================
-- ОТКРЫТИЕ ВЫБОРА КОМАНДЫ
-- =========================================================
function OpenTeamSelect()
    if IsValid(selectFrame) then selectFrame:Remove() end
    selectFrame = nil
    _G._BookDotaRoleSelectFrame = nil
    selectedTeam = nil
    selectedRole = nil

    BOOK_DOTA.UIFlow = "teamselect"

    local frame = vgui.Create("DFrame")
    selectFrame = frame
    _G._BookDotaRoleSelectFrame = frame
    frame:SetSize(ScrW(), ScrH())
    frame:SetPos(0, 0)
    frame:SetTitle("")
    frame:ShowCloseButton(false)
    frame:MakePopup()

    frame.OnRemove = function()
        if selectFrame == frame then selectFrame = nil end
        if _G._BookDotaRoleSelectFrame == frame then _G._BookDotaRoleSelectFrame = nil end
        timer.Remove("BookDota_TeamSelectRefresh")
    end

    frame.Paint = function(self, w, h)
        draw.RoundedBox(0, 0, 0, w, h, COL_BG)

        draw.SimpleText(
            "CHOOSE YOUR SIDE",
            "DermaLarge",
            w / 2, h * 0.06,
            COL_TEXT,
            TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP
        )

        draw.SimpleText(
            "You are in the lobby. Pick a side to enter the match.",
            "DermaDefault",
            w / 2, h * 0.06 + 34,
            COL_TEXT_DIM,
            TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP
        )
    end

    local halfW = ScrW() / 2

    ---------------------------------------------------------
    -- ATTACKERS (2)
    ---------------------------------------------------------
    local attackerPanel = vgui.Create("DPanel", frame)
    attackerPanel:SetPos(0, 0)
    attackerPanel:SetSize(halfW, ScrH())
    attackerPanel.Paint = function(self2, w, h)
        local bg = Color(30, 10, 10, 180)
        draw.RoundedBox(0, 0, 0, w, h, bg)
        surface.SetDrawColor(COL_ATTACKER.r, COL_ATTACKER.g, COL_ATTACKER.b, 30)
        surface.DrawRect(0, 0, w, h)
    end

    local attackerModel = vgui.Create("DModelPanel", attackerPanel)
    attackerModel:SetPos(0, 0)
    attackerModel:SetSize(halfW, ScrH() * 0.7)
    attackerModel:SetModel("models/player/leet.mdl")
    attackerModel:SetMouseInputEnabled(false)
    attackerModel:SetCursor("none")

    function attackerModel:LayoutEntity(ent)
        ent:SetAngles(Angle(0, 0, 0))
        local seq = ent:LookupSequence("Idle_all_01")
        if seq < 0 then seq = ent:LookupSequence("idle_all_01") end
        if seq < 0 then seq = ent:LookupSequence("Idle") end
        if seq >= 0 then ent:SetSequence(seq) end
    end

    local mn, mx = attackerModel.Entity:GetRenderBounds()
    local size = math.max(mn:Distance(mx), 1)
    attackerModel:SetFOV(40)
    attackerModel:SetCamPos(Vector(size * 1.5, 0, size * 0.55))
    attackerModel:SetLookAt(Vector(0, 0, size * 0.55))

    local attackerTitle = vgui.Create("DLabel", attackerPanel)
    attackerTitle:SetPos(0, ScrH() * 0.7)
    attackerTitle:SetSize(halfW, 60)
    attackerTitle:SetText("DIRE")
    attackerTitle:SetFont("DermaLarge")
    attackerTitle:SetTextColor(COL_ATTACKER)
    attackerTitle:SetContentAlignment(5)

    local attackerCount = vgui.Create("DLabel", attackerPanel)
    attackerCount:SetPos(0, ScrH() * 0.7 + 60)
    attackerCount:SetSize(halfW, 40)
    attackerCount:SetText("Players: " .. (teamStats[2] or 0))
    attackerCount:SetFont("DermaDefaultBold")
    attackerCount:SetTextColor(Color(255, 180, 180))
    attackerCount:SetContentAlignment(5)
    frame._attackerCount = attackerCount

    local attackerBtn = vgui.Create("DButton", attackerPanel)
    attackerBtn:SetPos(halfW * 0.1, ScrH() * 0.82)
    attackerBtn:SetSize(halfW * 0.8, 70)
    attackerBtn:SetText("")

    attackerBtn.Paint = function(self2, w, h)
        local allowed = IsTeamAllowed(2)

        local bg
        if not allowed then
            bg = Color(40, 40, 40, 220)
        elseif self2:IsHovered() then
            bg = Color(90, 30, 30, 240)
        else
            bg = Color(50, 20, 20, 220)
        end

        draw.RoundedBox(8, 0, 0, w, h, bg)

        local borderCol = allowed and COL_ATTACKER or Color(100, 100, 100)
        surface.SetDrawColor(borderCol)
        surface.DrawOutlinedRect(0, 0, w, h, 2)

        local text, textCol
        if not allowed then
            text = "TEAM IS FULL"
            textCol = Color(150, 150, 150)
        elseif self2:IsHovered() then
            text = "ENTER TEAM →"
            textCol = Color(255, 255, 255)
        else
            text = "ENTER TEAM →"
            textCol = COL_ATTACKER
        end

        draw.SimpleText(text, "DermaLarge", w / 2, h / 2, textCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    attackerBtn.DoClick = function()
        if not IsTeamAllowed(2) then
            chat.AddText(Color(255, 100, 100), "[Dota] This team is full. Choose the other side.")
            surface.PlaySound("dota/Ui_buttonclick.ogg")
            return
        end

        surface.PlaySound("dota/Ui_buttonrollover.ogg")
        BOOK_DOTA.UIFlow = "roleselect"
        OpenRoleSelect(2)
    end

    ---------------------------------------------------------
    -- DEFENDERS (3)
    ---------------------------------------------------------
    local defenderPanel = vgui.Create("DPanel", frame)
    defenderPanel:SetPos(halfW, 0)
    defenderPanel:SetSize(halfW, ScrH())
    defenderPanel.Paint = function(self2, w, h)
        local bg = Color(10, 15, 30, 180)
        draw.RoundedBox(0, 0, 0, w, h, bg)
        surface.SetDrawColor(COL_DEFENDER.r, COL_DEFENDER.g, COL_DEFENDER.b, 30)
        surface.DrawRect(0, 0, w, h)
    end

    local defenderModel = vgui.Create("DModelPanel", defenderPanel)
    defenderModel:SetPos(0, 0)
    defenderModel:SetSize(halfW, ScrH() * 0.7)
    defenderModel:SetModel("models/player/gasmask.mdl")
    defenderModel:SetMouseInputEnabled(false)
    defenderModel:SetCursor("none")

    function defenderModel:LayoutEntity(ent)
        ent:SetAngles(Angle(0, 0, 0))
        local seq = ent:LookupSequence("Idle_all_01")
        if seq < 0 then seq = ent:LookupSequence("idle_all_01") end
        if seq < 0 then seq = ent:LookupSequence("Idle") end
        if seq >= 0 then ent:SetSequence(seq) end
    end

    local mn2, mx2 = defenderModel.Entity:GetRenderBounds()
    local size2 = math.max(mn2:Distance(mx2), 1)
    defenderModel:SetFOV(40)
    defenderModel:SetCamPos(Vector(size2 * 1.5, 0, size2 * 0.55))
    defenderModel:SetLookAt(Vector(0, 0, size2 * 0.55))

    local defenderTitle = vgui.Create("DLabel", defenderPanel)
    defenderTitle:SetPos(0, ScrH() * 0.7)
    defenderTitle:SetSize(halfW, 60)
    defenderTitle:SetText("RADIANT")
    defenderTitle:SetFont("DermaLarge")
    defenderTitle:SetTextColor(COL_DEFENDER)
    defenderTitle:SetContentAlignment(5)

    local defenderCount = vgui.Create("DLabel", defenderPanel)
    defenderCount:SetPos(0, ScrH() * 0.7 + 60)
    defenderCount:SetSize(halfW, 40)
    defenderCount:SetText("Players: " .. (teamStats[3] or 0))
    defenderCount:SetFont("DermaDefaultBold")
    defenderCount:SetTextColor(Color(180, 200, 255))
    defenderCount:SetContentAlignment(5)
    frame._defenderCount = defenderCount

    local defenderBtn = vgui.Create("DButton", defenderPanel)
    defenderBtn:SetPos(halfW * 0.1, ScrH() * 0.82)
    defenderBtn:SetSize(halfW * 0.8, 70)
    defenderBtn:SetText("")

    defenderBtn.Paint = function(self2, w, h)
        local allowed = IsTeamAllowed(3)

        local bg
        if not allowed then
            bg = Color(40, 40, 40, 220)
        elseif self2:IsHovered() then
            bg = Color(30, 50, 100, 240)
        else
            bg = Color(20, 30, 60, 220)
        end

        draw.RoundedBox(8, 0, 0, w, h, bg)

        local borderCol = allowed and COL_DEFENDER or Color(100, 100, 100)
        surface.SetDrawColor(borderCol)
        surface.DrawOutlinedRect(0, 0, w, h, 2)

        local text, textCol
        if not allowed then
            text = "TEAM IS FULL"
            textCol = Color(150, 150, 150)
        elseif self2:IsHovered() then
            text = "← ENTER TEAM"
            textCol = Color(255, 255, 255)
        else
            text = "← ENTER TEAM"
            textCol = COL_DEFENDER
        end

        draw.SimpleText(text, "DermaLarge", w / 2, h / 2, textCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    defenderBtn.DoClick = function()
        if not IsTeamAllowed(3) then
            chat.AddText(Color(255, 100, 100), "[Dota] This team is full. Choose the other side.")
            surface.PlaySound("dota/Ui_buttonclick.ogg")
            return
        end
        surface.PlaySound("dota/Ui_buttonrollover.ogg")
        BOOK_DOTA.UIFlow = "roleselect"
        OpenRoleSelect(3)
    end

    net.Start("BookDota_RequestStats")
    net.SendToServer()

    timer.Create("BookDota_TeamSelectRefresh", 1, 0, function()
        if not IsValid(selectFrame) then
            timer.Remove("BookDota_TeamSelectRefresh")
            return
        end
        net.Start("BookDota_RequestStats")
        net.SendToServer()
    end)
end

-- =========================================================
-- ВЫБОР РОЛИ
-- =========================================================
function OpenRoleSelect(team)
    if IsValid(selectFrame) then selectFrame:Remove() end
    selectFrame = nil
    _G._BookDotaRoleSelectFrame = nil

    local isDefense = (BOOK_DOTA.GAME_MODE == 4)
    if isDefense then team = 3 end

    selectedTeam = team
    selectedRole = nil

    BOOK_DOTA.UIFlow = "roleselect"

    local frame = vgui.Create("DFrame")
    selectFrame = frame
    _G._BookDotaRoleSelectFrame = frame
    frame:SetSize(ScrW(), ScrH())
    frame:SetPos(0, 0)
    frame:SetTitle("")
    frame:ShowCloseButton(false)
    frame:MakePopup()

    frame.OnRemove = function()
        if selectFrame == frame then selectFrame = nil end
        if _G._BookDotaRoleSelectFrame == frame then _G._BookDotaRoleSelectFrame = nil end
        timer.Remove("BookDota_RoleSelectRefresh")
    end

    local teamCol = team == 2 and COL_ATTACKER or COL_DEFENDER
    local teamName = team == 2 and "DIRE" or "RADIANT"

    -- =========================================================
    -- DEFENSE: полноэкранный фон с моделью Radiant
    -- =========================================================
    if isDefense then
        local bgPanel = vgui.Create("DPanel", frame)
        bgPanel:SetPos(0, 0)
        bgPanel:SetSize(ScrW(), ScrH())
        bgPanel:SetPaintBackground(false)
        bgPanel:SetMouseInputEnabled(false)
        bgPanel:SetZPos(-2)
        bgPanel.Paint = function(_, w, h)
            draw.RoundedBox(0, 0, 0, w, h, Color(10, 15, 30, 200))
            surface.SetDrawColor(COL_DEFENDER.r, COL_DEFENDER.g, COL_DEFENDER.b, 30)
            surface.DrawRect(0, 0, w, h)
        end

        local radiantModel = vgui.Create("DModelPanel", frame)
        radiantModel:SetPos(0, 0)
        radiantModel:SetSize(ScrW(), ScrH())
        radiantModel:SetModel("models/player/gasmask.mdl")
        radiantModel:SetMouseInputEnabled(false)
        radiantModel:SetCursor("none")
        radiantModel:SetZPos(-1)

        function radiantModel:LayoutEntity(ent)
            ent:SetAngles(Angle(0, 0, 0))
            local seq = ent:LookupSequence("Idle_all_01")
            if seq < 0 then seq = ent:LookupSequence("idle_all_01") end
            if seq < 0 then seq = ent:LookupSequence("Idle") end
            if seq >= 0 then ent:SetSequence(seq) end
        end

        do
            local mn, mx = radiantModel.Entity:GetRenderBounds()
            local size = math.max(mn:Distance(mx), 1)
            radiantModel:SetFOV(40)
            radiantModel:SetCamPos(Vector(size * 1.5, 0, size * 0.55))
            radiantModel:SetLookAt(Vector(0, 0, size * 0.55))
        end
    end

    -- =========================================================
    -- PAINT: заголовок
    -- =========================================================
    frame.Paint = function(self, w, h)
        draw.RoundedBox(0, 0, 0, w, h, COL_BG)

        local titleY = isDefense and (h * 0.12) or (h * 0.05)

        draw.SimpleText(
            "CHOOSE YOUR ROLE",
            "DermaLarge",
            w / 2, titleY,
            teamCol,
            TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP
        )

        draw.SimpleText(
            isDefense and "You defend the Radiant Ancient." or ("Side: " .. teamName),
            "DermaDefault",
            w / 2, titleY + 34,
            COL_TEXT_DIM,
            TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP
        )

        if not isDefense then
            draw.SimpleText(
                "← Back to sides",
                "DermaDefaultBold",
                20, 20,
                COL_TEXT_DIM,
                TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP
            )
        end
    end

    -- =========================================================
    -- Кнопка "Назад" — только вне Defense
    -- =========================================================
    if not isDefense then
        local backBtn = vgui.Create("DButton", frame)
        backBtn:SetPos(0, 0)
        backBtn:SetSize(200, 60)
        backBtn:SetText("")
        backBtn.Paint = function() end
        backBtn.DoClick = function()
            surface.PlaySound("dota/Ui_buttonclick.ogg")
            OpenTeamSelect()
        end
    end

    -- =========================================================
    -- СЕТКА РОЛЕЙ
    -- =========================================================
    local roles = {}
    for id, data in pairs(BOOK_DOTA.ROLES or {}) do
        roles[#roles + 1] = { id = id, data = data }
    end

    table.sort(roles, function(a, b) return a.id < b.id end)

    local count = #roles
    local cardW = math.min(360, (ScrW() - 100) / count)
    local cardH = ScrH() * 0.5
    local gap = 20
    local totalW = count * cardW + (count - 1) * gap
    local startX = (ScrW() - totalW) / 2
    local cardY = isDefense and (ScrH() * 0.28) or (ScrH() * 0.2)

    for i, r in ipairs(roles) do
        local roleId = r.id
        local roleData = r.data
        local x = startX + (i - 1) * (cardW + gap)

        local card = vgui.Create("DButton", frame)
        card:SetPos(x, cardY)
        card:SetSize(cardW, cardH)
        card:SetText("")
        card._selected = false

        local descLabel = vgui.Create("DLabel", card)
        descLabel:SetPos(15, 90)
        descLabel:SetSize(cardW - 30, cardH - 180)
        descLabel:SetText(roleData.desc or "")
        descLabel:SetFont("DermaDefault")
        descLabel:SetTextColor(COL_TEXT_DIM)
        descLabel:SetWrap(true)
        descLabel:SetAutoStretchVertical(true)
        descLabel:SetContentAlignment(5)
        descLabel:SetMouseInputEnabled(false)

        card.Paint = function(self2, w, h)
            local bg = self2:IsHovered() and Color(50, 30, 65, 240) or Color(30, 20, 40, 230)
            if selectedRole == roleId then
                bg = COL_SELECTED
            end

            draw.RoundedBox(8, 0, 0, w, h, bg)
            surface.SetDrawColor(roleData.color)
            surface.DrawOutlinedRect(0, 0, w, h, 2)

            surface.SetDrawColor(roleData.color)
            surface.DrawRect(0, 0, w, 6)

            draw.SimpleText(
                roleData.name or roleId,
                "DermaLarge",
                w / 2, 24,
                roleData.color,
                TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP
            )

            local stats = (roleStats[selectedTeam] and roleStats[selectedTeam][roleId])
                or { count = 0, limit = 1 }
            local limitText = stats.count .. "/" .. stats.limit
            local limitCol = (stats.count >= stats.limit) and Color(200, 80, 80) or Color(180, 255, 200)

            draw.SimpleText(
                "Players: " .. limitText,
                "DermaDefaultBold",
                w / 2, 58,
                limitCol,
                TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP
            )

            local shop = BOOK_DOTA.ROLE_SHOP and BOOK_DOTA.ROLE_SHOP[roleId] or {}
            local cats = {}
            for cat, allowed in pairs(shop) do
                if allowed then
                    cats[#cats + 1] = cat
                end
            end

            if #cats > 0 then
                draw.SimpleText(
                    table.concat(cats, ", "),
                    "DermaDefault",
                    w / 2, h - 70,
                    Color(120, 110, 140),
                    TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP
                )
            end

            draw.SimpleText(
                "ENTER ROLE",
                "DermaDefaultBold",
                w / 2, h - 30,
                self2:IsHovered() and Color(255, 255, 255) or roleData.color,
                TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER
            )
        end

        card.DoClick = function()
            if not selectedTeam then return end

            local stats = (roleStats[selectedTeam] and roleStats[selectedTeam][roleId])
                or { count = 0, limit = 1 }
            if stats.count >= stats.limit then
                chat.AddText(Color(255, 100, 100), "[Dota] Role " .. roleId .. " is full in this team.")
                surface.PlaySound("dota/Ui_buttonclick.ogg")
                return
            end

            net.Start("BookDota_PickRole")
                net.WriteString(roleId)
            net.SendToServer()

            local teamToSend = selectedTeam
            timer.Simple(0.1, function()
                net.Start("BookDota_PickTeam")
                    net.WriteUInt(teamToSend, 8)
                net.SendToServer()
            end)

            BOOK_DOTA.UIFlow = "game"
            surface.PlaySound("dota/Ui_buttonrollover.ogg")

            if IsValid(selectFrame) then
                selectFrame:Remove()
                selectFrame = nil
            end
            _G._BookDotaRoleSelectFrame = nil
        end
    end

    net.Start("BookDota_RequestStats")
    net.SendToServer()

    timer.Create("BookDota_RoleSelectRefresh", 1, 0, function()
        if not IsValid(selectFrame) then
            timer.Remove("BookDota_RoleSelectRefresh")
            return
        end
        net.Start("BookDota_RequestStats")
        net.SendToServer()
    end)
end

-- =========================================================
-- Команда для ручного открытия выбора команды (отладка)
-- =========================================================
concommand.Add("bookdota_select", function()
    if BOOK_DOTA.GAME_MODE == 4 then
        OpenRoleSelect(3)
    else
        OpenTeamSelect()
    end
end)