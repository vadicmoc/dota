AddCSLuaFile()

ENT.Type        = "anim"
ENT.Base        = "base_gmodentity"
ENT.PrintName   = "SCK Entity Base"
ENT.Spawnable   = false
ENT.AdminOnly   = false
ENT.Model       = "models/props_junk/wood_crate001a.mdl"

ENT.WElements = {}

ENT.WElementsJiggle = {}

ENT.ModelScale       = 1
ENT.ModelBoneScale   = Vector(1, 1, 1)
ENT.RenderGroup      = RENDERGROUP_BOTH

if SERVER then

    function ENT:Initialize()
        self:SetModel(self.Model)
        self:PhysicsInit(SOLID_VPHYSICS)
        self:SetSolid(SOLID_VPHYSICS)
        self:SetMoveType(MOVETYPE_VPHYSICS)
        self:SetUseType(SIMPLE_USE)

        local phys = self:GetPhysicsObject()
        if IsValid(phys) then
            phys:Wake()
        end

        if self.ModelBoneScale then
            self:ManipulateBoneScale(0, self.ModelBoneScale)
        end

        self:PostInit()
    end

    function ENT:PostInit() end
    function ENT:ThinkExtend() end

    function ENT:Think()
        self:ThinkExtend()
        self:NextThink(CurTime())
        return true
    end
end


