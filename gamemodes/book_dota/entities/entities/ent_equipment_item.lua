AddCSLuaFile()

ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Equipment Item"
ENT.Category = "Equipment"
ENT.Spawnable = false
ENT.AdminOnly = false

function ENT:SetupDataTables()
    self:NetworkVar("String", 0, "EquipClass")
end

function ENT:UpdateFromDefinition()
    local class = self:GetEquipClass()
    local def = EQUIPMENT and EQUIPMENT.Definitions[class]
    if not def then return end
    if def.model then self:SetModel(def.model) end
    self.PrintName = def.name or class
end

function ENT:Initialize()
    self:SetModel("models/props_junk/cardboard_box004a.mdl")
    self:PhysicsInit(SOLID_VPHYSICS)
    self:SetMoveType(MOVETYPE_VPHYSICS)
    self:SetSolid(SOLID_VPHYSICS)
 --   self:SetUseType(SIMPLE_USE)
    local phys = self:GetPhysicsObject()
    if IsValid(phys) then phys:Wake() end
    self:UpdateFromDefinition()
end

function ENT:Use(activator, caller)
    if not IsValid(activator) or not activator:IsPlayer() then return end
    local class = self:GetEquipClass()
    if not class or class == "" then return end
    if not EQUIPMENT then return end

    local ok = EQUIPMENT.GiveItem(activator, class)
    if ok then
        local def = EQUIPMENT.Definitions[class]
        activator:ChatPrint("[Equip] Picked up: " .. (def and def.name or class))
        activator:EmitSound("items/itempickup.wav", 75, 100)
        self:Remove()
    end
end

function ENT:Draw()
    self:DrawModel()
    -- Название над предметом
    local pos = self:GetPos() + Vector(0, 0, 24)
    local scr = pos:ToScreen()
    if scr.visible then
        local class = self:GetEquipClass()
        local def = EQUIPMENT and EQUIPMENT.Definitions[class]
        local name = def and def.name or class
        draw.SimpleTextOutlined(
            name, "DermaLarge",
            scr.x, scr.y, Color(255, 220, 120),
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER,
            1, Color(0, 0, 0, 255)
        )
    end
end