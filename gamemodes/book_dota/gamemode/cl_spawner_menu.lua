local frame = nil

-- =========================================================
-- Категории лейнов
-- =========================================================
local LANE_CHOICES = {
    { label = "Easy (Radiant)",      value = "easy_radiant" },
    { label = "Easy (Dire)",         value = "easy_dire" },
    { label = "Mid (Radiant)",       value = "mid_radiant" },
    { label = "Mid (Dire)",          value = "mid_dire" },
    { label = "Hard (Radiant)",      value = "hard_radiant" },
    { label = "Hard (Dire)",         value = "hard_dire" },
    { label = "Fountain (Radiant)",  value = "fountain_radiant" },
    { label = "Fountain (Dire)",     value = "fountain_dire" },
}

local ENTITY_CLASSES = {
    { name = "BUILDING Tower (thaum_tower)",                 class = "thaum_tower" },
    { name = "BUILDING Fountain (thaum_fountain)",           class = "thaum_fountain" },
    { name = "BUILDING Outpost (thaum_avanpost)",            class = "thaum_avanpost" },
    { name = "BUILDING Forge (thaum_forge)",                 class = "thaum_forge" },
    { name = "BUILDING Sanctum (thaum_sanctum)",             class = "thaum_sanctum" },
    { name = "BUILDING Altar (thaum_altar)",                 class = "thaum_altar" },
    { name = "BUILDING Observer (thaum_observer)",           class = "thaum_observer" },
    { name = "BUILDING Nether Portal (thaum_portal)",        class = "thaum_portal" },
    { name = "BUILDING Observing Ward (thaum_ward)",         class = "thaum_ward" },
    { name = "PROP Tree (book_dota_tree)",                        class = "book_dota_tree" },
    { name = "PROP Rock (book_dota_rock)",                        class = "book_dota_rock" },
	    { name = "PROP Border Rock (book_dota_rock)",                        class = "book_dota_rock_border" },
	
    { name = "NEUTRAL Creep: Skeleton (melee)",              class = "book_dota_creep_melee" },
    { name = "NEUTRAL Creep: Bone Archer (ranged)",          class = "book_dota_creep_ranged" },
    { name = "NEUTRAL Creep: Roshan",                        class = "book_dota_creep_roshan" },
    { name = "LANE Creep: Skeleton (melee)",                 class = "book_dota_creep_lane_melee" },
    { name = "LANE Creep: Archer (ranged)",                  class = "book_dota_creep_lane_ranged" },
    { name = "PAD Jump Pad",                                class = "ent_book_dota_jumppad" },
    { name = "PAD Pusher",                                  class = "ent_book_dota_pusher" },
    { name = "PAD Speed Pad",                               class = "ent_book_dota_speedpad" },
    { name = "Health Kit (item_healthkit)",                  class = "item_healthkit" },
    { name = "Battery (item_battery)",                       class = "item_battery" },
    { name = "Rune",                                         class = "ent_book_dota_rune" },
}

local GUARD_CLASSES = {
    { name = "Guard: Skeleton (melee)",     class = "book_dota_creep_melee" },
    { name = "Guard: Bone Archer (ranged)", class = "book_dota_creep_ranged" },
}

-- Список классов, для которых показываем пад-параметры
local PAD_CLASSES = {
    ["ent_book_dota_jumppad"]  = true,
    ["ent_book_dota_pusher"]   = true,
    ["ent_book_dota_speedpad"] = true,
}

-- =========================================================
-- Хелперы
-- =========================================================
local function FindComboNameForClass(class)
    if not class or class == "" then return nil end
    for _, entry in ipairs(ENTITY_CLASSES) do
        if entry.class == class then return entry.name end
    end
    return nil
end

local function FindGuardNameForClass(class)
    if not class or class == "" then return nil end
    for _, entry in ipairs(GUARD_CLASSES) do
        if entry.class == class then return entry.name end
    end
    return nil
end

local function FindLaneLabelForValue(value)
    if not value or value == "" then return nil end
    for _, entry in ipairs(LANE_CHOICES) do
        if entry.value == value then return entry.label end
    end
    return nil
end

local function SplitLaneTier(combined)
    if not combined or combined == "" then return "", 1 end
    local base, tier = combined:match("^([^:]+):?(%d*)$")
    if not base then return combined, 1 end
    return base, (tonumber(tier) or 1)
end

