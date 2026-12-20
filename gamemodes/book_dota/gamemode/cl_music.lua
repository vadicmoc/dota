BOOK_DOTA = BOOK_DOTA or {}

-- Keep sound patches alive for the lifetime of the client session.
BookDotaMusic = BookDotaMusic or {}
BookDotaMusic.current = nil
BookDotaMusic.track = nil
BookDotaMusic.normalTrack = BookDotaMusic.normalTrack or nil
BookDotaMusic.normalBaseVolume = BookDotaMusic.normalBaseVolume or 0.5
BookDotaMusic.darkMoonActive = BookDotaMusic.darkMoonActive or false
BookDotaMusic.darkMoonSound = BookDotaMusic.darkMoonSound or nil

local DARK_MOON_TRACK = "thisservesapurpose.mp3"
local DARK_MOON_BASE_VOLUME = 0.75

-- r_3dsky is clientside. Remember each player's original setting so Dark Moon
-- can disable the 3D skybox temporarily and restore the exact prior value.
local originalR3DSky = nil

local function SetDarkMoonSky(enabled)
    local skyCVar = GetConVar("r_3dsky")
    if not skyCVar then return end

    if enabled then
        if originalR3DSky == nil then
            originalR3DSky = skyCVar:GetString()
        end

        if skyCVar:GetString() ~= "0" then
            RunConsoleCommand("r_3dsky", "0")
        end
    elseif originalR3DSky ~= nil then
        RunConsoleCommand("r_3dsky", originalR3DSky)
        originalR3DSky = nil
    end
end

-- Client music volume (0..1), persisted in data/.
local VOLUME_CVAR = CreateClientConVar("bookdota_music_volume", "0.5", true, false,
    "Music volume multiplier (0 = muted, 1 = full)")

local function GetUserVolume()
    return math.Clamp(VOLUME_CVAR:GetFloat(), 0, 1)
end

local function StopPatch(patch, fadeTime)
    if not patch then return end

    if fadeTime and fadeTime > 0 and patch.ChangeVolume then
        patch:ChangeVolume(0, fadeTime)
        timer.Simple(fadeTime + 0.1, function()
            if patch then patch:Stop() end
        end)
    else
        patch:Stop()
    end
end

local function PlayNormalTrack(track, volume)
    if BookDotaMusic.current then
        StopPatch(BookDotaMusic.current)
        BookDotaMusic.current = nil
    end

    BookDotaMusic.track = track

    if not track or track == "" or not IsValid(LocalPlayer()) then return end

    local snd = CreateSound(LocalPlayer(), track)
    if not snd then
        print("[Dota] CreateSound failed for:", track)
        return
    end

    BookDotaMusic.normalBaseVolume = math.Clamp(tonumber(volume) or 0.5, 0, 1)
    snd:PlayEx(math.Clamp(BookDotaMusic.normalBaseVolume * GetUserVolume(), 0, 1), 100)
    BookDotaMusic.current = snd
end

local function StartDarkMoonMusic()
    if BookDotaMusic.darkMoonActive then
        SetDarkMoonSky(true)
        return
    end
    BookDotaMusic.darkMoonActive = true
    SetDarkMoonSky(true)

    -- Fade out the regular gamemode track without losing its identity.
    if BookDotaMusic.current then
        StopPatch(BookDotaMusic.current, 1.5)
        BookDotaMusic.current = nil
    end

    if not IsValid(LocalPlayer()) then return end

    local snd = CreateSound(LocalPlayer(), DARK_MOON_TRACK)
    if not snd then
        print("[Dota] CreateSound failed for Dark Moon track:", DARK_MOON_TRACK)
        return
    end

    snd:PlayEx(0, 100)
    snd:ChangeVolume(DARK_MOON_BASE_VOLUME * GetUserVolume(), 1.5)
    BookDotaMusic.darkMoonSound = snd
end

local function StopDarkMoonMusic()
    if not BookDotaMusic.darkMoonActive then
        SetDarkMoonSky(false)
        return
    end
    BookDotaMusic.darkMoonActive = false
    SetDarkMoonSky(false)

    if BookDotaMusic.darkMoonSound then
        StopPatch(BookDotaMusic.darkMoonSound, 1.5)
        BookDotaMusic.darkMoonSound = nil
    end

    -- Resume the latest regular track selected by the server.
    PlayNormalTrack(BookDotaMusic.normalTrack, BookDotaMusic.normalBaseVolume)
end

local function ApplyVolume()
    local volume = GetUserVolume()

    if BookDotaMusic.darkMoonActive then
        if BookDotaMusic.darkMoonSound and BookDotaMusic.darkMoonSound.ChangeVolume then
            BookDotaMusic.darkMoonSound:ChangeVolume(DARK_MOON_BASE_VOLUME * volume, 0)
        end
        return
    end

    local snd = BookDotaMusic.current
    if snd and snd.ChangeVolume then
        snd:ChangeVolume(BookDotaMusic.normalBaseVolume * volume, 0)
    end
end

cvars.AddChangeCallback("bookdota_music_volume", ApplyVolume, "BookDota_MusicVolume")

net.Receive("BookDota_PlayMusic", function()
    local track = net.ReadString()
    local volume = net.ReadFloat()

    -- Always remember the server's latest normal track, including phase changes
    -- that happen while Dark Moon is active.
    BookDotaMusic.normalTrack = track
    BookDotaMusic.normalBaseVolume = math.Clamp(tonumber(volume) or 0.5, 0, 1)

    if BOOK_DOTA.MenuOpen then
        BOOK_DOTA.Menu_SavedTrack = track
        BOOK_DOTA.Menu_SavedVolume = volume
        return
    end

    if BookDotaMusic.darkMoonActive then
        return
    end

    PlayNormalTrack(track, volume)
end)

net.Receive("BookDota_DarkMoonMusic", function()
    local enabled = net.ReadBool()
    if enabled then
        StartDarkMoonMusic()
    else
        StopDarkMoonMusic()
    end
end)

-- Covers clients that join while Dark Moon is already enabled.
hook.Add("InitPostEntity", "BookDota_DarkMoonMusic_InitialState", function()
    if GetGlobalBool("BookDota_DarkMoon", false) then
        StartDarkMoonMusic()
    end
end)

hook.Add("ShutDown", "BookDota_StopMusic", function()
    if BookDotaMusic.current then
        BookDotaMusic.current:Stop()
        BookDotaMusic.current = nil
    end
    if BookDotaMusic.darkMoonSound then
        BookDotaMusic.darkMoonSound:Stop()
        BookDotaMusic.darkMoonSound = nil
    end
end)