if CLIENT then

    ENT.SCKInitialized = false
    ENT.wRenderOrder   = nil
    ENT.Seed           = math.Rand(0, 10)
    ENT.JiggleDelta    = 0
    -- =========================================================
    -- КУЛЛИНГ
    -- =========================================================
    -- Максимальная дистанция отрисовки. Если игрок дальше —
    -- сущность не рисуется вообще (только DrawModel, если нужно).
    local MAX_RENDER_DIST_SQR = 3000 * 3000
    -- Минимальная дистанция, при которой ещё рисуем без
    -- проверки видимости (вблизи точно видно)
    local NEAR_DIST_SQR       = 512 * 512

    function ENT:Initialize()
        if self.WElements then
            local original = table.FullCopy(self.WElements)
            self.WElements         = table.FullCopy(original)
            self.WElementsOriginal = table.FullCopy(original)

            for _, v in pairs(self.WElementsOriginal) do
                if v.color and not IsColor(v.color) then
                    v.color = Color(v.color.r, v.color.g, v.color.b, v.color.a)
                end
            end
            for _, v in pairs(self.WElements) do
                if v.color and not IsColor(v.color) then
                    v.color = Color(v.color.r, v.color.g, v.color.b, v.color.a)
                end
            end
        end

        local size = 200
        self:SetRenderBounds(Vector(-size, -size, -size), Vector(size, size, size))

        self.Seed = math.Rand(0, 10)

        self:PostInit()
        self:EnsureSCKModels()
    end

    function ENT:PostInit() end
    function ENT:PostOnRemove() end


    function ENT:SCKModelsAreValid()
        if not self.WElements then return true end
        for _, v in pairs(self.WElements) do
            if v.type == "Model" and v.model and v.model ~= "" and not IsValid(v.modelEnt) then
                return false
            end
        end
        return true
    end

    function ENT:EnsureSCKModels()
        -- Быстрый выход: если уже инициализировано, и в прошлый
        -- раз всё было валидно — не проверяем заново. Полная
        -- валидация только раз в 2 секунды (или при NotifyShouldTransmit).
        if self.SCKInitialized then
            return true
        end

        self.SCKInitialized = false
        self.wRenderOrder   = nil

        if not self.WElements or table.IsEmpty(self.WElements) then
            self.SCKInitialized = true
            return true
        end

        self:CreateSCKModels(self.WElements)

        for _, v in pairs(self.WElements) do
            if v.type == "Model" and v.model and v.model ~= "" and IsValid(v.modelEnt) then
                self.SCKInitialized = true
                return true
            end
        end

        return false
    end
    function ENT:CreateSCKModels(tab)
        if not tab then return end

        for _, v in pairs(tab) do
            if v.type == "Model"
                and v.model and v.model ~= ""
                and (not IsValid(v.modelEnt) or v.createdModel ~= v.model)
                and string.find(v.model, ".mdl")
                and file.Exists(v.model, "GAME")
            then
                v.modelEnt = ClientsideModel(v.model, RENDERGROUP_TRANSLUCENT)
                if IsValid(v.modelEnt) then
                    v.modelEnt:SetPos(self:GetPos())
                    v.modelEnt:SetAngles(self:GetAngles())
                    v.modelEnt:SetParent(self)
                    v.modelEnt:SetNoDraw(true)
                    v.createdModel = v.model
                else
                    v.modelEnt = nil
                end

            elseif v.type == "Sprite"
                and v.sprite and v.sprite ~= ""
                and (not v.spriteMaterial or v.createdSprite ~= v.sprite)
                and file.Exists("materials/" .. v.sprite .. ".vmt", "GAME")
            then
                local name   = v.sprite .. "-"
                local params = { ["$basetexture"] = v.sprite }
                local tocheck = { "nocull", "additive", "vertexalpha", "vertexcolor", "ignorez" }

                for _, key in ipairs(tocheck) do
                    if v[key] then
                        params["$" .. key] = 1
                        name = name .. "1"
                    else
                        name = name .. "0"
                    end
                end

                v.createdSprite  = v.sprite
                v.spriteMaterial = CreateMaterial(name, "UnlitGeneric", params)
            end
        end
    end


    function ENT:GetBoneOrientation(basetab, tab, ent, bone_override)
        local bone, pos, ang

        if tab.rel and tab.rel ~= "" then
            local v = basetab[tab.rel]
            if not v then return end

            pos, ang = self:GetBoneOrientation(basetab, v, ent)
            if not pos then return end

            pos = pos + ang:Forward() * v.pos.x + ang:Right() * v.pos.y + ang:Up() * v.pos.z
            ang:RotateAroundAxis(ang:Up(),    v.angle.y)
            ang:RotateAroundAxis(ang:Right(), v.angle.p)
            ang:RotateAroundAxis(ang:Forward(), v.angle.r)
        else
            bone = ent:LookupBone(bone_override or tab.bone)
            if not bone then return end

            pos, ang = Vector(0, 0, 0), Angle(0, 0, 0)
            local m = ent:GetBoneMatrix(bone)
            if m then
                pos, ang = m:GetTranslation(), m:GetAngles()
            end
        end

        return pos, ang
    end


    function ENT:BuildSCKRenderOrder()
        self.wRenderOrder = {}

        for _, v in pairs(self.WElements) do
            if v.type == "Model" then
                v.clipplanes = nil
                v.clipcount  = nil
            end
        end

        for k, v in pairs(self.WElements) do
            if v.type == "Model" then
                if v.highrender then
                    table.insert(self.wRenderOrder, k)
                else
                    table.insert(self.wRenderOrder, 1, k)
                end
            elseif v.type == "Sprite" or v.type == "Quad" then
                table.insert(self.wRenderOrder, k)
            elseif v.type == "ClipPlane" then
                if not v.rel or v.rel == "" then continue end

                if self.WElements[v.rel] and self.WElements[v.rel].type == "Model" then
                    self.WElements[v.rel].clipplanes = self.WElements[v.rel].clipplanes or {}
                    self.WElements[v.rel].clipcount  = self.WElements[v.rel].clipcount  or 0

                    table.insert(self.WElements[v.rel].clipplanes, k)
                    self.WElements[v.rel].clipcount = self.WElements[v.rel].clipcount + 1

                    table.insert(self.wRenderOrder, k)
                end
            end
        end
    end


    function ENT:SCKWorldModel()
        if not self.WElements then return end
        if not self.wRenderOrder then self:BuildSCKRenderOrder() end

               for _, name in ipairs(self.wRenderOrder) do
            local v = self.WElements[name]
            if not v then self.wRenderOrder = nil break end
            if v.hide then continue end

            -- Пропускаем sprite/quad без валидного материала — нечего рисовать
            if v.type == "Sprite" and not v.spriteMaterial then continue end
            if v.type == "Quad" and not v.draw_func then continue end

            local pos, ang
            if v.bone then
                pos, ang = self:GetBoneOrientation(self.WElements, v, self)
            else
                pos, ang = self:GetBoneOrientation(self.WElements, v, self, "ValveBiped.Bip01_R_Hand")
            end

            if not pos then continue end

            local model  = v.modelEnt
            local sprite = v.spriteMaterial

            if v.type == "Model" and IsValid(model) then

                model:SetPos(pos + ang:Forward() * v.pos.x + ang:Right() * v.pos.y + ang:Up() * v.pos.z)
                ang:RotateAroundAxis(ang:Up(),      v.angle.y)
                ang:RotateAroundAxis(ang:Right(),   v.angle.p)
                ang:RotateAroundAxis(ang:Forward(), v.angle.r)

                model:SetAngles(ang)

                local matrix = Matrix()
                matrix:Scale(v.size)
                model:EnableMatrix("RenderMultiply", matrix)

                if v.bonemerge then
                    if not model:IsEffectActive(EF_BONEMERGE) then
                        model:SetParent(self)
                        model:AddEffects(EF_BONEMERGE)
                    end
                else
                    if model:IsEffectActive(EF_BONEMERGE) then
                        model:SetParent(self)
                        model:RemoveEffects(EF_BONEMERGE)
                    end
                end

                if v.material == "" then
                    model:SetMaterial("")
                elseif model:GetMaterial() ~= v.material then
                    model:SetMaterial(v.material)
                end

                if v.skin and v.skin ~= model:GetSkin() then
                    model:SetSkin(v.skin)
                end

                if v.bodygroup then
                    for k, val in pairs(v.bodygroup) do
                        if model:GetBodygroup(k) ~= val then
                            model:SetBodygroup(k, val)
                        end
                    end
                end

                if v.surpresslightning then
                    render.SuppressEngineLighting(true)
                end

                render.SetColorModulation(v.color.r / 255, v.color.g / 255, v.color.b / 255)
                render.SetBlend(v.color.a / 255)

                local real_clip_count = 0

                if v.clipplanes and v.clipcount then
                    render.EnableClipping(true)

                    for i = 1, math.min(v.clipcount, 2) do
                        local plane = v.clipplanes[i]

                        if plane and self.WElements[plane] then
                            local clip_data = self.WElements[plane]

                            local clip_ang = ang * 1
                            local clip_pos = model:GetPos()
                                + clip_ang:Forward() * clip_data.pos.x
                                + clip_ang:Right()   * clip_data.pos.y
                                + clip_ang:Up()      * clip_data.pos.z

                            clip_ang:RotateAroundAxis(clip_ang:Up(),      clip_data.angle.y)
                            clip_ang:RotateAroundAxis(clip_ang:Right(),   clip_data.angle.p)
                            clip_ang:RotateAroundAxis(clip_ang:Forward(), clip_data.angle.r)

                            render.PushCustomClipPlane(clip_ang:Up(), clip_ang:Up():Dot(clip_pos))
                            real_clip_count = real_clip_count + 1
                        end
                    end
                end

                model:DrawModel()

                if real_clip_count > 0 and v.nocull then
                    render.CullMode(MATERIAL_CULLMODE_CW)
                    model:DrawModel()
                    render.CullMode(MATERIAL_CULLMODE_CCW)
                end

                if real_clip_count > 0 then
                    for _ = 1, real_clip_count do
                        render.PopCustomClipPlane()
                    end
                    render.EnableClipping(false)
                end

                render.SetBlend(1)
                render.SetColorModulation(1, 1, 1)

                if v.surpresslightning then
                    render.SuppressEngineLighting(false)
                end

            elseif v.type == "Sprite" and sprite then
                local drawpos = pos + ang:Forward() * v.pos.x + ang:Right() * v.pos.y + ang:Up() * v.pos.z
                render.SetMaterial(sprite)
                render.DrawSprite(drawpos, v.size.x, v.size.y, v.color)

            elseif v.type == "Quad" and v.draw_func then
                local drawpos = pos + ang:Forward() * v.pos.x + ang:Right() * v.pos.y + ang:Up() * v.pos.z
                ang:RotateAroundAxis(ang:Up(),      v.angle.y)
                ang:RotateAroundAxis(ang:Right(),   v.angle.p)
                ang:RotateAroundAxis(ang:Forward(), v.angle.r)

                cam.Start3D2D(drawpos, ang, v.size)
                    v.draw_func(self)
                cam.End3D2D()
            end
        end
    end


   function ENT:PreDrawWorldModel(alpha)
    if not self.WElementsOriginal then
        -- На случай, если Initialize не отработал — восстанавливаем копию
        if self.WElements then
            self.WElementsOriginal = table.FullCopy(self.WElements)
            for _, v in pairs(self.WElementsOriginal) do
                if v.color and not IsColor(v.color) then
                    v.color = Color(v.color.r, v.color.g, v.color.b, v.color.a)
                end
            end
        else
            return
        end
    end

    for k, v in pairs(self.WElements) do
        if v.color and self.WElementsOriginal[k] and self.WElementsOriginal[k].color then
            v.color.a = self.WElementsOriginal[k].color.a * (alpha or 1)
        end
    end