local function BuildLaneString(class, baseLane, tier)
    if not baseLane or baseLane == "" then return "" end
    if class == "thaum_tower" then
        return baseLane .. ":" .. tostring(math.max(1, math.floor(tier or 1)))
    end
    return baseLane
end

local function PopulateLaneCombo(combo, currentValue, includeAuto)
    if includeAuto then
        combo:AddChoice("Auto (empty)", "")
    end

    local found = false
    for _, entry in ipairs(LANE_CHOICES) do
        combo:AddChoice(entry.label, entry.value)
        if entry.value == currentValue then found = true end
    end

    if currentValue and currentValue ~= "" and not found then
        combo:AddChoice(currentValue .. " (custom)", currentValue)
    end

    if includeAuto and (currentValue == nil or currentValue == "") then
        combo:SetValue("Auto (empty)")
    elseif currentValue and currentValue ~= "" then
        local lbl = FindLaneLabelForValue(currentValue)
        if lbl then
            combo:SetValue(lbl)
        else
            combo:SetValue(currentValue .. " (custom)")
        end
    end
end

local function AddLabeledEntry(parent, y, labelText, initialText, placeholder, onChange)
    local lbl = vgui.Create("DLabel", parent)
    lbl:SetPos(0, y)
    lbl:SetSize(380, 18)
    lbl:SetText(labelText)
    lbl:SetTextColor(Color(180, 180, 200))
    lbl:SetFont("DermaDefault")

    local entry = vgui.Create("DTextEntry", parent)
    entry:SetPos(0, y + 20)
    entry:SetSize(380, 30)
    entry:SetText(initialText or "")
    if placeholder then entry:SetPlaceholderText(placeholder) end
    if onChange then entry.OnChange = onChange end
    return entry
end

local function AddLabeledCombo(parent, y, labelText)
    local lbl = vgui.Create("DLabel", parent)
    lbl:SetPos(0, y)
    lbl:SetSize(380, 18)
    lbl:SetText(labelText)
    lbl:SetTextColor(Color(180, 180, 200))
    lbl:SetFont("DermaDefault")

    local combo = vgui.Create("DComboBox", parent)
    combo:SetPos(0, y + 20)
    combo:SetSize(380, 30)
    return combo
end

