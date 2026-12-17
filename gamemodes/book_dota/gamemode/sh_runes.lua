BOOK_DOTA = BOOK_DOTA or {}

BOOK_DOTA.Runes = {
    LIFETIME = 90, -- сек до автоудаления, если никто не подобрал
    TYPES = {
        haste  = { id = "haste",  name = "Haste",         color = Color(255, 60, 60),  duration = 20 },
        regen  = { id = "regen",  name = "Regeneration",  color = Color(60, 255, 100),  duration = 10 },
        arcane = { id = "arcane", name = "Arcane",        color = Color(255, 36, 255), duration = 0  },
        dd     = { id = "dd",     name = "Double Damage", color = Color(120, 220, 255),   duration = 20 },
        bounty = { id = "bounty", name = "Bounty",        color = Color(255, 160, 15),  duration = 0  },
        invis  = { id = "invis",  name = "Invisibility",  color = Color(150, 50, 150), duration = 15 },
		illusion = { id = "illusion", name = "Illusion", color = Color(248, 255, 15), duration = 0, illusionCount = 2, illusionLife = 10, invulnTime = 0.15 },
    },
}

BOOK_DOTA.RuneTypeList = { "haste", "regen", "arcane", "dd", "bounty", "invis", "illusion" }