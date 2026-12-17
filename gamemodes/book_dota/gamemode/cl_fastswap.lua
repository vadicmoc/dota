BOOK_DOTA = BOOK_DOTA or {}

-- Создаём ConVar для сохранения настройки (по дефолту 0)
CreateClientConVar("bookdota_fast_swap", "0", true, false, "Если включено, колесо мыши сразу меняет оружие.")

-- Хук на перебор колёсиком
hook.Add("PlayerBindPress", "BookDota_FastWeaponSwap", function(ply, bind, pressed)
    -- Проверяем, включена ли настройка
    if not GetConVar("bookdota_fast_swap"):GetBool() then return end
    
    -- Проверяем, что нажимает именно наш игрок
    if ply ~= LocalPlayer() then return end
    if not pressed then return end
    
    -- Не работать в меню/чате
    if vgui.CursorVisible() and IsValid(vgui.GetKeyboardFocus()) then return end
    if ply:GetNWBool("InLobby", false) then return end

    local t = ply:Team()
    if t ~= 2 and t ~= 3 then return end

    -- Перехватываем скролл
    if bind == "invnext" then
        -- Вызываем быстрый свап вправо (вперед) с показом меню
        if BOOK_DOTA.FastSwapWithMenu then
            BOOK_DOTA:FastSwapWithMenu(1)
        end
        return true -- Блокируем стандартное меню выбора (чтобы не дублировалось)
    elseif bind == "invprev" then
        -- Вызываем быстрый свап влево (назад) с показом меню
        if BOOK_DOTA.FastSwapWithMenu then
            BOOK_DOTA:FastSwapWithMenu(-1)
        end
        return true -- Блокируем стандартное меню выбора
    end
end)