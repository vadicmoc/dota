BOOK_DOTA = BOOK_DOTA or {}

-- =========================================================
-- ТЕМА (в стиле Round Summary)
-- =========================================================
local THEME = {
    shadow      = Color(0, 0, 0, 180),
    frameOuter  = Color(45, 50, 55, 255),
    frameInner  = Color(12, 14, 16, 245),
    cornerTop   = Color(110, 120, 130, 220),
    cornerBot   = Color(30, 35, 40, 255),
    cornerSide  = Color(70, 78, 86, 230),
    value       = Color(235, 235, 235, 255),
    title       = Color(255, 220, 120, 255),
    dim         = Color(150, 150, 160, 220),
    gold        = Color(255, 220, 120, 255),
    panel       = Color(18, 22, 26, 240),
    panelAlt    = Color(28, 32, 38, 240),
    catSel      = Color(70, 90, 110, 245),
    catHover    = Color(45, 55, 70, 235),
    catIdle     = Color(22, 28, 35, 220),
    red         = Color(200, 40, 40),
    green       = Color(60, 200, 80),
    key         = Color(180, 255, 200),
    purple      = Color(200, 100, 255),
    blue        = Color(120, 200, 255),
}

surface.CreateFont("BookDota_Info_Title", { font = "Segoe UI", size = 26, weight = 900, antialias = true })
surface.CreateFont("BookDota_Info_Head",  { font = "Segoe UI", size = 18, weight = 800, antialias = true })
surface.CreateFont("BookDota_Info_Body",  { font = "Segoe UI", size = 15, weight = 600, antialias = true })
surface.CreateFont("BookDota_Info_Small", { font = "Segoe UI", size = 13, weight = 700, antialias = true })
surface.CreateFont("BookDota_Info_Cat",   { font = "Segoe UI", size = 15, weight = 900, antialias = true })

local infoFrame = nil

local function DrawPanelFrame(x, y, w, h)
    draw.RoundedBox(3, x - 3, y - 3, w + 6, h + 6, THEME.shadow)
    draw.RoundedBox(2, x - 1, y - 1, w + 2, h + 2, THEME.frameOuter)
    draw.RoundedBox(1, x + 2, y + 2, w - 4, h - 4, THEME.frameInner)
    surface.SetDrawColor(THEME.cornerTop)
    surface.DrawRect(x, y, w, 1)
    surface.SetDrawColor(THEME.cornerBot)
    surface.DrawRect(x, y + h - 1, w, 1)
    surface.SetDrawColor(THEME.cornerSide)
    surface.DrawRect(x - 5, y + 4, 3, h - 8)
    surface.DrawRect(x + w + 2, y + 4, 3, h - 8)
end

local function GetPhaseText()
    local S = BOOK_DOTA.State or {}
    local phase = S.phase or "waiting"
    if phase == "waiting" then return "Waiting for players", THEME.dim
    elseif phase == "prep" then
        local left = math.max(0, (S.phaseEnd or 0) - CurTime())
        return string.format("Preparation — %.0fs left", left), Color(120, 200, 255)
    elseif phase == "battle" then
        if BOOK_DOTA.GAME_MODE == 4 then
            return "Defense — survive the waves", Color(255, 150, 150)
        end
        local left = math.max(0, (S.phaseEnd or 0) - CurTime())
        return string.format("Battle — %02d:%02d", math.floor(left/60), math.floor(left%60)), Color(255, 150, 150)
    elseif phase == "ended" then
        return "Match ended", Color(200, 160, 255)
    end
    return phase, THEME.value
end

-- =========================================================
-- ОБЩИЕ ХЕЛПЕРЫ
-- =========================================================
local function AddLine(parent, text, font, col, extraH)
    local lbl = vgui.Create("DLabel", parent)
    lbl:SetFont(font or "BookDota_Info_Body")
    lbl:SetTextColor(col or THEME.value)
    lbl:SetText(text)
    lbl:SetWrap(true)
    lbl:SetAutoStretchVertical(true)
    lbl:Dock(TOP)
    lbl:DockMargin(0, 0, 0, extraH or 6)
    return lbl
end

local function AddSeparator(parent)
    local sep = vgui.Create("DPanel", parent)
    sep:SetTall(1)
    sep:Dock(TOP)
    sep:DockMargin(0, 4, 0, 8)
    sep.Paint = function(_, w, _)
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawRect(0, 0, w, 1)
    end
end

-- =========================================================
-- КАТЕГОРИИ
-- =========================================================
local function BuildOverview(parent)
    local S = BOOK_DOTA.State or {}
    local cfg = BOOK_DOTA.CONFIG or {}

    AddLine(parent, "Overview", "BookDota_Info_Head", THEME.title, 8)
    AddSeparator(parent)

    local phaseText, phaseCol = GetPhaseText()
    AddLine(parent, "Phase: " .. phaseText, nil, phaseCol, 6)
    AddLine(parent, "Round: " .. (S.roundNumber or 1) .. " / " .. (cfg.ROUNDS_PER_MAP or 3))
    AddLine(parent, "Mode: " .. (BOOK_DOTA.GAME_MODES and BOOK_DOTA.GAME_MODES[BOOK_DOTA.GAME_MODE or 1].name or "Default"), nil, THEME.gold)

    local a = (S.teamKills and S.teamKills[cfg.TEAM_ATTACKER]) or 0
    local d = (S.teamKills and S.teamKills[cfg.TEAM_DEFENDER]) or 0
    AddLine(parent, "Score:  DIRE " .. a .. "  —  " .. d .. "  RADIANT", "BookDota_Info_Head", THEME.value, 6)

    if BOOK_DOTA.GAME_MODE == 4 then
        AddLine(parent, "Objective: defend your fountain against endless Dire waves.")
        AddLine(parent, "Run duration: until your fountain is destroyed.")
    else
        AddLine(parent, "Kills to win: " .. (cfg.KILLS_TO_WIN or 75))
        AddLine(parent, "Match time: " .. math.floor((cfg.MATCH_TIME or 900) / 60) .. " min")
    end
    AddLine(parent, "Respawn time: " .. (cfg.RESPAWN_TIME or 10) .. "s")

    AddSeparator(parent)
    AddLine(parent, "Your Status", "BookDota_Info_Head", THEME.title, 8)

    local lp = LocalPlayer()
    if IsValid(lp) then
        local t = lp:Team()
        local teamName = cfg.TEAM_NAMES and cfg.TEAM_NAMES[t] or "None"
        local teamCol = t == 2 and THEME.red or t == 3 and THEME.green or THEME.dim
        AddLine(parent, "Team: " .. teamName, nil, teamCol)

        local myRole = nil
        if S.players and lp:SteamID64() then
            local pd = S.players[lp:SteamID64()]
            myRole = pd and pd.role
        end
        AddLine(parent, "Role: " .. (myRole or "not chosen"))
    end
end

local function BuildRoles(parent)
    local ROLES = BOOK_DOTA.ROLES or {}
    AddLine(parent, "Roles", "BookDota_Info_Head", THEME.title, 10)
    local order = { "carry", "mid", "support", "hardlane" }
    for _, id in ipairs(order) do
        local role = ROLES[id]
        if not role then continue end
        AddLine(parent, role.name or id, "BookDota_Info_Head", role.color or THEME.value, 2)
        AddLine(parent, role.desc or "", nil, THEME.dim, 6)
        local stats = BOOK_DOTA.ROLE_STATS and BOOK_DOTA.ROLE_STATS[id]
        if stats then
            AddLine(parent, string.format("HP %d • Armor %d/%d • Mana %d • Speed ×%.2f",
                stats.health or 0, stats.armor or 0, stats.maxArmor or 0,
                stats.manaAmmo or 0, stats.speed or 1), "BookDota_Info_Small", THEME.dim, 8)
        end
        AddSeparator(parent)
    end
end

local function BuildShop(parent)
    AddLine(parent, "Shop", "BookDota_Info_Head", THEME.title, 10)
    AddLine(parent, "Press B (Default) to open/close the shop. The shop shows only categories your role can buy, and only those allowed in the current phase.", nil, THEME.value, 10)
    AddSeparator(parent)

    AddLine(parent, "Start Shop — waiting / prep phases", "BookDota_Info_Head", THEME.title, 4)
    AddLine(parent, "•  Buy anywhere on the map. Stock up on wards, flasks, clarity.", nil, THEME.dim, 3)
    AddLine(parent, "•  Inventory limit: " .. (BOOK_DOTA.CONFIG.MAX_WEAPONS or 5) .. " weapons.", nil, THEME.dim, 6)

    AddLine(parent, "Battle Shop — battle phase", "BookDota_Info_Head", THEME.title, 4)
    AddLine(parent, "•  Consumables (Special) can be bought anywhere.", nil, THEME.dim, 3)
    AddLine(parent, "•  Artifacts / books can be bought ONLY near your fountain.", nil, THEME.dim, 6)

    AddSeparator(parent)
    AddLine(parent, "Equipment sub-shop", "BookDota_Info_Head", THEME.title, 4)
    AddLine(parent, "•  Equipment is the slot-based gear (helmet, chest, weapon, etc.).", nil, THEME.dim, 3)
    AddLine(parent, "•  In battle, equipment can also be bought ONLY near your fountain.", nil, THEME.dim, 3)
    AddLine(parent, "•  Some equipment is crafted in the Forge — see the Forge tab.", nil, THEME.dim, 6)
