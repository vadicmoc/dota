BOOK_DOTA = BOOK_DOTA or {}

net.Receive("BookDota_RoshanEvent", function()
    local eventType = net.ReadString()
    
    if eventType == "died" then
        chat.AddText(
            Color(255, 50, 50), "Roshan has been slain! ",
            Color(200, 200, 200), "Aegis of the Immortal has dropped."
        )
    elseif eventType == "heart" then
        local name = net.ReadString()
        chat.AddText(
            Color(255, 220, 120), name, 
            Color(200, 200, 200), " has picked up ", 
            Color(255, 50, 50), "Aegis of the Immortal!"
        )
    end
end)

net.Receive("BookDota_RoshanRebirthFX", function()
    local ply = net.ReadEntity()
    if not IsValid(ply) then return end

    local duration = 2.0
    local emitter = ParticleEmitter(ply:GetPos())
    if not emitter then return end

    local light = DynamicLight(ply:EntIndex())
    if light then
        light.pos        = ply:WorldSpaceCenter()
        light.r          = 255
        light.g          = 100
        light.b          = 0
        light.brightness = 5
        light.Decay      = 500
        light.Size       = 300
        light.DieTime    = CurTime() + duration
    end

    local timerName = "BookDota_RebirthFX_" .. ply:EntIndex()

    timer.Create(timerName, 0.05, math.floor(duration / 0.05), function()
        -- Защита: если игрок пропал или эмиттер уже закрыт
        if not IsValid(ply) then
            timer.Remove(timerName)
            return
        end

        if not emitter then
            timer.Remove(timerName)
            return
        end

        local pos = ply:WorldSpaceCenter()

        for i = 1, 3 do
            local offset = Vector(
                math.Rand(-20, 20),
                math.Rand(-20, 20),
                math.Rand(-10, 30)
            )
            local p = emitter:Add("particle/fire", pos + offset)
            if p then
                p:SetVelocity(Vector(math.Rand(-50, 50), math.Rand(-50, 50), math.Rand(80, 200)))
                p:SetLifeTime(0)
                p:SetDieTime(math.Rand(0.5, 1.0))
                p:SetStartAlpha(255)
                p:SetEndAlpha(0)
                p:SetStartSize(math.Rand(8, 16))
                p:SetEndSize(1)
                p:SetColor(255, math.Rand(100, 200), 0)
                p:SetLighting(false)
                p:SetAirResistance(50)
                p:SetGravity(Vector(0, 0, -100))
            end
        end

        for i = 1, 2 do
            local p = emitter:Add("effects/spark", pos + VectorRand() * 25)
            if p then
                p:SetVelocity(VectorRand() * 80 + Vector(0, 0, 100))
                p:SetLifeTime(0)
                p:SetDieTime(math.Rand(0.3, 0.8))
                p:SetStartAlpha(255)
                p:SetEndAlpha(0)
                p:SetStartSize(math.Rand(4, 8))
                p:SetEndSize(0)
                p:SetColor(255, 200, 50)
                p:SetLighting(false)
            end
        end
    end)

    -- Закрываем эмиттер ПОСЛЕ завершения всех тиков
    timer.Simple(duration + 0.1, function()
        if emitter then
            emitter:Finish()
            emitter = nil
        end
    end)
end)