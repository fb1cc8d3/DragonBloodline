-- Dragon Bloodline : la radio du Creux (0.10.0), côté serveur (et solo). Partie commune, programme et textes :
-- shared/DragonBloodline/DBL_Radio.lua.
--
-- En multijoueur, les fichiers de server/ tournent aussi chez les joueurs : ce fichier s'arrête tout de suite chez eux.
-- La radio du jeu ne diffuse que depuis le serveur : chaque ligne part à tous les joueurs (ZomboidRadio.SendTransmission
-- -> GameServer.sendIsoWaveSignal), et chacun la distribue à ses propres appareils réglés sur la fréquence (vérifié avec
-- jdis.py pour la balise de Knox Visitor, KV_BeaconServer.lua, jeu 42.22.2).
--
-- 1. La fréquence des familles : à l'événement OnLoadRadioScripts (le serveur et le solo, à chaque chargement d'un
--    monde, ZomboidRadio.Init), une DynamicRadioChannel (nom, 27200 kHz, ChannelCategory.Amateur, uuid fixe) est
--    ajoutée par RadioScriptManager.AddChannel(chaîne, false), qui ne fait rien si la fréquence est prise : on relit
--    la chaîne par getRadioChannel(uuid). Pas de chaîne si l'option « La radio du Creux » est décochée.
-- 2. Earl : à chaque heure de jeu (EveryHours), s'il doit parler à cette heure (Radio.bulletin) et que la chaîne n'a
--    pas d'émission en cours, une émission (RadioBroadCast) de ses lignes. Après la dernière ligne, la chaîne n'a plus
--    d'émission (RadioChannel.update).
-- 3. L'AEBS : le bulletin horaire du jeu est rempli par WeatherChannel.FillBroadcast (media/lua/server/radio/
--    ISWeatherChannel.lua, appelée par DynamicRadio.OnEveryHour). On l'enveloppe une fois, à OnLoadRadioScripts
--    (tout le Lua est chargé) : le bulletin du jeu, puis notre ligne si un dragon sauvage est passé dans les 2 dernières
--    heures de jeu (Radio.AEBS_MAX_H) et qu'on ne l'a pas encore dit. Les passages viennent de DBL_Server.lua
--    (Sim.listener.changed -> RS.onChanged) et sont gardés dans les données de la partie (DBL.store().radioSeen).

if isClient() then return end

require "DragonBloodline/DBL_Core"
require "DragonBloodline/DBL_Radio"

local DBL = DragonBloodline
local Radio = DBL.Radio

DBL.RadioServer = DBL.RadioServer or {}
local RS = DBL.RadioServer

RS.channel = nil
RS.broadcasts = 0
RS.aebsWrapped = false

local function log(msg) DBL.log("radio: " .. msg) end

-- ---------------------------------------------------------------- 1. la chaîne
function RS.registerChannel(scriptManager)
    RS.channel = nil
    if not Radio.on() then
        log("option off: no families' frequency")
        return nil
    end
    local ch = DynamicRadioChannel.new(Radio.text(Radio.CHANNEL_KEY), Radio.FREQ, ChannelCategory.Amateur, Radio.UUID)
    scriptManager:AddChannel(ch, false)
    RS.channel = scriptManager:getRadioChannel(Radio.UUID)
    if RS.channel then
        log("families' frequency 27.2 MHz registered (" .. Radio.UUID .. ")")
    else
        log("27.2 MHz already used by another channel: no families' frequency")
    end
    return RS.channel
end

-- ---------------------------------------------------------------- 2. Earl
function RS.makeBroadcast(keys)
    RS.broadcasts = RS.broadcasts + 1
    local bc = RadioBroadCast.new("DBL-FAM-" .. tostring(RS.broadcasts), -1, -1)
    for _, k in ipairs(keys) do
        local c = (k == Radio.WHISTLE_KEY or k == "IGUI_DBL_Earl_Static") and Radio.COLOR_WHISTLE or Radio.COLOR_EARL
        bc:AddRadioLine(RadioLine.new(Radio.text(k), c[1], c[2], c[3]))
    end
    return bc
end

