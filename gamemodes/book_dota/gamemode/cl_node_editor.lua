local NODE_EDITOR_FRAME

local function AddNodeField(parent, y, field)
    local label = vgui.Create("DLabel", parent)
    label:SetPos(12, y + 5)
    label:SetSize(190, 24)
    label:SetText(field.label or field.key)

    local entry = vgui.Create("DTextEntry", parent)
    entry:SetPos(210, y)
    entry:SetSize(300, 28)
    entry:SetText(tostring(field.value or ""))
    entry:SetUpdateOnType(false)
    return entry
end

net.Receive("BookDota_NodeEditor_Open", function()
    local ent = net.ReadEntity()
    local snapshot = net.ReadTable()
    if not IsValid(ent) or not istable(snapshot) then return end

    if IsValid(NODE_EDITOR_FRAME) then NODE_EDITOR_FRAME:Remove() end

    local frame = vgui.Create("DFrame")
    NODE_EDITOR_FRAME = frame
    frame:SetSize(560, math.min(760, 150 + #snapshot.fields * 38))
    frame:Center()
    frame:SetTitle("Node Editor — " .. tostring(snapshot.class) .. " #" .. tostring(snapshot.index))
    frame:MakePopup()

    local scroll = vgui.Create("DScrollPanel", frame)
    scroll:Dock(FILL)
    scroll:DockMargin(8, 8, 8, 58)

    local values = {}
    local y = 8
    for _, field in ipairs(snapshot.fields or {}) do
        local entry = AddNodeField(scroll, y, field)
        values[field.key] = entry
        y = y + 36
    end
    scroll:GetCanvas():SetTall(y + 8)

    local save = vgui.Create("DButton", frame)
    save:Dock(BOTTOM)
    save:DockMargin(8, 4, 8, 8)
    save:SetTall(38)
    save:SetText("Apply changes and save map nodes")
    save.DoClick = function()
        local result = {}
        for key, entry in pairs(values) do
            result[key] = entry:GetValue()
        end
        net.Start("BookDota_NodeEditor_Save")
            net.WriteEntity(ent)
            net.WriteTable(result)
        net.SendToServer()
        frame:Close()
    end
end)