end

local function GetConfiguredKeyName(cvarName, fallback)
    local cv = GetConVar(cvarName)
    local code = tonumber(cv and cv:GetString() or "")
    if not code then return fallback end
    local name = input.GetKeyName(code)
    if not name or name == "" then return fallback end
    return string.upper(name)
end

local function BuildEquipment(parent)
    local inventoryKey = GetConfiguredKeyName("bookdota_bind_equip", "Q")
    AddLine(parent, "Equipment & Inventory", "BookDota_Info_Head", THEME.title, 10)
    AddLine(parent, "Press " .. inventoryKey .. " to open or close your equipment inventory. You can also use the Inventory bind in Settings to change this key.", nil, THEME.value, 10)

    AddSeparator(parent)
    AddLine(parent, "Slots", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "There are 10 slots: helmet, amulet, chest, gloves, legs, boots, weapon, off-hand, ring I, ring II.", nil, THEME.dim, 3)
    AddLine(parent, "Rings are special — they go into the first free ring slot automatically.", nil, THEME.dim, 6)

    AddLine(parent, "Rarity", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "Rough (grey) → Flawed (green) → Fine (blue) → Flawless (purple) → Perfect (orange).", nil, THEME.dim, 6)

    AddLine(parent, "Bonuses", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "Equipment gives flat HP, armor, mana, damage, speed, plus special effects (crit, bash, lifesteal, evasion, cleave, active abilities, etc.).", nil, THEME.dim, 3)
    AddLine(parent, "Multiple sources of the same effect usually take the BEST value (crit, bash, lifesteal, cleave). Evasion stacks multiplicatively.", nil, THEME.dim, 6)

    AddLine(parent, "Selling", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "•  Unequip the item first, then toggle SELL MODE in the equipment menu.", nil, THEME.dim, 3)
    AddLine(parent, "•  Normal items sell for 60% of shop price.", nil, THEME.dim, 3)
    AddLine(parent, "•  Neutral items are discarded for 0 gold.", nil, THEME.dim, 3)
    AddLine(parent, "•  Weapons (SWEPs) also sell for 60% — but the base rusty knife cannot be sold.", nil, THEME.dim, 6)

    AddSeparator(parent)
    AddLine(parent, "Neutral drops", "BookDota_Info_Head", THEME.purple, 4)
    AddLine(parent, "Killing creeps has a small chance to drop a neutral item on the ground. Pick it up by walking over it.", nil, THEME.dim, 3)
    AddLine(parent, "Neutral items cannot be bought in the shop — only found.", nil, THEME.dim, 6)
end