-- Rend vrai si une émission d'Earl vient d'être posée.
function RS.earl()
    local ch = RS.channel
    if ch == nil then return false end
    local gt = getGameTime()
    local keys, ph = Radio.bulletin(gt:getNightsSurvived(), gt:getHour())
    if keys == nil or ch:getAiringBroadcast() ~= nil then return false end
    ch:setAiringBroadcast(RS.makeBroadcast(keys))
    log(string.format("Earl on air (%s, day %d, %d h, %d line(s))", ph, gt:getNightsSurvived(), gt:getHour(), #keys))
    return true
end

function RS.everyHour()
    local ok, err = pcall(RS.earl)
    if not ok then DBL.logError("radio", "radio error: " .. tostring(err)) end
end

-- ---------------------------------------------------------------- 3. l'AEBS
-- Un dragon a changé d'état (DBL_Server.lua, Sim.listener.changed) : un sauvage en vol est un passage.
-- 0.10.1 : un passage n'est dit qu'une fois. Avant, chaque changement d'état en vol (atterrissage, décollage après son
-- repos…) remettait « déjà dit » à faux, et le bulletin suivant redisait la ligne (relecture du 2026-12-06). Le même
-- sauvage (même numéro) garde « déjà dit » jusqu'à ce qu'il reparte au loin (« away ») : le passage suivant sera dit.
-- 0.10.6 : « déjà dit » est gardé pour chaque sauvage (st.radioTold, par clé « d<numéro> », vidé à son départ au
-- loin). Avant, seul le dernier passage était gardé : avec deux sauvages en vol, A dit, puis un changement d'état de B,
-- puis un de A, et le bulletin suivant redisait A (relecture du 2026-12-18). Le passage pas encore dit d'un autre
-- sauvage n'est pas remplacé par celui d'un sauvage déjà dit : il reste à dire.
-- 0.10.7 : une partie sauvegardée par la 0.10.6 au plus tôt a radioTold ; une partie plus ancienne n'a que le dernier
-- passage (radioSeen) : s'il a été dit et que son sauvage vole encore, il est repris dans radioTold au premier
-- changement d'état (sinon, B passant puis A changeant d'état, A était redit une fois).
local function toldKey(d)
    return d.id ~= nil and ("d" .. tostring(d.id)) or nil
end

function RS.onChanged(d)
    if not d or not d.wild then return end
    local st = DBL.store()
    local seen = st.radioSeen
    local k = toldKey(d)
    if st.radioTold == nil and seen ~= nil and seen.id ~= nil and seen.told == true and not seen.ended then
        st.radioTold = { ["d" .. tostring(seen.id)] = true }
    end
    if not Radio.WILD_FLIGHT[d.state] then
        if d.state == "away" then
            if seen and seen.id ~= nil and seen.id == d.id then seen.ended = true end
            if k and st.radioTold then st.radioTold[k] = nil end
        end
        return
    end
    -- (0.10.1 : le dernier passage seul ; 0.10.6 : chaque sauvage ; 0.10.7 : une partie de la 0.10.5 reprise plus haut)
    local told = k ~= nil and st.radioTold ~= nil and st.radioTold[k] == true
    if told and seen ~= nil and seen.id ~= d.id and seen.told ~= true then return end
    st.radioSeen = { id = d.id, x = d.x, y = d.y, h = DBL.hours(), told = told }
end

