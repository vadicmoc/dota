BOOK_DOTA = BOOK_DOTA or {}

net.Receive("BookDota_FountainAlert", function()
    local msg = net.ReadString()
    if not msg or msg == "" then return end

    notification.AddLegacy(msg, NOTIFY_ERROR, 5)
    surface.PlaySound("dota/ui_tower_callout.ogg")
end)