-- =========================================================
-- Окно редактора
-- =========================================================
hook.Add("PlayerButtonDown", "DotaSpawner_OpenMenu", function(ply, button)
    if ply ~= LocalPlayer() then return end
    if button ~= KEY_E then return end

    local wep = ply:GetActiveWeapon()
    if not IsValid(wep) or wep:GetClass() ~= "weapon_book_dota_spawner" then return end

    if vgui.CursorVisible() and IsValid(vgui.GetKeyboardFocus()) then return end

    -- E acts contextually: inspect/edit a node or print creep route data.
    -- Spawn nodes are non-solid, so EyeTrace cannot reliably hit them.
    -- Search a narrow view cone instead, just like the spawner's delete tool.
    local eyePos = ply:EyePos()
    local aim = ply:GetAimVector()
    local bestTarget
    local bestDist = 450 * 450

    for _, target in ipairs(ents.FindInSphere(eyePos, 450)) do
        if not IsValid(target) then continue end

        local class = target:GetClass()
        local isNode = class == "ent_book_dota_spawn"
            or class == "ent_book_dota_ent_spawn"
            or class == "ent_book_dota_waypoint"
            or class == "ent_book_dota_guard_spawn"
        local isCreep = string.StartWith(class, "book_dota_creep_")
            or target.CreepClass ~= nil

        if not isNode and not isCreep then continue end

        local toTarget = target:WorldSpaceCenter() - eyePos
        local distSqr = toTarget:LengthSqr()
        if distSqr < 1 or distSqr >= bestDist then continue end
        if aim:Dot(toTarget:GetNormalized()) < 0.85 then continue end

        bestTarget = target
        bestDist = distSqr
    end

    if IsValid(bestTarget) then
        net.Start("BookDota_NodeEditor_Request")
        net.SendToServer()
        return
    end

    if IsValid(frame) then frame:Remove() end

    local defaults = {
        TeamId          = 2,
        RoleId          = "any",
        Priority        = 0,
        WaypointLane    = "mid",
        WaypointOrder   = 0,
        SpawnClass      = "item_healthkit",
        RespawnTime     = 0,
        SpawnRadius     = 60,
        SpawnLane       = "",
        SpawnLaneBase   = "",
        SpawnTowerTier  = 1,
        EntityTeamId    = 0,
        CurrentMode     = "player",
        SpawnerPreset   = "normal",

        GuardTeamId     = 3,
        GuardClass      = "book_dota_creep_melee",
        GuardCount      = 2,
        GuardRadius     = 80,

        -- Pad parameters
        PadJumpPower     = 600,
        PadHorizBoost    = 1.5,
        PadPushForce     = 900,
        PadUpBoost       = 200,
        PadSpeedPercent  = 50,
        PadDuration      = 3.0,
        PadCooldown      = 0.5,
        PadTriggerRadius = 110,
    }
    for k, v in pairs(defaults) do
        if wep[k] == nil then wep[k] = v end
    end

    -- Синхронизация текущих значений на сервер
    net.Start("DotaSpawner_SetTeam")          net.WriteInt(wep.TeamId, 8)        net.SendToServer()
    net.Start("DotaSpawner_SetRole")          net.WriteString(wep.RoleId)         net.SendToServer()
    net.Start("DotaSpawner_SetPriority")      net.WriteInt(wep.Priority, 8)       net.SendToServer()
    net.Start("DotaSpawner_SetWaypointLane")  net.WriteString(wep.WaypointLane)   net.SendToServer()
    net.Start("DotaSpawner_SetWaypointOrder") net.WriteInt(wep.WaypointOrder, 16) net.SendToServer()
    net.Start("DotaSpawner_SetClass")         net.WriteString(wep.SpawnClass)     net.SendToServer()
    net.Start("DotaSpawner_SetRespawn")       net.WriteFloat(wep.RespawnTime)     net.SendToServer()
    net.Start("DotaSpawner_SetRadius")        net.WriteFloat(wep.SpawnRadius)     net.SendToServer()
    net.Start("DotaSpawner_SetSpawnLane")     net.WriteString(wep.SpawnLane)      net.SendToServer()
    net.Start("DotaSpawner_SetEntityTeam")    net.WriteInt(wep.EntityTeamId, 8)   net.SendToServer()
    net.Start("DotaSpawner_SetMode")          net.WriteString(wep.CurrentMode)    net.SendToServer()

    -- Guard defaults sync
    net.Start("DotaSpawner_SetGuardTeam")     net.WriteInt(wep.GuardTeamId, 8)    net.SendToServer()
    net.Start("DotaSpawner_SetGuardClass")    net.WriteString(wep.GuardClass)     net.SendToServer()
    net.Start("DotaSpawner_SetGuardCount")    net.WriteInt(wep.GuardCount, 8)     net.SendToServer()
    net.Start("DotaSpawner_SetGuardRadius")   net.WriteFloat(wep.GuardRadius)     net.SendToServer()

    -- Pad defaults sync
    net.Start("DotaSpawner_SetPadParams")
        net.WriteFloat(wep.PadJumpPower     or 600)
        net.WriteFloat(wep.PadHorizBoost    or 1.5)
        net.WriteFloat(wep.PadPushForce     or 900)
        net.WriteFloat(wep.PadUpBoost       or 200)
        net.WriteFloat(wep.PadSpeedPercent  or 50)
        net.WriteFloat(wep.PadDuration      or 3.0)
        net.WriteFloat(wep.PadCooldown      or 0.5)
        net.WriteFloat(wep.PadTriggerRadius or 110)
    net.SendToServer()

    local f = vgui.Create("DFrame")
    frame = f
    f:SetSize(420, 1200)
    f:Center()
    f:SetTitle("Dota Spawn Editor")
    f:MakePopup()

    f.Paint = function(self, w, h)
        draw.RoundedBox(6, 0, 0, w, h, Color(20, 15, 25, 240))
    end

    local playerPanel, entityPanel, waypointPanel, guardPanel

    local function UpdateVisibility()
        local mode = wep.CurrentMode or "player"
        if IsValid(playerPanel)   then playerPanel:SetVisible(mode == "player") end
        if IsValid(entityPanel)   then entityPanel:SetVisible(mode == "entity") end
        if IsValid(waypointPanel) then waypointPanel:SetVisible(mode == "waypoint") end
        if IsValid(guardPanel)    then guardPanel:SetVisible(mode == "guard") end
    end

    ---------------------------------------------------------
    -- Edit mode
    ---------------------------------------------------------
    local modeLabel = vgui.Create("DLabel", f)
    modeLabel:SetPos(20, 32)
    modeLabel:SetSize(380, 18)
    modeLabel:SetText("Edit mode")
    modeLabel:SetTextColor(Color(180, 180, 200))
    modeLabel:SetFont("DermaDefault")

    local modeCombo = vgui.Create("DComboBox", f)
    modeCombo:SetPos(20, 52)
    modeCombo:SetSize(380, 30)
    modeCombo:AddChoice("Player Spawn", "player")
    modeCombo:AddChoice("Entity Spawn", "entity")
    modeCombo:AddChoice("Waypoint", "waypoint")
    modeCombo:AddChoice("Guard Spawn", "guard")

    local modeNames = {
        player   = "Player Spawn",
        entity   = "Entity Spawn",
        waypoint = "Waypoint",
        guard    = "Guard Spawn",
    }
    local currentMode = wep.CurrentMode or "player"
    modeCombo:SetValue(modeNames[currentMode] or "Player Spawn")

    modeCombo.OnSelect = function(_, _, _, data)
        wep.CurrentMode = data
        net.Start("DotaSpawner_SetMode")
            net.WriteString(data)
        net.SendToServer()
        UpdateVisibility()
    end

    -- =========================================================
    -- Save preset
    -- =========================================================
    local presetLabel = vgui.Create("DLabel", f)
    presetLabel:SetPos(20, 90)
    presetLabel:SetSize(380, 18)
    presetLabel:SetText("Save preset (where Save writes the file)")
    presetLabel:SetTextColor(Color(180, 180, 200))
    presetLabel:SetFont("DermaDefault")

    local presetCombo = vgui.Create("DComboBox", f)
    presetCombo:SetPos(20, 110)
    presetCombo:SetSize(380, 30)
    presetCombo:AddChoice("Normal (default layout)", "normal")
    presetCombo:AddChoice("Defense (PvE layout)",    "defense")

    if wep.SpawnerPreset == "defense" then
        presetCombo:SetValue("Defense (PvE layout)")
    else
        wep.SpawnerPreset = wep.SpawnerPreset or "normal"
        presetCombo:SetValue("Normal (default layout)")
    end

    presetCombo.OnSelect = function(_, _, _, data)
        wep.SpawnerPreset = data
    end

    ---------------------------------------------------------
    -- PLAYER PANEL
    ---------------------------------------------------------
    playerPanel = vgui.Create("DPanel", f)
    playerPanel:SetPos(20, 155)
    playerPanel:SetSize(380, 200)
    playerPanel.Paint = function() end

    local teamCombo = AddLabeledCombo(playerPanel, 0, "Team (which team this spawn belongs to)")
    teamCombo:AddChoice("Attackers (2)", 2)
    teamCombo:AddChoice("Defenders (3)", 3)
    teamCombo:SetValue(wep.TeamId == 2 and "Attackers (2)" or "Defenders (3)")
    teamCombo.OnSelect = function(_, _, _, data)
        wep.TeamId = data
        net.Start("DotaSpawner_SetTeam")
            net.WriteInt(data, 8)
        net.SendToServer()
    end

    local roleCombo = AddLabeledCombo(playerPanel, 55, "Role (Any = fallback for all roles)")
    roleCombo:AddChoice("Any", "any")
    roleCombo:AddChoice("Carry", "carry")
    roleCombo:AddChoice("Mid", "mid")
    roleCombo:AddChoice("Support", "support")
    roleCombo:AddChoice("Hardlane", "hardlane")
    local roleLabelMap = {
        any = "Any", carry = "Carry", mid = "Mid",
        support = "Support", hardlane = "Hardlane",
    }
    roleCombo:SetValue(roleLabelMap[wep.RoleId] or "Any")
    roleCombo.OnSelect = function(_, _, _, data)
        wep.RoleId = data
        net.Start("DotaSpawner_SetRole")
            net.WriteString(data)
        net.SendToServer()
    end

    local priorityEntry
    priorityEntry = AddLabeledEntry(playerPanel, 110,
        "Priority (higher wins if several spawns match)",
        tostring(wep.Priority or 0),
        "Priority",
        function()
            local n = tonumber(priorityEntry:GetValue()) or 0
            wep.Priority = n
            net.Start("DotaSpawner_SetPriority")
                net.WriteInt(n, 8)
            net.SendToServer()
        end)

    ---------------------------------------------------------
    -- WAYPOINT PANEL
    ---------------------------------------------------------
    waypointPanel = vgui.Create("DPanel", f)
    waypointPanel:SetPos(20, 155)
    waypointPanel:SetSize(380, 140)
    waypointPanel.Paint = function() end

    local laneCombo = AddLabeledCombo(waypointPanel, 0, "Lane (category for this waypoint chain)")
    PopulateLaneCombo(laneCombo, wep.WaypointLane or "mid", false)
    laneCombo.OnSelect = function(_, _, _, data)
        if not data or data == "" then return end
        wep.WaypointLane = data
        net.Start("DotaSpawner_SetWaypointLane")
            net.WriteString(data)
        net.SendToServer()
    end

    local orderLabel = vgui.Create("DLabel", waypointPanel)
    orderLabel:SetPos(0, 55)
    orderLabel:SetSize(380, 18)
    orderLabel:SetText("Order (position in the chain: 0, 1, 2, ...)")
    orderLabel:SetTextColor(Color(180, 180, 200))
    orderLabel:SetFont("DermaDefault")

    local orderEntry = vgui.Create("DTextEntry", waypointPanel)
    orderEntry:SetPos(0, 75)
    orderEntry:SetSize(270, 30)
    orderEntry:SetText(tostring(wep.WaypointOrder or 0))
    orderEntry:SetPlaceholderText("Order")

    local function ApplyOrderValue(n)
        n = math.max(0, math.floor((tonumber(n) or 0) + 0.5))
        wep.WaypointOrder = n
        orderEntry:SetText(tostring(n))
        net.Start("DotaSpawner_SetWaypointOrder")
            net.WriteInt(n, 16)
        net.SendToServer()
    end

    orderEntry.OnChange = function()
        local n = tonumber(orderEntry:GetValue()) or 0
        n = math.max(0, math.floor(n + 0.5))
        wep.WaypointOrder = n
        net.Start("DotaSpawner_SetWaypointOrder")
            net.WriteInt(n, 16)
        net.SendToServer()
    end

    local minusBtn = vgui.Create("DButton", waypointPanel)
    minusBtn:SetPos(275, 75)
    minusBtn:SetSize(50, 30)
    minusBtn:SetText("-1")
    minusBtn.DoClick = function()
        ApplyOrderValue((tonumber(orderEntry:GetValue()) or 0) - 1)
    end

    local plusBtn = vgui.Create("DButton", waypointPanel)
    plusBtn:SetPos(330, 75)
    plusBtn:SetSize(50, 30)
    plusBtn:SetText("+1")
    plusBtn.DoClick = function()
        ApplyOrderValue((tonumber(orderEntry:GetValue()) or 0) + 1)
    end

    ---------------------------------------------------------
    -- ENTITY PANEL
    ---------------------------------------------------------
    entityPanel = vgui.Create("DPanel", f)
    entityPanel:SetPos(20, 155)
    entityPanel:SetSize(380, 700)
    entityPanel.Paint = function() end

    local classEntry, respawnEntry, radiusEntry, classCombo
    local tierLbl, tierEntry
    local padLbl, padJumpEntry, padBoostEntry, padPushEntry, padSpeedEntry, padRadiusEntry

    local function UpdateTierVisibility()
        local show = (wep.SpawnClass == "thaum_tower")
        if IsValid(tierLbl)   then tierLbl:SetVisible(show) end
        if IsValid(tierEntry) then tierEntry:SetVisible(show) end
    end

    local function UpdatePadVisibility()
        local show = PAD_CLASSES[wep.SpawnClass or ""] == true
        if IsValid(padLbl)        then padLbl:SetVisible(show) end
        if IsValid(padJumpEntry)  then padJumpEntry:SetVisible(show) end
        if IsValid(padBoostEntry) then padBoostEntry:SetVisible(show) end
        if IsValid(padPushEntry)  then padPushEntry:SetVisible(show) end
        if IsValid(padSpeedEntry) then padSpeedEntry:SetVisible(show) end
        if IsValid(padRadiusEntry) then padRadiusEntry:SetVisible(show) end
    end

    local function PushSpawnLane()
        wep.SpawnLane = BuildLaneString(
            wep.SpawnClass, wep.SpawnLaneBase, wep.SpawnTowerTier
        )
        net.Start("DotaSpawner_SetSpawnLane")
            net.WriteString(wep.SpawnLane)
        net.SendToServer()
    end

    local function PushPadParams()
        net.Start("DotaSpawner_SetPadParams")
            net.WriteFloat(wep.PadJumpPower     or 600)
            net.WriteFloat(wep.PadHorizBoost    or 1.5)
            net.WriteFloat(wep.PadPushForce     or 900)
            net.WriteFloat(wep.PadUpBoost       or 200)
            net.WriteFloat(wep.PadSpeedPercent  or 50)
            net.WriteFloat(wep.PadDuration      or 3.0)
            net.WriteFloat(wep.PadCooldown      or 0.5)
            net.WriteFloat(wep.PadTriggerRadius or 110)
        net.SendToServer()
    end

    classEntry = AddLabeledEntry(entityPanel, 0,
        "Entity class (spawn class of the node)",
        wep.SpawnClass or "item_healthkit",
        "Entity class",
        function()
            local v = classEntry:GetValue() or ""
            wep.SpawnClass = v
            net.Start("DotaSpawner_SetClass")
                net.WriteString(v)
            net.SendToServer()
            local matchName = FindComboNameForClass(v)
            if matchName and IsValid(classCombo) then
                classCombo:SetValue(matchName)
            end
            PushSpawnLane()
            UpdateTierVisibility()
            UpdatePadVisibility()
        end)

    respawnEntry = AddLabeledEntry(entityPanel, 55,
        "Respawn time in seconds (0 = never respawn)",
        tostring(wep.RespawnTime or 0),
        "Respawn time (0 = never)",
        function()
            local n = tonumber(respawnEntry:GetValue()) or 0
            wep.RespawnTime = n
            net.Start("DotaSpawner_SetRespawn")
                net.WriteFloat(n)
            net.SendToServer()
        end)

    radiusEntry = AddLabeledEntry(entityPanel, 110,
        "Spawn radius (scatter of spawned entities)",
        tostring(wep.SpawnRadius or 60),
        "Spawn radius",
        function()
            local n = tonumber(radiusEntry:GetValue()) or 60
            wep.SpawnRadius = n
            net.Start("DotaSpawner_SetRadius")
                net.WriteFloat(n)
            net.SendToServer()
        end)

    do
        local b, t = SplitLaneTier(wep.SpawnLane)
        if not wep.SpawnLaneBase or wep.SpawnLaneBase == "" then
            wep.SpawnLaneBase = b
        end
        if not wep.SpawnTowerTier then
            wep.SpawnTowerTier = t
        end
    end

    local laneEntityCombo = AddLabeledCombo(entityPanel, 165,
        "Lane (creeps: base; tower: base + tier)")
    PopulateLaneCombo(laneEntityCombo, wep.SpawnLaneBase or "", true)
    laneEntityCombo.OnSelect = function(_, _, _, data)
        wep.SpawnLaneBase = data or ""
        PushSpawnLane()
    end

    tierLbl = vgui.Create("DLabel", entityPanel)
    tierLbl:SetPos(0, 220)
    tierLbl:SetSize(380, 18)
    tierLbl:SetText("Tower tier (1, 2, 3… — only for thaum_tower)")
    tierLbl:SetTextColor(Color(180, 180, 200))
    tierLbl:SetFont("DermaDefault")

    tierEntry = vgui.Create("DTextEntry", entityPanel)
    tierEntry:SetPos(0, 240)
    tierEntry:SetSize(380, 30)
    tierEntry:SetNumeric(true)
    tierEntry:SetText(tostring(wep.SpawnTowerTier or 1))
    tierEntry.OnChange = function()
        local n = tonumber(tierEntry:GetValue()) or 1
        n = math.max(1, math.floor(n + 0.5))
        wep.SpawnTowerTier = n
        PushSpawnLane()
    end

    UpdateTierVisibility()

    classCombo = AddLabeledCombo(entityPanel, 275, "Quick pick entity class")
    for _, entry in ipairs(ENTITY_CLASSES) do
        classCombo:AddChoice(entry.name, entry.class)
    end
    local currentComboName = FindComboNameForClass(wep.SpawnClass)
    if currentComboName then
        classCombo:SetValue(currentComboName)
    end
    classCombo.OnSelect = function(_, _, _, data)
        wep.SpawnClass = data
        net.Start("DotaSpawner_SetClass")
            net.WriteString(data)
        net.SendToServer()
        classEntry:SetText(data)
        PushSpawnLane()
        UpdateTierVisibility()
        UpdatePadVisibility()
    end

    local entityTeamCombo = AddLabeledCombo(entityPanel, 330,
        "Entity team (owner of spawned entity)")
    entityTeamCombo:AddChoice("Neutral (0)", 0)
    entityTeamCombo:AddChoice("Attackers (2)", 2)
    entityTeamCombo:AddChoice("Defenders (3)", 3)
    local currentTeam = wep.EntityTeamId or 0
    local teamName = "Neutral (0)"
    if currentTeam == 2 then teamName = "Attackers (2)"
    elseif currentTeam == 3 then teamName = "Defenders (3)" end
    entityTeamCombo:SetValue(teamName)
    entityTeamCombo.OnSelect = function(_, _, _, data)
        wep.EntityTeamId = data
        net.Start("DotaSpawner_SetEntityTeam")
            net.WriteInt(data, 8)
        net.SendToServer()
    end

    ---------------------------------------------------------
    -- PAD PARAMETERS
    ---------------------------------------------------------
    padLbl = vgui.Create("DLabel", entityPanel)
    padLbl:SetPos(0, 385)
    padLbl:SetSize(380, 18)
    padLbl:SetText("Pad parameters (only for Jump / Pusher / Speed pads)")
    padLbl:SetTextColor(Color(220, 180, 120))
    padLbl:SetFont("DermaDefault")

    padJumpEntry = AddLabeledEntry(entityPanel, 405,
        "JumpPower (jump pad)",
        tostring(wep.PadJumpPower or 600),
        "JumpPower",
        function()
            wep.PadJumpPower = tonumber(padJumpEntry:GetValue()) or 600
            PushPadParams()
        end)

    padBoostEntry = AddLabeledEntry(entityPanel, 460,
        "HorizBoost (jump pad, multiplier)",
        tostring(wep.PadHorizBoost or 1.5),
        "HorizBoost",
        function()
            wep.PadHorizBoost = tonumber(padBoostEntry:GetValue()) or 1.5
            PushPadParams()
        end)

    padPushEntry = AddLabeledEntry(entityPanel, 515,
        "PushForce (pusher)",
        tostring(wep.PadPushForce or 900),
        "PushForce",
        function()
            wep.PadPushForce = tonumber(padPushEntry:GetValue()) or 900
            PushPadParams()
        end)

    padSpeedEntry = AddLabeledEntry(entityPanel, 570,
        "SpeedBonusPercent (speed pad)",
        tostring(wep.PadSpeedPercent or 50),
        "Speed %",
        function()
            wep.PadSpeedPercent = tonumber(padSpeedEntry:GetValue()) or 50
            PushPadParams()
        end)

    padRadiusEntry = AddLabeledEntry(entityPanel, 625,
        "TriggerRadius (all pads)",
        tostring(wep.PadTriggerRadius or 110),
        "Radius",
        function()
            wep.PadTriggerRadius = tonumber(padRadiusEntry:GetValue()) or 110
            PushPadParams()
        end)

    UpdatePadVisibility()

    ---------------------------------------------------------
    -- GUARD PANEL
    ---------------------------------------------------------
    guardPanel = vgui.Create("DPanel", f)
    guardPanel:SetPos(20, 155)
    guardPanel:SetSize(380, 320)
    guardPanel.Paint = function() end

    local guardTeamCombo = AddLabeledCombo(guardPanel, 0, "Guard team (whose side they defend)")
    guardTeamCombo:AddChoice("Neutral (0)", 0)
    guardTeamCombo:AddChoice("Attackers (2)", 2)
    guardTeamCombo:AddChoice("Defenders (3)", 3)
    local gt = wep.GuardTeamId or 3
    local gtName = "Defenders (3)"
    if gt == 0 then gtName = "Neutral (0)"
    elseif gt == 2 then gtName = "Attackers (2)" end
    guardTeamCombo:SetValue(gtName)
    guardTeamCombo.OnSelect = function(_, _, _, data)
        wep.GuardTeamId = data
        net.Start("DotaSpawner_SetGuardTeam")
            net.WriteInt(data, 8)
        net.SendToServer()
    end

    local guardClassCombo = AddLabeledCombo(guardPanel, 55,
        "Guard class (NON-lane: melee/ranged neutral)")
    for _, entry in ipairs(GUARD_CLASSES) do
        guardClassCombo:AddChoice(entry.name, entry.class)
    end
    local gcName = FindGuardNameForClass(wep.GuardClass or "")
    if gcName then guardClassCombo:SetValue(gcName) end
    guardClassCombo.OnSelect = function(_, _, _, data)
        wep.GuardClass = data
        net.Start("DotaSpawner_SetGuardClass")
            net.WriteString(data)
        net.SendToServer()
    end

    local guardCountEntry
    guardCountEntry = AddLabeledEntry(guardPanel, 110,
        "Guard count (fixed per node)",
        tostring(wep.GuardCount or 2),
        "Count",
        function()
            local n = tonumber(guardCountEntry:GetValue()) or 2
            n = math.max(1, math.floor(n + 0.5))
            wep.GuardCount = n
            net.Start("DotaSpawner_SetGuardCount")
                net.WriteInt(n, 8)
            net.SendToServer()
        end)

    local guardRadiusEntry
    guardRadiusEntry = AddLabeledEntry(guardPanel, 165,
        "Guard spawn radius",
        tostring(wep.GuardRadius or 80),
        "Radius",
        function()
            local n = tonumber(guardRadiusEntry:GetValue()) or 80
            wep.GuardRadius = n
            net.Start("DotaSpawner_SetGuardRadius")
                net.WriteFloat(n)
            net.SendToServer()
        end)

    local guardHelp = vgui.Create("DLabel", guardPanel)
    guardHelp:SetPos(0, 220)
    guardHelp:SetSize(380, 80)
    guardHelp:SetText(
        "Guards stand near this node (no lane).\n" ..
        "They respawn every 2 waves in Defense.\n" ..
        "Use NON-lane classes (book_dota_creep_melee / _ranged)."
    )
    guardHelp:SetTextColor(Color(180, 180, 180))
    guardHelp:SetFont("DermaDefault")
    guardHelp:SetWrap(true)

    ---------------------------------------------------------
    -- Начальная видимость
    ---------------------------------------------------------
    UpdateVisibility()

    ---------------------------------------------------------
    -- Кнопки
    ---------------------------------------------------------
    local saveBtn = vgui.Create("DButton", f)
    saveBtn:SetPos(20, 860)
    saveBtn:SetSize(180, 40)
    saveBtn:SetText("Save All Nodes (R)")
    saveBtn.DoClick = function()
        net.Start("DotaSpawner_Save")
            net.WriteString(wep.SpawnerPreset or "normal")
        net.SendToServer()
    end

    local clearBtn = vgui.Create("DButton", f)
    clearBtn:SetPos(220, 860)
    clearBtn:SetSize(180, 40)
    clearBtn:SetText("Clear All Nodes")
    clearBtn.DoClick = function()
        net.Start("DotaSpawner_Clear")
        net.SendToServer()
    end

    local clearWaypointsBtn = vgui.Create("DButton", f)
    clearWaypointsBtn:SetPos(20, 905)
    clearWaypointsBtn:SetSize(380, 40)
    clearWaypointsBtn:SetText("Clear All Waypoints (keep other nodes)")
    clearWaypointsBtn.DoClick = function()
        net.Start("DotaSpawner_ClearWaypoints")
        net.SendToServer()
    end

    local helpLabel = vgui.Create("DLabel", f)
    helpLabel:SetPos(20, 955)
    helpLabel:SetSize(380, 240)
    helpLabel:SetText(
        "LMB: place node\n" ..
        "RMB: remove node under crosshair\n" ..
        "E: edit node / inspect creep route data\n" ..
        "R: save all nodes to data\n\n" ..

        "Waypoint mode:\n" ..
        "- Lane: chain category\n" ..
        "- Order: 0, 1, 2... position in the chain\n\n" ..

        "Lane creep spawn:\n" ..
        "- Entity mode + class book_dota_creep_lane_*\n" ..
        "- Lane: same category as the waypoint chain\n\n" ..

        "Pads (Jump / Pusher / Speed):\n" ..
        "- Entity mode + class ent_book_dota_*\n" ..
        "- Pad parameters block appears below\n" ..
        "- Pads placed directly (not as nodes)\n\n" ..

        "Guard spawn (Defense):\n" ..
        "- Non-lane class (melee/ranged neutral)\n" ..
        "- Fixed count per node\n" ..
        "- Respawns every 2 waves\n\n" ..

        "Towers (lane + tier):\n" ..
        "- base lane = mid/easy/hard_radiant/_dire\n" ..
        "- tier N requires tier N-1 to die first\n\n" ..

        "Save preset:\n" ..
        "- Normal — data/book_dota_spawns/<map>.txt\n" ..
        "- Defense — data/book_dota_spawns/<map>_defense.txt"
    )
    helpLabel:SetTextColor(Color(200, 200, 200))
    helpLabel:SetWrap(true)
end)