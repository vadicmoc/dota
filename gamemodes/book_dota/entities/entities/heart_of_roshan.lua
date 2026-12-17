AddCSLuaFile()



ENT.Type = "anim"
ENT.Base        = "ent_book_sck_base"
ENT.PrintName = "Aegis of the Immortal"
ENT.Author    = "Vadicmoc"
ENT.Category  = "Library of the Banished"
ENT.Spawnable = false

ENT.Model = "models/props_junk/watermelon01.mdl"
ENT.WElements = {

	["element_name"] = { type = "Model", model = "models/props_phx/gears/bevel9.mdl", bone = "static_prop", rel = "", pos = Vector(-1.721, 2.095, -4.897), angle = Angle(-27.17, 29.434, 0), size = Vector(1.5, 1.5, 1.5), color = Color(255, 0, 0, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "models/props_foliage/tree_deciduous_01a_trunk", skin = 0, bodygroup = {} },
	["element_name+"] = { type = "Model", model = "models/props_phx/gears/bevel9.mdl", bone = "static_prop", rel = "", pos = Vector(2.224, -1.227, 3.349), angle = Angle(147.17, 38.491, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = true, nocull = false, material = "models/props_combine/tprings_globe", skin = 0, bodygroup = {} },
	["element_name++"] = { type = "Model", model = "models/Gibs/HGIBS.mdl", bone = "static_prop", rel = "", pos = Vector(2.02, 0.198, 1.673), angle = Angle(27.17, 29.434, 0), size = Vector(1, 1, 1), color = Color(255, 255, 255, 255), surpresslightning = false, bonemerge = false, highrender = false, nocull = false, material = "", skin = 0, bodygroup = {} }
}
ENT.WElementsJiggle = {
    ["Base"] = true,
}


function ENT:Initialize()
    self:SetModel(self.Model)
    self:PhysicsInit(SOLID_VPHYSICS)
    self:SetMoveType(MOVETYPE_VPHYSICS)
    self:SetSolid(SOLID_VPHYSICS)
 --   self:SetUseType(SIMPLE_USE)
	self:SetMaterial("Models/effects/vol_light001")
        self:SetColor(Color(255, 255, 255, 255))
        self:SetRenderMode(1)
    local phys = self:GetPhysicsObject()
    if IsValid(phys) then
        phys:Wake()
    end

    self._taken = false
end

function ENT:Use(activator)
    if self._taken then return end
    if not IsValid(activator) or not activator:IsPlayer() then return end
    if not activator:Alive() then return end

    -- Уже есть сердце — не даём второе
    if activator:GetNWBool("HasRoshanHeart", false) then
        activator:ChatPrint("[Roshan] You already carry a Heart of Roshan.")
        return
    end

    self._taken = false
    self._heartAnnounced = false
    activator:SetNWBool("HasRoshanHeart", true)
    activator:ChatPrint("[Roshan] You received Aegis of the Immortal!")
    activator:EmitSound("dota/ui_hero_picked.ogg", 75, 100)

    self:Remove()
end