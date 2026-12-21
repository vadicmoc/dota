local GAME_EDITOR_FRAME
local EDITOR_DATA

local function SendEditorValue(item, value)
    net.Start("BookDota_GameEditor_SetValue")
        net.WriteString(item.root)
        net.WriteString(item.path)
        net.WriteString(tostring(value))
    net.SendToServer()
end

local function AddSettingRow(parent, item, y)
    local label = vgui.Create("DLabel", parent)
    label:SetPos(10, y + 5)
    label:SetSize(430, 24)
    label:SetText(item.label)

    if item.kind == "boolean" then
        local check = vgui.Create("DCheckBox", parent)
        check:SetPos(455, y + 5)
        check:SetValue(string.lower(item.value) == "true" and 1 or 0)
        check.OnChange = function(_, value)
            SendEditorValue(item, value and "true" or "false")
        end
        return 34
    end

    local entry = vgui.Create("DTextEntry", parent)
    entry:SetPos(455, y)
    entry:SetSize(250, 28)
    entry:SetText(item.value or "")
    entry:SetUpdateOnType(false)

    local apply = vgui.Create("DButton", parent)
    apply:SetPos(715, y)
    apply:SetSize(85, 28)
    apply:SetText("Apply")
    apply.DoClick = function()
        SendEditorValue(item, entry:GetValue())
    end

    entry.OnEnter = function()
        SendEditorValue(item, entry:GetValue())
    end

    return 34
end

local function BuildSettingsPanel(parent, items)
    local scroll = vgui.Create("DScrollPanel", parent)
    scroll:Dock(FILL)
    scroll:DockMargin(8, 8, 8, 8)

    local canvas = scroll:GetCanvas()
    local y = 8
    for _, item in ipairs(items or {}) do
        y = y + AddSettingRow(canvas, item, y)
    end
    canvas:SetTall(y + 8)
end

local function OpenGameEditor(data)
    EDITOR_DATA = data
    if IsValid(GAME_EDITOR_FRAME) then GAME_EDITOR_FRAME:Remove() end

    local frame = vgui.Create("DFrame")
    GAME_EDITOR_FRAME = frame
    frame:SetSize(900, 760)
    frame:Center()
    frame:SetTitle("Library of the Banished — Game Editor")
    frame:MakePopup()

    local sheet = vgui.Create("DPropertySheet", frame)
    sheet:Dock(FILL)
    sheet:DockMargin(8, 8, 8, 8)

    local configPanel = vgui.Create("DPanel", sheet)
    configPanel.Paint = function() end
    BuildSettingsPanel(configPanel, data.config or {})
    sheet:AddSheet("Game Config", configPanel, "icon16/cog.png")

    local autogenPanel = vgui.Create("DPanel", sheet)
    autogenPanel.Paint = function() end

    local info = vgui.Create("DLabel", autogenPanel)
    info:Dock(TOP)
    info:DockMargin(12, 12, 12, 4)
    info:SetTall(28)
    info:SetText("Current mode: " .. tostring(data.mode) .. "  |  Available lanes: 1-" .. tostring(data.maxLines))

    local countLabel = vgui.Create("DLabel", autogenPanel)
    countLabel:Dock(TOP)
    countLabel:DockMargin(12, 4, 12, 4)
    countLabel:SetTall(22)
    countLabel:SetText("Number of lanes")

    local countCombo = vgui.Create("DComboBox", autogenPanel)
    countCombo:Dock(TOP)
    countCombo:DockMargin(12, 0, 12, 8)
    countCombo:SetTall(30)
    local selectedCount = tonumber(data.defaultLines) or 3
    for i = 1, tonumber(data.maxLines) or 3 do
        countCombo:AddChoice(tostring(i), i, i == selectedCount)
    end
    countCombo.OnSelect = function(_, _, value)
        selectedCount = tonumber(value) or selectedCount
    end

    local generate = vgui.Create("DButton", autogenPanel)
    generate:Dock(TOP)
    generate:DockMargin(12, 4, 12, 12)
    generate:SetTall(38)
    generate:SetText("Generate map nodes (overwrite current preset)")
    generate.DoClick = function()
        local selected = selectedCount
        Derma_Query(
            "This will overwrite the current map spawn preset and replace its generated nodes. Continue?",
            "Confirm map autogeneration",
            "Generate",
            function()
                net.Start("BookDota_GameEditor_Generate")
                    net.WriteUInt(selected, 4)
                net.SendToServer()
            end,
            "Cancel"
        )
    end

    local autogenLabel = vgui.Create("DLabel", autogenPanel)
    autogenLabel:Dock(TOP)
    autogenLabel:DockMargin(12, 8, 12, 4)
    autogenLabel:SetTall(24)
    autogenLabel:SetText("Autogen settings — changes are saved immediately:")

    local settingsPanel = vgui.Create("DPanel", autogenPanel)
    settingsPanel:Dock(FILL)
    settingsPanel:DockMargin(4, 4, 4, 4)
    settingsPanel.Paint = function() end
    BuildSettingsPanel(settingsPanel, data.autogen or {})
    sheet:AddSheet("Autogen", autogenPanel, "icon16/map.png")
end

net.Receive("BookDota_OpenGameEditor", function()
    net.Start("BookDota_GameEditor_Request")
    net.SendToServer()
end)

net.Receive("BookDota_GameEditor_Data", function()
    OpenGameEditor(net.ReadTable() or {})
end)


net.Receive("BookDota_GameConfigSync", function()
    local config = net.ReadTable()
    if istable(config) then
        BOOK_DOTA = BOOK_DOTA or {}
        BOOK_DOTA.CONFIG = config
    end
end)