end

    function ENT:GetJiggleDelta()
        local t = CurTime() + self.Seed
        local p = math.abs(math.sin(t)) ^ 2
        self.JiggleDelta = math.Approach(self.JiggleDelta or 0, p, FrameTime() * 2)
        return 0.95 + self.JiggleDelta * 0.05
    end

    function ENT:WElementsDoJiggle()
    if not self.WElementsOriginal then return end

    local delta = self:GetJiggleDelta()
    for name in pairs(self.WElementsJiggle) do
        if self.WElements[name]
            and self.WElements[name].size
            and self.WElementsOriginal[name]
            and self.WElementsOriginal[name].size
        then
            self.WElements[name].size = self.WElementsOriginal[name].size * delta
        end
    end
end


    function ENT:Draw()
        self:DrawModel()
    end

    function ENT:DrawTranslucent()
        local lp = LocalPlayer()
        if not IsValid(lp) then
            self:DrawTranslucentRaw()
            return
        end

        -- =========================================================
        -- 1. Дистанционный куллинг
        -- =========================================================
        local myPos = lp:GetPos()
        local myPosSqr = self:GetPos():DistToSqr(myPos)
        if myPosSqr > MAX_RENDER_DIST_SQR then
            return
        end

        -- =========================================================
        -- 2. Куллинг по экрану
        --    (дешёвая проверка: снаружи фрустума не рисуем)
        -- =========================================================
        if myPosSqr > NEAR_DIST_SQR then
            local center = self:WorldSpaceCenter()
            local scr = center:ToScreen()
            if not scr.visible then
                return
            end
        end

        self:DrawTranslucentRaw()
    end
       -- Тяжёлая отрисовка, вызывается только если прошли куллинг
    function ENT:DrawTranslucentRaw()
        if not self:EnsureSCKModels() then return end

        self:PreDrawWorldModel(1)

        -- Jiggle только если есть что анимировать
        if next(self.WElementsJiggle) ~= nil then
            self:WElementsDoJiggle()
        end

        self:DrawSCKWorldModel()
    end
   function ENT:DrawSCKWorldModel()
        self:SetupBones()
        self:SCKWorldModel()
    end


    function ENT:RemoveSCKModels()
        if not self.WElements then return end
        for _, v in pairs(self.WElements) do
            if IsValid(v.modelEnt) then
                v.modelEnt:Remove()
                v.modelEnt = nil
            end
        end
    end

    function ENT:OnRemove()
        self:RemoveSCKModels()
        self:PostOnRemove()
    end


    hook.Add("NotifyShouldTransmit", "SCKEntityEnsureModels", function(ent, should)
        if not should or not ent.EnsureSCKModels then return end
        ent.SCKInitialized = false
        ent.wRenderOrder   = nil
        ent:EnsureSCKModels()
    end)
end