-- Ce sauvage a été dit : noté pour lui (et les sauvages qui n'existent plus sont oubliés).
local function markTold(id)
    if id == nil then return end
    local st = DBL.store()
    st.radioTold = st.radioTold or {}
    local gone = {}
    for key in pairs(st.radioTold) do
        if st.dragons == nil or st.dragons[key] == nil then gone[#gone + 1] = key end
    end
    for _, key in ipairs(gone) do st.radioTold[key] = nil end
    st.radioTold["d" .. tostring(id)] = true
end

-- La ligne du bulletin de l'AEBS, s'il y a un passage récent pas encore dit. Rend vrai si elle a été ajoutée.
function RS.aebsLine(bc)
    if not Radio.on() then return false end
    local seen = DBL.store().radioSeen
    if not seen or seen.told then return false end
    if DBL.hours() - (tonumber(seen.h) or -1e9) > Radio.AEBS_MAX_H then return false end
    local minX, minY, maxX, maxY = Radio.mapBounds()
    local zoneKey = minX and Radio.zoneKey(seen.x, seen.y, minX, minY, maxX, maxY) or "AEBS_zone_name_c"
    local key = Radio.AEBS_KEYS[ZombRand(#Radio.AEBS_KEYS) + 1]
    local c = Radio.COLOR_AEBS
    local line = RadioLine.new(Radio.text(key, zoneKey), c[1], c[2], c[3])
    -- 0.10.19 : juste après l'intro du bulletin, pas à la fin : le jeu remplace le bulletin à chaque heure de jeu (37,5 s
    -- réelles avec des journées de 15 min) et le sien fait 7 à 9 lignes de 1,5 à 5 s (mesuré le 2026-12-22) ; en
    -- dernier, la ligne pouvait être coupée, et le passage était pourtant noté dit. Sans la liste des lignes : à la fin.
    local inserted = pcall(function() bc:getLines():add(1, line) end)
    if not inserted then
        if type(WeatherChannel) == "table" and type(WeatherChannel.AddFuzz) == "function" then
            pcall(WeatherChannel.AddFuzz, { r = c[1], g = c[2], b = c[3] }, bc)
        end
        bc:AddRadioLine(line)
    end
    seen.told = true
    -- 0.10.7 : pas pour un sauvage déjà reparti au loin. Le bulletin (une fois par heure de jeu, 150 s) tombe le plus
    -- souvent après la fin du passage (30 s) : la 0.10.6 le notait alors « déjà dit » au loin, et son passage suivant
    -- n'était jamais dit (relecture du 2026-12-18).
    if not seen.ended then markTold(seen.id) end
    log(string.format("AEBS line (%s, %s) for a wild dragon seen at %.0f,%.0f", key, zoneKey, seen.x, seen.y))
    return true
end

function RS.wrapAebs()
    if RS.aebsWrapped then return end
    if type(WeatherChannel) ~= "table" or type(WeatherChannel.FillBroadcast) ~= "function" then
        log("no AEBS bulletin (WeatherChannel.FillBroadcast not found)")
        return
    end
    local orig = WeatherChannel.FillBroadcast
    WeatherChannel.FillBroadcast = function(gameTime, bc)
        orig(gameTime, bc)
        local ok, err = pcall(RS.aebsLine, bc)
        if not ok then DBL.logError("radio", "AEBS line error: " .. tostring(err)) end
    end
    RS.aebsWrapped = true
    log("AEBS bulletin hooked")
end

-- ---------------------------------------------------------------- événements du jeu
function RS.onLoadRadioScripts(scriptManager, isNewGame)
    local ok, err = pcall(RS.registerChannel, scriptManager)
    if not ok then DBL.logError("radio", "radio channel error: " .. tostring(err)) end
    ok, err = pcall(RS.wrapAebs)
    if not ok then DBL.logError("radio", "AEBS hook error: " .. tostring(err)) end
end

-- 0.10.20 : les bornes de la carte cherchées au démarrage, pas au premier passage dit (balayage de la grille : 0,13 à
-- 0,45 s mesurées en 42.23.0 ; le serveur s'arrêtait d'autant). Pas pendant le chargement (OnLoadRadioScripts) : la
-- grille n'y a pas encore toutes ses cellules (mesuré sur un serveur dédié 42.23.0 : bornes jusqu'à la cellule 55 au
-- lieu de 62), et ces bornes fausses auraient été gardées.
function RS.findBounds()
    if DBL.mode() == "client" then return end
    Radio.bounds = nil
    local t0 = getTimestampMs()
    local ok, x0, y0, x1, y1 = pcall(Radio.mapBounds)
    log(string.format("map bounds %s,%s -> %s,%s (%s, %d ms)", tostring(ok and x0), tostring(y0), tostring(x1),
        tostring(y1), Radio.bounds and "kept" or "not kept", getTimestampMs() - t0))
end

Events.OnLoadRadioScripts.Add(RS.onLoadRadioScripts)
function RS.onGameStart() if DBL.mode() == "sp" then RS.findBounds() end end
Events.OnServerStarted.Add(RS.findBounds)
Events.OnGameStart.Add(RS.onGameStart)
Events.EveryHours.Add(RS.everyHour)