local function BuildGems(parent)
    AddLine(parent, "Gems & Sockets", "BookDota_Info_Head", THEME.title, 10)
    local gemsKey = GetConfiguredKeyName("bookdota_bind_gems", "I")
    AddLine(parent, "Open the gem interface with " .. gemsKey .. ". It is a separate menu from the equipment inventory. You can also type lotb_gems in the console.", nil, THEME.value, 10)

    AddSeparator(parent)
    AddLine(parent, "Gem colors & bonuses", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "RUBY — Damage: Rough +1, Flawed +2, Fine +4, Flawless +6, Perfect +8.", nil, Color(235, 95, 95), 3)
    AddLine(parent, "SAPPHIRE — Armor: Rough +4, Flawed +8, Fine +12, Flawless +16, Perfect +20.", nil, Color(115, 165, 255), 3)
    AddLine(parent, "EMERALD — Maximum HP: Rough +4, Flawed +8, Fine +12, Flawless +16, Perfect +20.", nil, Color(110, 220, 135), 3)
    AddLine(parent, "TOPAZ — Movement speed: Rough +1%, Flawed +2%, Fine +3%, Flawless +4%, Perfect +5%.", nil, Color(245, 215, 100), 3)
    AddLine(parent, "AMETHYST — Evasion: Rough 2%, Flawed 4%, Fine 6%, Flawless 8%, Perfect 10%. Max mana is unchanged: +2 / +3 / +4 / +6 / +8.", nil, Color(195, 125, 245), 3)
    AddLine(parent, "AMBER — Active item slot cooldown reduction: Rough 6%, Flawed 8%, Fine 10%, Flawless 12%, Perfect 15%. Multiple Ambers stack with diminishing returns.", nil, Color(250, 165, 85), 3)
    AddLine(parent, "CITRINE (brown) — Armor regeneration: 1 / 1.5 / 2 / 3 / 4 armor every 8s from Rough to Perfect.", nil, Color(165, 115, 80), 3)
    AddLine(parent, "PERIDOT (lime) — Health regeneration: 1 / 1.5 / 2 / 3 / 4 HP every 8s from Rough to Perfect.", nil, Color(185, 235, 95), 3)
    AddLine(parent, "TURQUOISE — Mana regeneration: 1 / 1.5 / 2 / 3 / 4 mana every 8s from Rough to Perfect.", nil, Color(70, 215, 190), 3)
    AddLine(parent, "AQUAMARINE (light blue) — Physical and magical lifesteal: 1% / 1.5% / 2% / 3% / 4% each from Rough to Perfect.", nil, Color(115, 210, 250), 8)
    AddLine(parent, "Gem tools — available in every match phase, but only at your own fountain: Extractor 150g (returns the selected socketed gem and is consumed), Echo Prism 200g (adds a permanent 30% copy of the other gems' effects on one item; once per item), Socket Cell 200g (+1 permanent socket; once per item). Use them in the Gem Sockets menu.", nil, THEME.dim, 8)

    AddLine(parent, "Rarity", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "Rough → Flawed → Fine → Flawless → Perfect. Higher rarity increases the bonus. Gem color determines which stat is improved.", nil, THEME.dim, 8)

    AddLine(parent, "Sockets", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "Eligible equipment and weapons receive 1 socket for each full 100 gold of their shop price (for example, a 250g item has 2 sockets).", nil, THEME.dim, 3)
    AddLine(parent, "Special-category items, consumables, one-use items and temporary items cannot have sockets. Any gem color can be inserted into any socket.", nil, THEME.dim, 3)
    AddLine(parent, "Inserting a gem into an occupied socket replaces and destroys the old gem. Normal removal is impossible, but a Gem Extractor returns the selected gem and is consumed on use.", nil, THEME.dim, 8)

    AddLine(parent, "When bonuses are active", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "Equipment gem bonuses apply only while that equipment is equipped. Weapon gem bonuses apply while the weapon is in your inventory, even when it is not the active weapon. Ambers in any owned SWEP and equipped gear reduce the cooldown of your currently selected active item slot.", nil, THEME.dim, 8)

    AddLine(parent, "Upgrade gems — 3 to 1", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "Combine 3 gems of the same color and rarity to receive 1 gem of the next rarity. This works for all gem types, including every crafted gem. Perfect is the highest rarity.", nil, THEME.dim, 3)

    AddLine(parent, "Crafting recipes", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "Every recipe consumes 2 basic gems of the same rarity and creates 1 crafted gem of that rarity. Every successful craft has a 50% chance to create one additional gem of the same crafted type and rarity.", nil, THEME.dim, 6)
    AddLine(parent, "AMETHYST — 1 Ruby + 1 Sapphire → 1 Amethyst.", nil, Color(195, 125, 245), 3)
    AddLine(parent, "AMBER — 1 Ruby + 1 Topaz → 1 Amber.", nil, Color(250, 165, 85), 3)
    AddLine(parent, "CITRINE — 1 Ruby + 1 Sapphire → 1 Citrine.", nil, Color(165, 115, 80), 3)
    AddLine(parent, "PERIDOT — 1 Emerald + 1 Topaz → 1 Peridot.", nil, Color(185, 235, 95), 3)
    AddLine(parent, "TURQUOISE — 1 Sapphire + 1 Emerald → 1 Turquoise.", nil, Color(70, 215, 190), 3)
    AddLine(parent, "AQUAMARINE — 1 Sapphire + 1 Topaz → 1 Aquamarine.", nil, Color(115, 210, 250), 8)

    AddLine(parent, "Neutral creeps", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "Ordinary neutral melee and ranged creeps have a 10% chance to drop one random basic Rough gem as a physical pickup when killed. You also receive one random basic Rough gem on your first spawn each match.", nil, THEME.dim, 6)

    AddLine(parent, "Mining", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "Mining grants 1 random basic Rough gem for every 250 damage dealt to an ordinary rock, or every 125 damage dealt to a Gem Rock. Damage progress is shared by everyone mining the same rock. The Pickaxe deals double damage to rocks.", nil, THEME.dim, 3)
    AddLine(parent, "A rock has a 10% chance to be a Gem Rock. When destroyed, an ordinary rock has a 1-in-3 chance to drop 1–5 Flawed gems; a Gem Rock always drops 1–5 Flawed gems. While mining a Gem Rock with the Pickaxe, each mined gem has a 20% chance to upgrade from Rough to Flawed.", nil, THEME.dim, 8)

    AddLine(parent, "Gem Merchant", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "The merchant appears at a random tree location, stays there for 60 seconds, then moves. Its 9-slot stock is shared by all players; buying a gem removes that slot for everyone. Stock refreshes every 3 minutes.", nil, THEME.dim, 3)
    AddLine(parent, "Prices: Rough 25g · Flawed 50g · Fine 100g · Flawless 200g · Perfect 400g.", nil, THEME.dim, 8)

    local openButton = vgui.Create("DButton", parent)
    openButton:SetTall(38)
    openButton:Dock(TOP)
    openButton:DockMargin(0, 4, 0, 8)
    openButton:SetText("")
    openButton.Paint = function(self, w, h)
        draw.RoundedBox(4, 0, 0, w, h, self:IsHovered() and Color(80, 110, 75, 245) or Color(45, 75, 50, 240))
        surface.SetDrawColor(THEME.cornerTop)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        draw.SimpleText("OPEN GEM MENU  ·  " .. gemsKey, "BookDota_Info_Head", w / 2, h / 2, THEME.value, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    openButton.DoClick = function()
        if IsValid(_G._BookDotaInfoFrame) then _G._BookDotaInfoFrame:Remove() end
        RunConsoleCommand("lotb_gems")
    end
end

local function BuildForge(parent)
    AddLine(parent, "Forge", "BookDota_Info_Head", THEME.title, 10)
    AddLine(parent, "Walk up to a Forge and press E to open the crafting menu. The Forge is usually near your fountain.", nil, THEME.value, 10)

    AddSeparator(parent)
    AddLine(parent, "How crafting works", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "Each recipe lists ingredients and a gold cost. You must have ALL ingredients in your equipment inventory and enough gold.", nil, THEME.dim, 3)
    AddLine(parent, "On craft: ingredients are consumed, gold is deducted, and the result is placed into your equipment inventory.", nil, THEME.dim, 6)

    AddLine(parent, "Examples", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "•  Shadow Blade + 125g → Silver Edge", nil, THEME.dim, 3)
    AddLine(parent, "•  Crystalys + 200g → Daedalus", nil, THEME.dim, 3)
    AddLine(parent, "•  Vanguard + 150g → Crimson Guard", nil, THEME.dim, 3)
    AddLine(parent, "•  Javelin ×2 + 150g → Monkey King Bar", nil, THEME.dim, 3)
    AddLine(parent, "•  Arcane Boots + Mekansm + 100g → Guardian Greaves", nil, THEME.dim, 6)

    AddLine(parent, "Component items", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "Component items (Boots of Speed, Oblivion Staff, Javelin, etc.) can be bought in the shop. Final items usually can only be crafted.", nil, THEME.dim, 6)

    AddLine(parent, "Armor refill", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "The Forge menu also lets you buy armor refills for gold — up to your role's max armor. Only near your own Forge.", nil, THEME.dim, 6)
end

local function BuildRunes(parent)
    AddLine(parent, "Runes", "BookDota_Info_Head", THEME.title, 10)
    AddLine(parent, "Runes spawn on the map during the battle phase. Walk over a rune to pick it up. Each rune has a unique effect and duration.", nil, THEME.value, 10)

    AddSeparator(parent)
    AddLine(parent, "Haste (red)", "BookDota_Info_Head", Color(255, 60, 60), 2)
    AddLine(parent, "+50% movement speed for 20s. The HUD shows a timer.", nil, THEME.dim, 6)

    AddLine(parent, "Regeneration (green)", "BookDota_Info_Head", Color(60, 255, 100), 2)
    AddLine(parent, "Heals you over 10s (20 ticks of ~5% max HP each).", nil, THEME.dim, 6)

    AddLine(parent, "Arcane (magenta)", "BookDota_Info_Head", Color(255, 36, 255), 2)
    AddLine(parent, "Instantly refills your mana to your role's max and resets your active item cooldown.", nil, THEME.dim, 6)

    AddLine(parent, "Double Damage (cyan)", "BookDota_Info_Head", Color(120, 220, 255), 2)
    AddLine(parent, "All your outgoing damage is doubled for 20s.", nil, THEME.dim, 6)

    AddLine(parent, "Bounty (orange)", "BookDota_Info_Head", Color(255, 160, 15), 2)
    AddLine(parent, "Instant gold: 20 + 5 × minutes since match start.", nil, THEME.dim, 6)

    AddLine(parent, "Invisibility (purple)", "BookDota_Info_Head", Color(150, 50, 150), 2)
    AddLine(parent, "You become invisible for 15s. Firing a bullet breaks it.", nil, THEME.dim, 6)

    AddLine(parent, "Illusion (yellow)", "BookDota_Info_Head", Color(248, 255, 15), 2)
    AddLine(parent, "Spawns 2 illusions for 10s. You get 0.15s of invulnerability on pickup. Illusions are controlled by an AI.", nil, THEME.dim, 6)

    AddLine(parent, "Rune lifetime", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "If nobody picks a rune up, it disappears after 90s. New runes spawn periodically from rune nodes placed by admins.", nil, THEME.dim, 6)
end

local function BuildRoshan(parent)
    AddLine(parent, "Roshan", "BookDota_Info_Head", THEME.title, 10)
    AddLine(parent, "Roshan is a powerful neutral boss. Killing him drops the Heart of Roshan (one free rebirth) and 3–5 random basic gems of Flawed rarity or higher.", nil, THEME.value, 10)

    AddSeparator(parent)
    AddLine(parent, "Where", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "Roshan spawns in a dedicated pit (a spawn node with class book_dota_creep_roshan). He respawns 5 minutes after death.", nil, THEME.dim, 6)

    AddLine(parent, "Combat", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "•  Roshan is a melee bruiser with escalating damage per hit on the same target (20 → 23 → 26 → ... up to 42).", nil, THEME.dim, 3)
    AddLine(parent, "•  15% chance to stun on hit (1.5s freeze) and apply a 15s slow debuff (60 speed) with a blue tint.", nil, THEME.dim, 3)
    AddLine(parent, "•  Out of combat for 5s — regenerates 50 HP/s.", nil, THEME.dim, 6)

    AddLine(parent, "Heart of Roshan", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "Picking up the Heart gives you ONE free rebirth: the next fatal damage is negated, you are healed to 2× your role's base max HP, and the Heart is consumed.", nil, THEME.dim, 3)
    AddLine(parent, "A rebirth plays a global sting and an orange particle burst on you.", nil, THEME.dim, 6)

    AddLine(parent, "Strategy", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "Roshan is tough in early game — bring a teammate or wait until you have a few items. In Defense mode he can be a serious threat to your fountain.", nil, THEME.dim, 6)
end

local function BuildBuildings(parent)
    AddLine(parent, "Buildings", "BookDota_Info_Head", THEME.title, 10)
    AddLine(parent, "All buildings belong to a team (or are neutral). Team-owned buildings can be used for teleporting (E) and some provide auras.", nil, THEME.value, 10)

    AddSeparator(parent)
    AddLine(parent, "Tower", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "•  Auto-attacks the nearest valid enemy in a 550-unit radius. Damage rises with consecutive shots (base 24 → 48) and is further scaled by tower tier; siege units take double damage.", nil, THEME.dim, 3)
    AddLine(parent, "•  In standard modes, a tower is locked until the previous tier in its lane is destroyed. Defense mode removes these tier locks.", nil, THEME.dim, 3)
    AddLine(parent, "•  Destroying a tower gives +50g to every teammate and +50g extra to the last-hitter. It also drops 1–5 basic gems (Rough or Flawed, random color).", nil, THEME.dim, 6)

    AddLine(parent, "Fountain", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "•  Heals nearby allies (HP + mana) and regenerates itself.", nil, THEME.dim, 3)
    AddLine(parent, "•  Invulnerable while your fountain-towers (or any towers, on old maps) stand.", nil, THEME.dim, 3)
    AddLine(parent, "•  Destroying the enemy fountain wins the match. On death it knocks back everyone nearby.", nil, THEME.dim, 6)

    AddLine(parent, "Outpost (Avanpost)", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "•  Can be captured by dealing damage to it. The last hitter's team captures it.", nil, THEME.dim, 3)
    AddLine(parent, "•  Every minute, grants each player on its team 10 × the number of full minutes elapsed in the match as XP (for example, 30 XP per player per minute during minute 3). Multiple outposts stack. It also heals nearby allies.", nil, THEME.dim, 3)
    AddLine(parent, "•  Can be used to teleport to other friendly buildings.", nil, THEME.dim, 6)

    AddLine(parent, "Sanctum of Fortune", "BookDota_Info_Head", THEME.purple, 4)
    AddLine(parent, "•  Press E near a Sanctum to open a donation menu: pay 100g, choose a blessing.", nil, THEME.dim, 3)
    AddLine(parent, "•  Vampirism: 25% lifesteal from all damage for 90s.", nil, THEME.dim, 3)
    AddLine(parent, "•  Divine Shield: absorbs damage equal to your max HP for 60s.", nil, THEME.dim, 3)
    AddLine(parent, "•  Investment: pay 100g now, receive 175g in 120s.", nil, THEME.dim, 3)
    AddLine(parent, "•  The Sanctum has a 125s cooldown after any donation.", nil, THEME.dim, 6)

    AddLine(parent, "Altar of Restoration", "BookDota_Info_Head", THEME.green, 4)
    AddLine(parent, "•  Press E to activate. Heals everyone in a 150-radius area for 5% max HP per tick over 6s, plus 5% mana per tick.", nil, THEME.dim, 3)
    AddLine(parent, "•  90s cooldown.", nil, THEME.dim, 6)

    AddLine(parent, "Observer", "BookDota_Info_Head", THEME.blue, 4)
    AddLine(parent, "•  Neutral at first. Can be captured by damaging it down to 0 HP — the last-hitter's team captures it.", nil, THEME.dim, 3)
    AddLine(parent, "•  When owned, acts as a ward: reveals enemies in a radius to its team for 3 minutes. After that it falls asleep for 30s, then becomes capturable again.", nil, THEME.dim, 6)

    AddLine(parent, "Nether Portal", "BookDota_Info_Head", THEME.purple, 4)
    AddLine(parent, "•  Two portals on the map are paired. Press E near one to start a 3s cast, then teleport to the other.", nil, THEME.dim, 3)
    AddLine(parent, "•  Portals are paired by proximity; a portal can only have one pair. Destroying a portal unpairs it.", nil, THEME.dim, 6)
end

local function BuildTeleport(parent)
    AddLine(parent, "Teleport", "BookDota_Info_Head", THEME.title, 10)

    AddLine(parent, GetConfiguredKeyName("bookdota_bind_tp", "T") .. " — Teleport to spawn", "BookDota_Info_Head", THEME.gold, 2)
    AddLine(parent, "3s cast, 60s cooldown. Press the same key again to cancel (after 0.25s). Cannot move or attack while casting.", nil, THEME.dim, 6)
    AddLine(parent, "Boots of Travel reduce the cooldown by 15s, Boots of Travel II — by 30s.", nil, THEME.dim, 6)

    AddLine(parent, "E — Teleport to ally building", "BookDota_Info_Head", THEME.gold, 2)
    AddLine(parent, "Look at an ally tower/fountain/outpost, press E, choose destination from the menu. Uses the same cooldown as T.", nil, THEME.dim, 6)

    AddLine(parent, "Boots of Travel active", "BookDota_Info_Head", THEME.gold, 2)
    AddLine(parent, "While equipped, Boots of Travel have an active (1s cd) that opens the building teleport menu without needing a building under the crosshair.", nil, THEME.dim, 10)

    AddLine(parent, "Nether Portal", "BookDota_Info_Head", THEME.gold, 2)
    AddLine(parent, "Portals are a separate teleport system. Press E near a portal to cast 3s and teleport to its pair. Portal cooldown is 15s (per player).", nil, THEME.dim, 10)
end

local function BuildObjectives(parent)
    AddLine(parent, "Map Objectives", "BookDota_Info_Head", THEME.title, 10)

    AddLine(parent, "Towers", "BookDota_Info_Head", THEME.gold, 2)
    AddLine(parent, "Auto-attack enemies. While any tower stands, the fountain is invulnerable. Destroy the previous tier first.", nil, THEME.dim, 6)

    AddLine(parent, "Fountain", "BookDota_Info_Head", THEME.gold, 2)
    AddLine(parent, "Heals allies. Destroying it wins the match.", nil, THEME.dim, 6)

    AddLine(parent, "Creeps", "BookDota_Info_Head", THEME.gold, 2)
    AddLine(parent, "Neutral creeps spawn in camps; lane creeps follow waypoint chains toward the enemy base. Kills grant gold and XP. Ordinary neutral melee/ranged creeps also have a 10% chance to drop a Rough gem.", nil, THEME.dim, 6)

    AddLine(parent, "Outposts", "BookDota_Info_Head", THEME.gold, 2)
    AddLine(parent, "Capturable. Grant team XP once per minute (the amount increases with match time), heal nearby allies and act as teleport beacons. See Buildings tab.", nil, THEME.dim, 6)

    AddLine(parent, "Roshan", "BookDota_Info_Head", THEME.gold, 2)
    AddLine(parent, "Neutral boss. Drops the Heart of Roshan (one free rebirth). See Roshan tab.", nil, THEME.dim, 6)

    AddLine(parent, "Runes", "BookDota_Info_Head", THEME.gold, 2)
    AddLine(parent, "Spawn on the map during battle. Give temporary buffs, gold, or illusions. See Runes tab.", nil, THEME.dim, 6)
end

local function BuildEconomy(parent)
    local KG = BOOK_DOTA.KILL_GOLD or {}
    AddLine(parent, "Economy", "BookDota_Info_Head", THEME.title, 10)
    AddLine(parent, "Base starting gold: " .. (BOOK_DOTA.CONFIG.START_GOLD_BASE or 100), nil, THEME.value, 6)

    AddLine(parent, "Gold per kill", "BookDota_Info_Head", THEME.gold, 2)
    AddLine(parent, string.format("%d base + %d × victim's kills + role bounty", KG.BASE or 25, KG.PER_KILL or 5), nil, THEME.dim, 6)

    AddLine(parent, "Assists", "BookDota_Info_Head", THEME.gold, 2)
    AddLine(parent, "Anyone who dealt damage to the victim within 30s before death gets an assist reward (base + a share of the killer's gold).", nil, THEME.dim, 6)

    AddLine(parent, "Passive income", "BookDota_Info_Head", THEME.gold, 2)
    AddLine(parent, "+1 gold every 3 seconds to each player with a team and role during battle.", nil, THEME.dim, 6)
    AddLine(parent, "Outposts no longer grant gold: each owned outpost grants team XP once per minute, with the amount scaling by elapsed match minutes.", nil, THEME.dim, 6)

    AddLine(parent, "Creep kills", "BookDota_Info_Head", THEME.gold, 2)
    AddLine(parent, "Neutral creeps give a flat bounty. Lane creeps give a bit more. Killing a creep may also drop a neutral item.", nil, THEME.dim, 6)

    AddLine(parent, "Tower kills", "BookDota_Info_Head", THEME.gold, 2)
    AddLine(parent, "Destroying a tower gives +50g to every player on the destroying team and +50g extra to the last-hitter. Towers also drop 1–5 basic gems.", nil, THEME.dim, 6)

    AddLine(parent, "Selling", "BookDota_Info_Head", THEME.gold, 2)
    AddLine(parent, "Weapons and equipment sell for 60% of shop price. Neutral equipment sells for 0g (discarded).", nil, THEME.dim, 6)

    AddLine(parent, "Experience & levels", "BookDota_Info_Head", THEME.gold, 2)
    AddLine(parent, "The maximum level is 30. Hero-kill XP is shared among living allies within 1000 units of the victim; creep XP is shared among nearby living allies around the creep. Your role determines the HP, armor, mana and damage gained per level.", nil, THEME.dim, 6)

    AddLine(parent, "Death costs", "BookDota_Info_Head", THEME.gold, 2)
    AddLine(parent, "On death you lose 10% of your gold (max 50g) — that gold goes to the killer. Respawn time scales with your KDA and current gold.", nil, THEME.dim, 6)
end

local function BuildDayNight(parent)
    AddLine(parent, "Day & Night", "BookDota_Info_Head", THEME.title, 10)
    AddLine(parent, "The map alternates between day and night during battle. Each period lasts about 5 minutes, so a full day-and-night cycle takes about 10 minutes; transitions are blended smoothly.", nil, THEME.value, 10)

    AddSeparator(parent)
    AddLine(parent, "HUD indicator", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "Under the central timer you'll see a small sun/moon icon with the time left until the next phase. During the transition it shows an arrow and the remaining blend time.", nil, THEME.dim, 6)

    AddLine(parent, "Effect on speed", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "At night, players receive +30 flat movement speed. The night-speed bonus is suppressed briefly at the start of battle to prevent a sudden speed jump from the preparation phase.", nil, THEME.dim, 6)

    AddLine(parent, "Admins", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "Admins can force day/night with dota_day, dota_night, or set the exact hour with dota_time <0..24|day|noon|dusk|night|midnight|dawn>.", nil, THEME.dim, 6)
end

local function BuildDefense(parent)
    AddLine(parent, "Defense (PvE)", "BookDota_Info_Head", THEME.title, 10)
    AddLine(parent, "Defense is a pure PvE mode: your team (Radiant) defends the fountain against endless waves of Dire creeps. No PvP score — just survive as long as you can.", nil, THEME.value, 10)

    AddSeparator(parent)
    AddLine(parent, "Waves", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "•  The first wave arrives 15s after the battle starts (configurable).", nil, THEME.dim, 3)
    AddLine(parent, "•  Waves spawn every 60s (configurable). Each wave's size grows every 3 waves, up to a cap.", nil, THEME.dim, 3)
    AddLine(parent, "•  Waves spawn from Dire lane-creep nodes. If no such nodes exist, waves won't spawn — ask an admin to place them.", nil, THEME.dim, 6)

    AddLine(parent, "Bosses & minibosses", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "•  Every 5th wave (but not 10th) spawns a Mini-Boss.", nil, THEME.dim, 3)
    AddLine(parent, "•  Every 10th wave spawns a Boss instead of a miniboss.", nil, THEME.dim, 3)
    AddLine(parent, "•  Bosses spawn 5s after the wave to avoid being stuck in the creep pile.", nil, THEME.dim, 3)
    AddLine(parent, "•  Minibosses drop 1–2 gems (75% Flawed, 25% Fine). Bosses drop 3–5 gems (60% Fine, 30% Flawless, 10% Perfect). Colors are random basic gems.", nil, THEME.dim, 6)

    AddLine(parent, "Guards", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "Guard spawn nodes place friendly defenders near key positions. They respawn every 2 waves if their previous batch died.", nil, THEME.dim, 6)

    AddLine(parent, "Goal", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "Protect your fountain. If the fountain is destroyed, the run ends. The HUD shows the current wave and the timer to the next wave.", nil, THEME.dim, 6)

    AddLine(parent, "Differences from PvP", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "•  No kill-to-win goal and no match timer — the run continues until the fountain falls.", nil, THEME.dim, 3)
    AddLine(parent, "•  All towers are destructible from the start (no tier locks).", nil, THEME.dim, 3)
    AddLine(parent, "•  Everyone joins the Radiant team automatically — no team selection.", nil, THEME.dim, 6)
end

local function BuildNodes(parent)
    AddLine(parent, "Spawn Nodes", "BookDota_Info_Head", THEME.title, 10)
    AddLine(parent, "Admins place them with weapon_book_dota_spawner. Press E with the spawner equipped to open the editor.", nil, THEME.value, 10)

    AddSeparator(parent)
    AddLine(parent, "Player Spawn", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "Filtered by team and role. If several match, priority decides. If none match, a random nearby valid point is used.", nil, THEME.dim, 6)

    AddLine(parent, "Entity Spawn", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "Towers, fountains, outposts, forges, sanctums, altars, portals, observers, trees, rocks, creeps, pickups, runes.", nil, THEME.dim, 3)
    AddLine(parent, "Respawn time: 0 = never, > 0 = auto-respawn after that many seconds.", nil, THEME.dim, 6)

    AddLine(parent, "Lane creeps & waypoints", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "Lane creeps (book_dota_creep_lane_*) follow a chain of waypoints with the same lane ID (e.g. mid_dire). Place waypoints with order 0,1,2...", nil, THEME.dim, 3)
    AddLine(parent, "Towers use lane + tier (e.g. mid_dire:1). Tier N requires tier N-1 to be dead first.", nil, THEME.dim, 6)

    AddLine(parent, "Guard Spawn", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "Places fixed-count defenders near the node. They use NON-lane classes (melee/ranged neutral). Respawn every 2 waves in Defense.", nil, THEME.dim, 6)

    AddLine(parent, "Presets", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "When saving, choose Normal (data/book_dota_spawns/<map>.txt) or Defense (<map>_defense.txt). Defense mode loads the defense preset automatically.", nil, THEME.dim, 6)
end

local function BuildControls(parent)
    AddLine(parent, "Controls", "BookDota_Info_Head", THEME.title, 10)
    local rows = {
        { GetConfiguredKeyName("bookdota_bind_tp", "T"), "Start / cancel TP to spawn" },
        { "E",       "Use ally building / forge / sanctum / altar / portal" },
        { GetConfiguredKeyName("bookdota_bind_shop", "B"), "Open / close shop" },
        { GetConfiguredKeyName("bookdota_bind_equip", "Q"), "Open / close equipment inventory" },
        { GetConfiguredKeyName("bookdota_bind_gems", "I"), "Open / close gem sockets menu" },
        { GetConfiguredKeyName("bookdota_bind_ping", "F"), "Ping" },
        { "TAB",     "Scoreboard" },
        { "F3",      "Stats menu" },
        { "F4",      "Help menu" },
        { "1 – 6",   "Quick-select weapon slot (press again to cycle)" },
        { "Mouse Wheel",   "Browse weapons" },
        { "LMB",     "Confirm weapon selection while browsing" },
        { "Z / X",   "Cycle active equipment item (prev / next)" },
        { "R",       "Activate current active item" },
        { "H",       "Toggle beacon display (if set to Toggle mode)" },
        { "G",       "Quick Chat (radial menu)" }, -- или G, если у тебя так
    }
    for _, row in ipairs(rows) do
        local line = vgui.Create("DPanel", parent)
        line:SetTall(24)
        line:Dock(TOP)
        line:DockMargin(0, 0, 0, 4)
        line.Paint = function(_, w, h)
            draw.SimpleText(row[1], "BookDota_Info_Head", 0, h/2, THEME.gold, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(row[2], "BookDota_Info_Body", 130, h/2, THEME.value, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    AddSeparator(parent)
    AddLine(parent, "Active item", "BookDota_Info_Head", THEME.gold, 4)
    AddLine(parent, "Equip an item with an active ability (Shadow Blade, Force Staff, Blade Mail, etc.) and select it in the equipment menu. Press R to use it.", nil, THEME.dim, 3)
    AddLine(parent, "The HUD shows the active item slot, mana cost, and cooldown. Z/X cycle between active items.", nil, THEME.dim, 6)
end

-- =========================================================
-- KEY NAMES
-- =========================================================
local keyNames = {}
local KEY_NAMES_MAP = {
    { "KEY_T", "T" }, { "KEY_B", "B" }, { "KEY_F", "F" }, { "KEY_G", "G" }, { "KEY_H", "H" }, { "KEY_I", "I" }, { "KEY_J", "J" },
    { "KEY_K", "K" }, { "KEY_L", "L" }, { "KEY_M", "M" }, { "KEY_N", "N" }, { "KEY_P", "P" }, { "KEY_Q", "Q" },
    { "KEY_R", "R" }, { "KEY_S", "S" }, { "KEY_U", "U" }, { "KEY_V", "V" }, { "KEY_W", "W" }, { "KEY_X", "X" },
    { "KEY_Y", "Y" }, { "KEY_Z", "Z" }, { "KEY_1", "1" }, { "KEY_2", "2" }, { "KEY_3", "3" }, { "KEY_4", "4" },
    { "KEY_5", "5" }, { "KEY_6", "6" }, { "KEY_7", "7" }, { "KEY_8", "8" }, { "KEY_9", "9" }, { "KEY_0", "0" },
    { "KEY_F1", "F1" }, { "KEY_F2", "F2" }, { "KEY_F3", "F3" }, { "KEY_F5", "F5" }, { "KEY_F6", "F6" }, { "KEY_F7", "F7" },
    { "KEY_F8", "F8" }, { "KEY_F9", "F9" }, { "KEY_F10", "F10" }, { "KEY_F11", "F11" }, { "KEY_F12", "F12" },
    { "KEY_LSHIFT", "Shift" }, { "KEY_LCONTROL", "Ctrl" }, { "KEY_SPACE", "Space" }, { "KEY_CAPSLOCK", "CapsLock" },
    { "KEY_TAB", "Tab" }, { "KEY_ENTER", "Enter" }, { "KEY_BACKSPACE", "Backspace" }, { "KEY_INSERT", "Ins" },
    { "KEY_DELETE", "Del" }, { "KEY_HOME", "Home" }, { "KEY_END", "End" }, { "KEY_PAGEUP", "PgUp" }, { "KEY_PAGEDOWN", "PgDn" },
    { "KEY_UP", "Up" }, { "KEY_DOWN", "Down" }, { "KEY_LEFT", "Left" }, { "KEY_RIGHT", "Right" },
    { "KEY_MOUSE1", "Mouse1" }, { "KEY_MOUSE2", "Mouse2" }, { "KEY_MOUSE3", "Mouse3" }, { "KEY_MOUSE4", "Mouse4" }, { "KEY_MOUSE5", "Mouse5" },
}
for _, pair in ipairs(KEY_NAMES_MAP) do
    local value = _G[pair[1]]
    if value ~= nil then keyNames[value] = pair[2] end
end

local function BuildHUDLayout(parent)
    local layout = BOOK_DOTA.HUDLayout
    AddLine(parent, "HUD Presets", "BookDota_Info_Head", THEME.title, 8)
    AddLine(parent, "Choose a built-in layout or manage your own saved layouts.", "BookDota_Info_Small", THEME.dim, 8)

    if not layout or not layout.Elements then
        AddLine(parent, "HUD layout module is not loaded.", "BookDota_Info_Body", THEME.dim, 6)
        return
    end

    local selectedPreset = "default"
    local presetCombo = vgui.Create("DComboBox", parent)
    presetCombo:Dock(TOP)
    presetCombo:SetTall(30)
    presetCombo:DockMargin(0, 0, 0, 8)
    presetCombo:SetValue("Default")

    local sliders = {}
    local function RefreshSliders()
        for _, element in ipairs(layout.Elements) do
            local controls = sliders[element.id]
            if controls then
                local x, y = layout.GetOffset(element.id)
                if IsValid(controls.x) then controls.x:SetValue(x) end
                if IsValid(controls.y) then controls.y:SetValue(y) end
            end
        end
    end

    local function RefreshPresetList(selectKey)
        presetCombo:Clear()
        presetCombo:AddChoice("Default", "default")
        presetCombo:AddChoice("Dota 2", "dota2")

        local custom = layout.GetCustomPresets()
        local names = {}
        for name in pairs(custom) do names[#names + 1] = name end
        table.sort(names, function(a, b) return string.lower(a) < string.lower(b) end)

        for _, name in ipairs(names) do
            presetCombo:AddChoice(name, "custom:" .. name)
        end

        local wantedText = "Default"
        if selectKey == "dota2" then
            wantedText = "Dota 2"
        elseif isstring(selectKey) and string.StartWith(selectKey, "custom:") then
            wantedText = string.sub(selectKey, 8)
        end
        selectedPreset = selectKey or "default"
        presetCombo:SetValue(wantedText)
    end

    local function ApplySelectedPreset(key)
        if not isstring(key) or key == "" then return end
        if string.StartWith(key, "custom:") then
            layout.ApplyPreset(string.sub(key, 8))
        else
            layout.ApplyPreset(key)
        end
        selectedPreset = key
        RefreshSliders()
    end

    presetCombo.OnSelect = function(_, _, _, data)
        ApplySelectedPreset(data)
    end

    local presetButtons = vgui.Create("DPanel", parent)
    presetButtons:Dock(TOP)
    presetButtons:SetTall(34)
    presetButtons:DockMargin(0, 0, 0, 10)
    presetButtons.Paint = function() end

    local presetName = vgui.Create("DTextEntry", presetButtons)
    presetName:SetPlaceholderText("Enter preset name...")
    presetName:SetUpdateOnType(true)

    local saveButton = vgui.Create("DButton", presetButtons)
    saveButton:SetText("Save Current")
    saveButton:SetFont("DermaDefaultBold")
    saveButton.DoClick = function()
        local name = string.Trim(presetName:GetValue() or "")
        local ok, err = layout.SavePreset(name)
        if not ok then
            notification.AddLegacy(err or "Could not save preset.", NOTIFY_ERROR, 3)
            surface.PlaySound("buttons/button10.wav")
            return
        end
        local key = "custom:" .. string.sub(name, 1, 32)
        RefreshPresetList(key)
        notification.AddLegacy("HUD preset saved: " .. string.sub(name, 1, 32), NOTIFY_GENERIC, 2)
        surface.PlaySound("buttons/button14.wav")
    end

    local deleteButton = vgui.Create("DButton", presetButtons)
    deleteButton:SetText("Delete")
    deleteButton:SetFont("DermaDefaultBold")
    deleteButton.DoClick = function()
        if not string.StartWith(selectedPreset or "", "custom:") then
            notification.AddLegacy("Select a custom preset to delete.", NOTIFY_ERROR, 3)
            return
        end
        local name = string.sub(selectedPreset, 8)
        if layout.DeletePreset(name) then
            RefreshPresetList("default")
            notification.AddLegacy("Preset deleted: " .. name, NOTIFY_GENERIC, 2)
            surface.PlaySound("buttons/button14.wav")
        end
    end

    presetButtons.PerformLayout = function(_, w, h)
        presetName:SetPos(0, 2)
        presetName:SetSize(math.max(120, w - 250), 30)
        saveButton:SetPos(w - 242, 2)
        saveButton:SetSize(150, 30)
        deleteButton:SetPos(w - 84, 2)
        deleteButton:SetSize(84, 30)
    end

    RefreshPresetList("default")

    AddSeparator(parent)
    AddLine(parent, "HUD Element Positions", "BookDota_Info_Head", THEME.title, 8)
    AddLine(parent, "Adjust X and Y offsets in pixels. Positive X moves right; positive Y moves down. Changes apply immediately.", "BookDota_Info_Small", THEME.dim, 10)

    for _, element in ipairs(layout.Elements) do
        local row = vgui.Create("DPanel", parent)
        row:SetTall(76)
        row:Dock(TOP)
        row:DockMargin(0, 0, 0, 8)
        row.Paint = function(_, w, h)
            draw.RoundedBox(4, 0, 0, w, h, THEME.panelAlt)
            surface.SetDrawColor(THEME.frameOuter)
            surface.DrawOutlinedRect(0, 0, w, h, 1)
            draw.SimpleText(element.name, "BookDota_Info_Body", 10, 10, THEME.gold, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end

        local xSlider = vgui.Create("DNumSlider", row)
        xSlider:SetText("X")
        xSlider:SetMinMax(-ScrW(), ScrW())
        xSlider:SetDecimals(0)
        xSlider:SetDark(true)
        local currentX, currentY = layout.GetOffset(element.id)
        xSlider:SetValue(currentX)
        xSlider.OnValueChanged = function(_, value)
            RunConsoleCommand("bookdota_hud_" .. element.id .. "_x", tostring(math.Round(value)))
        end

        local ySlider = vgui.Create("DNumSlider", row)
        ySlider:SetText("Y")
        ySlider:SetMinMax(-ScrH(), ScrH())
        ySlider:SetDecimals(0)
        ySlider:SetDark(true)
        ySlider:SetValue(currentY)
        ySlider.OnValueChanged = function(_, value)
            RunConsoleCommand("bookdota_hud_" .. element.id .. "_y", tostring(math.Round(value)))
        end
        sliders[element.id] = { x = xSlider, y = ySlider }

        local reset = vgui.Create("DButton", row)
        reset:SetText("Reset")
        reset:SetFont("DermaDefaultBold")
        reset.DoClick = function()
            layout.Reset(element.id)
            xSlider:SetValue(0)
            ySlider:SetValue(0)
        end

        row.PerformLayout = function(_, w)
            xSlider:SetPos(8, 24)
            xSlider:SetSize(w - 118, 24)
            ySlider:SetPos(8, 49)
            ySlider:SetSize(w - 118, 24)
            reset:SetPos(w - 98, 34)
            reset:SetSize(88, 30)
        end
    end

    local resetAll = vgui.Create("DButton", parent)
    resetAll:Dock(TOP)
    resetAll:SetTall(34)
    resetAll:SetText("Reset All Positions")
    resetAll:SetFont("DermaDefaultBold")
    resetAll.DoClick = function()
        layout.Reset()
        RefreshSliders()
        selectedPreset = "default"
        presetCombo:SetValue("Default")
    end
end

local function BuildMinimapSettings(parent)
    AddLine(parent, "Minimap", "BookDota_Info_Head", THEME.title, 8)
    AddLine(parent, "Customize the minimap display. Settings are saved locally.", "BookDota_Info_Small", THEME.dim, 10)

    local function AddMinimapSlider(label, cvarName, minValue, maxValue, decimals, suffix)
        local row = vgui.Create("DPanel", parent)
        row:SetTall(54)
        row:Dock(TOP)
        row:DockMargin(0, 0, 0, 7)
        local cv = GetConVar(cvarName)
        local initial = cv and cv:GetFloat() or minValue
        row.Paint = function(_, w, h)
            draw.RoundedBox(4, 0, 0, w, h, THEME.panelAlt)
            surface.SetDrawColor(THEME.frameOuter)
            surface.DrawOutlinedRect(0, 0, w, h, 1)
            local current = GetConVar(cvarName)
            local value = current and current:GetFloat() or initial
            local shown = decimals == 0 and tostring(math.floor(value + 0.5)) or tostring(math.Round(value, decimals))
            draw.SimpleText(label .. ": " .. shown .. (suffix or ""), "BookDota_Info_Body", 12, 12, THEME.value, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end

        local slider = vgui.Create("DNumSlider", row)
        slider:SetText("")
        slider:SetMinMax(minValue, maxValue)
        slider:SetDecimals(decimals)
        slider:SetDark(true)
        slider:SetValue(initial)
        slider.OnValueChanged = function(_, value)
            RunConsoleCommand(cvarName, tostring(math.Round(value, decimals)))
        end
        row.PerformLayout = function(_, w)
            slider:SetPos(8, 24)
            slider:SetSize(w - 16, 26)
        end
    end

    AddMinimapSlider("Map Size", "bookdota_minimap_size", 160, 480, 0, " px")
    AddMinimapSlider("Background Opacity (0–255)", "bookdota_minimap_background_alpha", 0, 255, 0, "")
    AddMinimapSlider("Marker Opacity (0–255)", "bookdota_minimap_marker_alpha", 0, 255, 0, "")

    AddSeparator(parent)
    AddLine(parent, "Map Legend", "BookDota_Info_Head", THEME.title, 8)
    AddLine(parent, "Your hero — bright green arrow", "BookDota_Info_Body", THEME.value, 3)
    AddLine(parent, "Allied heroes — green arrows", "BookDota_Info_Body", THEME.value, 3)
    AddLine(parent, "Enemy heroes — red arrows", "BookDota_Info_Body", THEME.value, 3)
    AddLine(parent, "Allied buildings — green circles / rings", "BookDota_Info_Body", THEME.value, 3)
    AddLine(parent, "Allied creeps — small green dots", "BookDota_Info_Body", THEME.value, 3)
    AddLine(parent, "Allied wards — green eye", "BookDota_Info_Body", THEME.value, 3)
    AddLine(parent, "Neutral camps — hollow orange triangles (gray after your visit)", "BookDota_Info_Body", THEME.value, 3)
    AddLine(parent, "Trees — dark teal vertical strokes", "BookDota_Info_Body", THEME.value, 3)
    AddLine(parent, "Rocks — dark teal squares", "BookDota_Info_Body", THEME.value, 3)
    AddLine(parent, "Roshan — red triangle", "BookDota_Info_Body", THEME.value, 3)
    AddLine(parent, "Portals — purple circles", "BookDota_Info_Body", THEME.value, 3)
    AddLine(parent, "Healing altar — blue square", "BookDota_Info_Body", THEME.value, 3)
    AddLine(parent, "Trade sanctum — orange square", "BookDota_Info_Body", THEME.value, 3)
    AddLine(parent, "Outposts — team-colored rings; towers and fountains — team-colored dots", "BookDota_Info_Body", THEME.value, 3)

    AddSeparator(parent)
    AddLine(parent, "Background opacity changes only the map panel and grid. Marker opacity is controlled separately, so markers keep their brightness when you fade the background.", "BookDota_Info_Small", THEME.dim, 8)
end

local function BuildSettings(parent)
    AddLine(parent, "Settings", "BookDota_Info_Head", THEME.title, 10)
    AddLine(parent, "Client-side settings. Saved locally.", "BookDota_Info_Small", THEME.dim, 10)

    -- Beacons
    AddLine(parent, "Beacons", "BookDota_Info_Head", THEME.gold, 6)
    local modeRow = vgui.Create("DPanel", parent)
    modeRow:SetTall(34)
    modeRow:Dock(TOP)
    modeRow:DockMargin(0, 0, 0, 8)
    modeRow.Paint = function(_, w, h)
        draw.RoundedBox(4, 0, 0, w, h, THEME.panelAlt)
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        draw.SimpleText("Beacon display", "BookDota_Info_Body", 12, h/2, THEME.value, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local modeCombo = vgui.Create("DComboBox", modeRow)
    modeCombo:SetSize(260, 26)
    modeCombo:AddChoice("Always visible", "0")
    modeCombo:AddChoice("Disabled", "1")
    modeCombo:AddChoice("Visible while holding key", "2")
    modeCombo:AddChoice("Hidden while holding key", "3")
    modeCombo:AddChoice("Toggle with key", "4")

    local cvMode = GetConVar("bookdota_beacon_mode")
    local current = cvMode and cvMode:GetString() or "0"
    local currentName = "Always visible"
    if current == "1" then currentName = "Disabled"
    elseif current == "2" then currentName = "Visible while holding key"
    elseif current == "3" then currentName = "Hidden while holding key"
    elseif current == "4" then currentName = "Toggle with key"
    end
    modeCombo:SetValue(currentName)
    modeCombo.OnSelect = function(_, _, _, data) RunConsoleCommand("bookdota_beacon_mode", tostring(data)) end
    modeRow.PerformLayout = function(_, w, h) modeCombo:SetPos(w - 272, (h - 26) / 2) end

    -- Fast Swap
    local fastRow = vgui.Create("DPanel", parent)
    fastRow:SetTall(34)
    fastRow:Dock(TOP)
    fastRow:DockMargin(0, 0, 0, 4)
    fastRow.Paint = function(_, w, h)
        draw.RoundedBox(4, 0, 0, w, h, THEME.panelAlt)
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        draw.SimpleText("Fast Weapon Swap", "BookDota_Info_Body", 12, h/2, THEME.value, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    local box = vgui.Create("DCheckBox", fastRow)
    local cvSwap = GetConVar("bookdota_fast_swap")
    box:SetValue(cvSwap and cvSwap:GetBool() or false)
    box.OnChange = function(_, val) RunConsoleCommand("bookdota_fast_swap", val and "1" or "0") end
    fastRow.PerformLayout = function(_, w, h) box:SetPos(w - 34, (h - 18) / 2) end

    -- Audio
    AddSeparator(parent)
    AddLine(parent, "Audio", "BookDota_Info_Head", THEME.gold, 6)
    local volRow = vgui.Create("DPanel", parent)
    volRow:SetTall(46)
    volRow:Dock(TOP)
    volRow:DockMargin(0, 0, 0, 8)

    local cvVol = GetConVar("bookdota_music_volume")
    local curVol = math.Clamp(cvVol and cvVol:GetFloat() or 0.5, 0, 1)

    local slider = vgui.Create("DNumSlider", volRow)
    slider:SetSize(260, 26)
    slider:SetMinMax(0, 1)
    slider:SetDecimals(2)
    slider:SetValue(curVol)
    slider:SetText("")
    slider:SetDark(true)
    slider.OnValueChanged = function(_, val) RunConsoleCommand("bookdota_music_volume", tostring(math.Clamp(tonumber(val) or 0, 0, 1))) end

    volRow.Paint = function(_, w, h)
        draw.RoundedBox(4, 0, 0, w, h, THEME.panelAlt)
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        local pct = math.floor((cvVol and cvVol:GetFloat() or 0) * 100 + 0.5)
        draw.SimpleText("Music Volume: " .. pct .. "%", "BookDota_Info_Body", 12, h / 2, THEME.value, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    volRow.PerformLayout = function(_, w, h) slider:SetPos(w - 272, (h - 26) / 2) end

    -- Binds
    AddSeparator(parent)
    AddLine(parent, "Key Binds", "BookDota_Info_Head", THEME.gold, 6)

    local bindSettings = {
        { name = "Teleport (spawn)",     cvar = "bookdota_bind_tp",          default = tostring(KEY_T) },
        { name = "Shop",                 cvar = "bookdota_bind_shop",        default = tostring(KEY_B) },
        { name = "Ping",                 cvar = "bookdota_bind_ping",        default = tostring(KEY_F) },
        { name = "Map Overview",          cvar = "bookdota_bind_map_overview", default = tostring(KEY_C) },
        { name = "Inventory / Equipment", cvar = "bookdota_bind_equip",       default = tostring(KEY_Q) },
        { name = "Gem Menu",             cvar = "bookdota_bind_gems",        default = tostring(KEY_I) },
        { name = "Active Item",          cvar = "bookdota_bind_active",      default = tostring(KEY_R) },
        { name = "Active Item: Prev",    cvar = "bookdota_bind_active_prev", default = tostring(KEY_Z) },
        { name = "Active Item: Next",    cvar = "bookdota_bind_active_next", default = tostring(KEY_X) },
        { name = "Beacon Toggle",        cvar = "bookdota_bind_beacon",      default = tostring(KEY_H) },
		{ name = "Quick Chat",           cvar = "bookdota_bind_quickchat",   default = tostring(KEY_G) },
    }

    for _, s in ipairs(bindSettings) do
        local row = vgui.Create("DPanel", parent)
        row:SetTall(34)
        row:Dock(TOP)
        row:DockMargin(0, 0, 0, 4)
        row.Paint = function(_, w, h)
            draw.RoundedBox(4, 0, 0, w, h, THEME.panelAlt)
            surface.SetDrawColor(THEME.frameOuter)
            surface.DrawOutlinedRect(0, 0, w, h, 1)
            draw.SimpleText(s.name, "BookDota_Info_Body", 12, h/2, THEME.value, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        local cv = GetConVar(s.cvar)
        local currentKey = cv and cv:GetString() or s.default
        local keyNum = tonumber(currentKey)
        local keyText = keyNames[keyNum] or currentKey

        local btn = vgui.Create("DButton", row)
        btn:SetSize(100, 26)
        btn:SetText(keyText)
        btn:SetFont("DermaDefaultBold")
        btn:SetTextColor(THEME.key)
        btn:SetDrawBorder(false)
        btn:SetPaintBackground(false)
        btn.Paint = function(self, w, h)
            draw.RoundedBox(4, 0, 0, w, h, Color(20, 24, 28, 240))
            surface.SetDrawColor(THEME.frameOuter)
            surface.DrawOutlinedRect(0, 0, w, h, 1)
            draw.SimpleText(self:GetText(), "DermaDefaultBold", w / 2, h / 2, THEME.key, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        btn.DrawText = function() end
        btn.DrawTextOver = function() end
        btn.DoClick = function(self)
            if self._capturing then return end
            self._capturing = true
            self:SetText("Press key...")

            local function StopCapture()
                self._capturing = false
                hook.Remove("PlayerButtonDown", "BookDota_BindCapture")
                local f = _G._BookDotaInfoFrame
                if IsValid(f) and f._oldOnKeyCode ~= nil then
                    f.OnKeyCodePressed = f._oldOnKeyCode
                    f._oldOnKeyCode = nil
                end
            end

            local function CaptureDone(key)
                RunConsoleCommand(s.cvar, tostring(key))
                self:SetText(keyNames[key] or tostring(key))
                StopCapture()
            end

            hook.Add("PlayerButtonDown", "BookDota_BindCapture", function(ply, key)
                if ply ~= LocalPlayer() then return end
                if not self._capturing then return end
                CaptureDone(key)
            end)

            local f = _G._BookDotaInfoFrame
            if IsValid(f) then
                f._oldOnKeyCode = f.OnKeyCodePressed
                f.OnKeyCodePressed = function(_, key)
                    if not self._capturing then
                        if f._oldOnKeyCode then return f._oldOnKeyCode(_, key) end
                        return
                    end
                    if key == KEY_ESCAPE then
                        local cv2 = GetConVar(s.cvar)
                        local num = tonumber(cv2 and cv2:GetString() or "")
                        self:SetText(keyNames[num] or (cv2 and cv2:GetString()) or "?")
                        StopCapture()
                        return true
                    end
                    CaptureDone(key)
                    return true
                end
            end
        end
        row.PerformLayout = function(_, w, h) btn:SetPos(w - 120, (h - 26) / 2) end
    end
end

-- =========================================================
-- СБОРКА ОКНА
-- =========================================================
local CATEGORIES = {
    { id = "settings",   name = "Settings",   build = BuildSettings   },  -- самый верх
    { id = "hudlayout",  name = "HUD Layout", build = BuildHUDLayout },
    { id = "minimap",    name = "Minimap",    build = BuildMinimapSettings },
    { id = "controls",   name = "Controls",   build = BuildControls   },  -- сразу под ним
    { id = "overview",   name = "Overview",   build = BuildOverview   },
    { id = "roles",      name = "Roles",      build = BuildRoles      },
    { id = "shop",       name = "Shop",       build = BuildShop       },
    { id = "equipment",  name = "Equipment",  build = BuildEquipment  },
    { id = "gems",       name = "Gems",       build = BuildGems       },
    { id = "forge",      name = "Forge",      build = BuildForge      },
    { id = "runes",      name = "Runes",      build = BuildRunes      },
    { id = "roshan",     name = "Roshan",     build = BuildRoshan     },
    { id = "buildings",  name = "Buildings",  build = BuildBuildings  },
    { id = "teleport",   name = "Teleport",   build = BuildTeleport   },
    { id = "objectives", name = "Objectives", build = BuildObjectives },
    { id = "economy",    name = "Economy",    build = BuildEconomy    },
    { id = "daynight",   name = "Day/Night",  build = BuildDayNight   },
    { id = "defense",    name = "Defense",    build = BuildDefense    },
    { id = "nodes",      name = "Nodes",      build = BuildNodes      },
}

local function OpenInfoMenu()
    if IsValid(infoFrame) then infoFrame:Remove(); infoFrame = nil; return end

    local f = vgui.Create("DFrame")
    infoFrame = f
    _G._BookDotaInfoFrame = f

    f:SetSize(math.min(1000, ScrW() * 0.85), math.min(720, ScrH() * 0.9))
    f:Center()
    f:SetTitle("")
    f:ShowCloseButton(false)
    f:MakePopup()
    f:SetZPos(100) -- Выводим F4 меню на самый верхний слой
    f.Paint = function(_, w, h)
        draw.RoundedBox(0, 0, 0, w, h, Color(10, 12, 14, 245))
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(0, 0, w, h, 2)

        draw.SimpleTextOutlined(
            "BOOK DOTA — INFORMATION",
            "BookDota_Info_Title",
            w / 2, 14,
            THEME.title,
            TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP,
            1, Color(0, 0, 0, 255)
        )

        surface.SetDrawColor(THEME.cornerTop)
        surface.DrawRect(20, 50, w - 40, 1)
    end

    f.OnRemove = function()
        if _G._BookDotaInfoFrame == f then _G._BookDotaInfoFrame = nil end
        if infoFrame == f then infoFrame = nil end
    end

    local close = vgui.Create("DButton", f)
    close:SetSize(30, 30)
    close:SetPos(f:GetWide() - 38, 8)
    close:SetText("")
    close.Paint = function(self, w, h)
        local bg = self:IsHovered() and Color(140, 50, 50, 240) or Color(60, 30, 35, 230)
        draw.RoundedBox(2, 0, 0, w, h, bg)
        surface.SetDrawColor(THEME.frameOuter)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        draw.SimpleText("X", "DermaDefaultBold", w / 2, h / 2, THEME.value, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    close.DoClick = function() f:Remove() end

    -- =========================================================
    -- ЛЕВАЯ ПАНЕЛЬ (категории, со скроллом)
    -- =========================================================
    local leftPanel = vgui.Create("DPanel", f)
    leftPanel:SetPos(20, 62)
    leftPanel:SetSize(200, f:GetTall() - 82)
    leftPanel.Paint = function(_, w, h)
        DrawPanelFrame(2, 2, w - 4, h - 4)
    end

    local leftScroll = vgui.Create("DScrollPanel", leftPanel)
    leftScroll:Dock(FILL)
    leftScroll:DockMargin(8, 8, 8, 8)
    leftScroll.Paint = function() end

    -- =========================================================
    -- ПРАВАЯ ПАНЕЛЬ (контент, со скроллом)
    -- =========================================================
    local rightPanel = vgui.Create("DPanel", f)
    rightPanel:SetPos(230, 62)
    rightPanel:SetSize(f:GetWide() - 250, f:GetTall() - 82)
    rightPanel.Paint = function(_, w, h)
        DrawPanelFrame(2, 2, w - 4, h - 4)
    end

    local rightScroll = vgui.Create("DScrollPanel", rightPanel)
    rightScroll:Dock(FILL)
    rightScroll:DockMargin(8, 8, 8, 8)
    rightScroll.Paint = function() end

    -- =========================================================
    -- КАТЕГОРИИ: состояние и переключение
    -- =========================================================
    local catButtons = {}

    local function ShowCategory(cat)
        for _, b in pairs(catButtons) do b._selected = (b._id == cat.id) end
        rightScroll:Clear()
        cat.build(rightScroll)
        rightScroll:InvalidateLayout(true)

        -- Пересчитать высоту канвы, чтобы длинные лейблы с
        -- SetAutoStretchVertical не обрезались.
        timer.Simple(0, function()
            if IsValid(rightScroll) then
                rightScroll:InvalidateLayout(true)
                if rightScroll.GetCanvas and IsValid(rightScroll:GetCanvas()) then
                    rightScroll:GetCanvas():InvalidateLayout(true)
                end
            end
        end)
    end

    -- =========================================================
    -- СТИЛИЗАЦИЯ СКРОЛЛБАРОВ
    -- =========================================================
    local function StyleScroll(scroll)
        local bar = scroll:GetVBar()
        if not IsValid(bar) then return end
        bar:SetWide(8)
        bar.Paint = function(_, w, h)
            draw.RoundedBox(2, 0, 0, w, h, Color(20, 24, 28, 200))
        end
        bar.btnGrip.Paint = function(self, w, h)
            draw.RoundedBox(2, 1, 1, w - 2, h - 2,
                self:IsHovered() and Color(120, 140, 160, 240)
                                   or Color(70, 78, 86, 230))
        end
        bar.btnUp.Paint   = function() end
        bar.btnDown.Paint = function() end
        bar.btnUp:SetSize(0, 0)
        bar.btnDown:SetSize(0, 0)
    end

    StyleScroll(leftScroll)
    StyleScroll(rightScroll)

    -- =========================================================
    -- КНОПКИ КАТЕГОРИЙ (в leftScroll)
    -- =========================================================
    for _, cat in ipairs(CATEGORIES) do
        local btn = vgui.Create("DButton", leftScroll)
        btn:Dock(TOP)
        btn:DockMargin(0, 0, 0, 4)
        btn:SetTall(38)
        btn:SetText("")
        btn._id = cat.id
        btn._selected = false
        btn.Paint = function(self, w, h)
            local bg = self._selected and THEME.catSel
                or (self:IsHovered() and THEME.catHover or THEME.catIdle)
            draw.RoundedBox(3, 0, 0, w, h, bg)
            surface.SetDrawColor(self._selected and THEME.cornerTop or THEME.frameOuter)
            surface.DrawOutlinedRect(0, 0, w, h, 1)
            if self._selected then
                surface.SetDrawColor(THEME.cornerTop)
                surface.DrawRect(2, 2, w - 4, 1)
                surface.DrawRect(2, h - 3, w - 4, 1)
            end
            draw.SimpleText(cat.name, "BookDota_Info_Cat", 12, h/2,
                self._selected and THEME.title or THEME.dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
        btn.DoClick = function()
            surface.PlaySound("dota/Ui_buttonclick.ogg")
            ShowCategory(cat)
        end
        catButtons[cat.id] = btn
    end

    leftScroll:InvalidateLayout(true)

    -- =========================================================
    -- Стартовая категория
    -- =========================================================
    ShowCategory(CATEGORIES[1])
end
concommand.Add("bookdota_info", OpenInfoMenu)

-- =========================================================
-- F4
-- =========================================================
local f4WasDown = false

hook.Add("Think", "BookDota_InfoF4Think", function()
    local down = input.IsKeyDown(KEY_F4)
    if down and not f4WasDown then
        local f = _G._BookDotaInfoFrame
        local capturing = false
        if IsValid(f) then
            if f._oldOnKeyCode ~= nil then capturing = true end
        end
        if not capturing then
            if IsValid(infoFrame) then
                infoFrame:Remove(); infoFrame = nil
            else
                local focus = vgui.GetKeyboardFocus()
                local otherModal = IsValid(focus)
                    and focus ~= infoFrame
                    and not (IsValid(_G.BookDotaShopFrame) and (focus == _G.BookDotaShopFrame or focus:HasParent(_G.BookDotaShopFrame)))

                if not otherModal and not (vgui.CursorVisible() and IsValid(focus)) then
                    OpenInfoMenu()
                end
            end
        end
    end
    f4WasDown = down
end)