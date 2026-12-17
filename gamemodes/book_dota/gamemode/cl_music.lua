BOOK_DOTA = BOOK_DOTA or {}

-- Храним в глобальной таблице, чтобы GC не удалил звук
BookDotaMusic = BookDotaMusic or {}
BookDotaMusic.current = nil
BookDotaMusic.track = nil

-- =========================================================
-- Клиентская громкость музыки (0..1). Сохраняется в data/.
-- Серверная громкость (volume из net) умножается на эту.
-- =========================================================
local VOLUME_CVAR = CreateClientConVar("bookdota_music_volume", "0.5", true, false,
    "Music volume multiplier (0 = muted, 1 = full)")

local function GetUserVolume()
    local v = VOLUME_CVAR:GetFloat()
    if v < 0 then v = 0 end
    if v > 1 then v = 1 end
    return v
end

-- Храним «базовую» громкость трека, чтобы пересчитывать при изменении ползунка
BookDotaMusic.baseVolume = BookDotaMusic.baseVolume or 0.5

local function ApplyVolume()
    local snd = BookDotaMusic.current
    if not snd then return end
    local vol = math.Clamp(BookDotaMusic.baseVolume * GetUserVolume(), 0, 1)
    -- PlayEx перезапускает звук, поэтому используем ChangeVolume (если доступно)
    if snd.ChangeVolume then
        snd:ChangeVolume(vol, 0)
    else
        -- fallback: перезапуск с новой громкостью
        snd:Stop()
        snd:PlayEx(vol, 100)
    end
end

-- Пересчёт при изменении ползунка в меню/консоли
cvars.AddChangeCallback("bookdota_music_volume", function()
    ApplyVolume()
end, "BookDota_MusicVolume")

net.Receive("BookDota_PlayMusic", function()
    local track  = net.ReadString()
    local volume = net.ReadFloat()

    if BOOK_DOTA.MenuOpen then 
        BOOK_DOTA.Menu_SavedTrack = track
        BOOK_DOTA.Menu_SavedVolume = volume
        return 
    end

    -- Останавливаем предыдущую
    if BookDotaMusic.current then
        BookDotaMusic.current:Stop()
        BookDotaMusic.current = nil
    end

    if track == "" or not track or not IsValid(LocalPlayer()) then -- <-- ДОБАВЛЕНА ПРОВЕРКА
        BookDotaMusic.track = nil
        return
    end
	
    local snd = CreateSound(LocalPlayer(), track)
    if not snd then
        print("[Dota] CreateSound failed for:", track)
        return
    end

    BookDotaMusic.baseVolume = math.Clamp(volume or 0.5, 0, 1)
    local finalVol = math.Clamp(BookDotaMusic.baseVolume * GetUserVolume(), 0, 1)

    snd:PlayEx(finalVol, 100)
    BookDotaMusic.current = snd
    BookDotaMusic.track = track
end)
hook.Add("ShutDown", "BookDota_StopMusic", function()
    if BookDotaMusic.current then
        BookDotaMusic.current:Stop()
        BookDotaMusic.current = nil
    end
end)