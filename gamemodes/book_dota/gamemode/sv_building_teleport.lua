BOOK_DOTA = BOOK_DOTA or {}

util.AddNetworkString("BookDota_BuildingTP_OpenMenu")   -- используется в ent_book_sck_base
util.AddNetworkString("BookDota_BuildingTP_Request")

net.Receive("BookDota_BuildingTP_Request", function(_, ply)
    if not IsValid(ply) then return end

    local targetIdx = net.ReadUInt(16)
    local targetEnt = Entity(targetIdx)
    if not IsValid(targetEnt) then
        ply:ChatPrint("Target building not found.")
        return
    end
    if not targetEnt.GetTeamId then return end
    if targetEnt:GetTeamId() ~= ply:Team() then
        ply:ChatPrint("This building is not friendly.")
        return
    end

    if not BOOK_DOTA.StartTeleportTo then return end

    local ok = BOOK_DOTA:StartTeleportTo(ply, targetEnt)
    if not ok then
        ply:ChatPrint("Teleport not available.")
    end
end)

function BOOK_DOTA:BuildTeleportMenuPayload(ply)
    if not IsValid(ply) then return {} end
    local myTeam = ply:Team()
    if myTeam ~= 2 and myTeam ~= 3 then return {} end

    local rows = {}
    for _, class in ipairs({ "thaum_tower", "thaum_fountain", "thaum_avanpost" }) do
        for _, ent in ipairs(ents.FindByClass(class)) do
            if not IsValid(ent) then continue end
            if not ent.GetTeamId then continue end
            if ent:GetTeamId() ~= myTeam then continue end
            if ent.Health and ent:Health() <= 0 then continue end
            -- не показываем ту, у которой игрок стоит вплотную (по желанию)
            -- if ent:GetPos():DistToSqr(ply:GetPos()) < 200 * 200 then continue end

            local pos = ent:GetPos()
            rows[#rows + 1] = {
                idx   = ent:EntIndex(),
                class = class,
                label = ent:GetNWString("BookDota_Label", class),
                pos   = { pos.x, pos.y, pos.z },
            }
        end
    end
    return rows
end