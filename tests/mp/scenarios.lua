

-- Scénarios multijoueur de Dragon Bloodline (docs/multijoueur.md § 8). Les observations ne lisent pas le code
-- du mod : positions des dragons d'après les appels à Render3DItem de chaque client (et les points de MODEL),
-- joueurs, blessures, feux, zombies et sons d'après les objets simulés, messages d'après le journal du réseau
-- (noms du tableau des messages du plan, § 4). Seuls les dragons du serveur sont lus dans son ModData
-- (« DragonBloodline ».dragons, la vérité que le plan garde sur le serveur), pour les comparer aux images.
local Strict = require("strict")
local U = require("util")
local Harness = require("harness")
local Stubs = require("pz_stubs")

-- Tolérances (à ajuster ici si besoin)
local TOL = {
    sameDragon = 1.5,      -- écart horizontal au plus entre deux clients qui dessinent le même dragon (cases)
    sameDragonDz = 1.0,    -- … et en hauteur (étages)
    serverGap = 2.5,       -- écart au plus entre l'image d'un client et la position du serveur (interpolée)
    seatDz = 0.3,          -- hauteur d'un joueur monté vu par un autre client, par rapport à la selle dessinée
    seatDh = 1.3,          -- distance horizontale au plus entre un monté et la selle dessinée
    visible = 0.97,        -- part des images où un monté distant doit être dans le monde
    invisibleRun = 0.35,   -- durée au plus d'une disparition (s)
    heightOk = 0.97,       -- part des images où la hauteur doit être juste
    pose = 0.97,           -- 0.10.22 : part des images où la copie d'un monté doit avoir la pose de cavalier
    riderPin = 0.05,       -- cavalier sur la selle de son image (cases)
    fall = 0.5,            -- chute au plus d'un joueur côté client (étages)
}

local NET = "DragonBloodline"
local KEY = { up = 200, down = 208, action = 203, fire = 205 }

local function say(fmt, ...) print("   | " .. string.format(fmt, ...)) end

local function nearest(list, x, y)
    local best, bd = nil, 1e9
    for _, d in ipairs(list or {}) do
        local dd = U.dist2(d.x, d.y, x, y)
        if dd < bd then best, bd = d, dd end
    end
    return best, bd
end

local function flying(d) return d.z >= 1.5 end

local function diff(now, before)
    local seen, out = {}, {}
    for _, w in ipairs(before) do seen[w] = true end
    for _, w in ipairs(now) do if not seen[w] then table.insert(out, w) end end
    return out
end

local function has(list, pattern)
    for _, w in ipairs(list) do if w:find(pattern) then return true end end
    return false
end

return function(opts)
    local here = opts.here
    local overrides = {}
    if not opts.real then
        overrides["shared/DragonBloodline/DBL_ModelData.lua"] = here .. "/fixtures/DBL_ModelData.lua"
        overrides["shared/DragonBloodline/DBL_SpriteData.lua"] = here .. "/fixtures/DBL_SpriteData.lua"
        for _, f in ipairs({ "massif", "elance", "belier" }) do      -- formes des robes (0.4.3) : vraies données seulement
            overrides["shared/DragonBloodline/DBL_ModelData_" .. f .. ".lua"] = here .. "/fixtures/sans_forme.lua"
            overrides["shared/DragonBloodline/DBL_SpriteData_" .. f .. ".lua"] = here .. "/fixtures/sans_forme.lua"
        end
    end
    local H = Harness.new({
        seed = opts.seed, verbose = opts.verbose, modRoot = opts.root, overrides = overrides, patches = opts.patches,
        latency = opts.latency, jitter = opts.jitter, shuffle = opts.shuffle, game = opts.game,
        -- Progression = false : les scénarios du plan multijoueur (0 à i2) vérifient le comportement de la 0.3
        -- (option désactivée = tout permis) ; les scénarios de la 0.4 (j à o) l'activent
        sandbox = { DragonBloodline = { WildDragons = 1, PassHours = 0.25, AttackChance = 0, AttackDamage = 1.0,
                                        RidersAreSafe = true, FlightSpeed = 1.0, BreathBurns = true, GroundFires = true,
                                        Progression = false, SkillXP = 1.0, BreathCharges = 3,
                                        BreathRechargeMinutes = 20, BreathMaxZombies = 6, Robes = false,
                                        -- 0.5 : besoins neutres pour les scénarios d'avant (les scénarios des besoins les activent)
                                        HungerRate = 0, DragonDamage = 0, BondRate = 1.0, Mood = false, DragonCanDie = false, FeedOthers = false } },
    })
    local function sandbox(k, v)
        local t = U.deepcopy(H.sandbox.DragonBloodline)
        t[k] = v
        H:setSandbox("DragonBloodline", t)
    end

    print(string.format("== banc multijoueur : %s ; données %s ; graine %d ; latence %d+%d ms%s", opts.root,
        opts.real and "du mod" or "tests/fixtures", opts.seed, H.net.latency, H.net.jitter,
        H.net.shuffle and ", paquets mélangés" or ""))
    local S = H:startServer()
    -- 0.5 : le lien du propriétaire avec son dragon (sur le serveur) ; un passager demande 60. Sans effet sur le mod
    -- de référence de l'autotest (ses dragons n'ont pas de lien).
    local function setBond(id, v)
        local sd = S.modData.DragonBloodline and S.modData.DragonBloodline.dragons["d" .. tostring(id)]
        if sd and type(sd.bond) == "table" and sd.owner ~= nil then
            sd.bond[sd.owner] = v
            return true
        end
        return false
    end
    local A = H:connect("A", { id = 3, user = "joueurA", x = 100.5, y = 100.5, z = 0, trait = true, coopHost = true })
    local B = H:connect("B", { id = 7, user = "joueurB", x = 104.5, y = 100.5, z = 0 })
    local C = H:connect("C", { id = 12, user = "joueurC", x = 100.5, y = 106.5, z = 0 })
    local CL = { A, B, C }
    local function sp(c) return S.players[c.spec.id] end
    local function lp(c) return c.localPlayer end
    local function seated(c) local p = lp(c); return p._sit and p._vars.DBL_Riding == true end
    local function riding(v) return v == true or v == "true" end
    -- 0.10.22 : pose de cavalier d'une copie, comme le jeu choisit son nœud d'animation : assise (sitonground*),
    -- DBL_Riding ; debout (idle, movement…), DBL_RideCopy (media/AnimSets/player/*/DBL_RideCopy_*.xml)
    local function ridePose(r)
        if r._sit then return riding(r._vars.DBL_Riding) end
        return riding(r._vars.DBL_RideCopy)
    end

    -- sondes communes : dernière image avec des flammes du souffle (quads additifs) chez chaque client
    H:onFrame(function(p, f)
        if f.quads21 > 0 then p.lastFireDraw = f.t; p.fireFrames = (p.fireFrames or 0) + 1 end
    end)

    local ctx = {}
    local function seatMsgs(since, where)
        return H.net:find({ dir = "S>C", cmd = "seat", since = since, delivered = true,
                            where = function(e) return type(e.args) == "table" and (not where or where(e.args)) end })
    end
    local function dragonId()
        if ctx.dragonId then return ctx.dragonId end
        H:fail("identifiant du dragon de A inconnu : aucun message « seat » avec r = " .. A.spec.id .. " reçu (plan § 4)")
    end
    local function doubles(p, t0, t1)
        local list = {}
        for _, s in ipairs(p.sounds) do if s.t >= t0 and s.t <= t1 then table.insert(list, s) end end
        local out = {}
        for i = 1, #list do
            for j = i + 1, #list do
                local a, b = list[i], list[j]
                if b.t - a.t > 250 then break end
                if a.name == b.name and U.dist2(a.x, a.y, b.x, b.y) < 6 then
                    table.insert(out, string.format("%s deux fois en %d ms (%s puis %s) à %.2f s", a.name,
                        math.floor(b.t - a.t), a.how, b.how, a.t / 1000))
                end
            end
        end
        return out
    end
    local function noDoubles(list, t0, t1, what)
        for _, c in ipairs(list) do
            local d = doubles(c, t0, t1)
            H:check(#d == 0, string.format("son en double chez %s %s : %s (emitter:playSound est déjà relayé aux voisins ; "
                .. "en MP, jouer en local avec playSoundImpl, R3 §4)", c.name, what, d[1] or ""))
        end
    end
    local function serverFiresSince(t)
        local out = {}
        for _, f in ipairs(H.serverFires) do if f.t >= t and not f.refused then table.insert(out, f) end end
        return out
    end
    local function drawnNear(c, x, y, maxd)
        local d, dd = nearest(c.frame.dragons, x, y)
        if d and dd <= (maxd or 8) then return d, dd end
        return nil, dd
    end

    -- ================================================================ scénarios
    local SC = {}

    SC[#SC + 1] = { id = "0", title = "connexion : chargement, hello et réponse du serveur", fn = function()
        local probs = {}
        for k in pairs(H.syntaxProblems) do table.insert(probs, k) end
        table.sort(probs)
        H:check(#probs == 0, "syntaxe inconnue de Kahlua (Lua 5.1) : " .. table.concat(probs, " ; "))
        for k in pairs(S.requireMissing) do
            if k:find("client/", 1, true) then H:fail("le serveur demande un module de client/ : " .. k) end
        end
        H:run(3)
        local srvFiles = U.listLua(H.modRoot .. "/server")
        say("fichiers : serveur %d (server/ : %d), client %d", #S.files, #srvFiles, #A.files)
        for _, c in ipairs(CL) do
            local lost = H.net:find({ dir = "C>S", from = c.name, module = NET, where = function(e)
                return e.status == H.net.LOST_AT_CREATE end })
            if #lost > 0 then
                H:fail(string.format("le client %s a envoyé « %s » pendant OnCreatePlayer : dans le vrai jeu, cette commande "
                    .. "n'arrive pas au serveur (essai multijoueur local du 05/12/2026, « hello » perdu 5 fois sur 5) ; "
                    .. "l'envoyer au premier tick", c.name, tostring(lost[1].cmd)))
            end
            local hello = H.net:find({ dir = "C>S", from = c.name, cmd = "hello", module = NET })
            if #hello == 0 then
                local sent = H.net:find({ dir = "C>S", from = c.name })
                H:fail(string.format("le client %s n'a jamais envoyé « hello » au serveur (plan § 4 : au premier tick après la création du joueur, "
                    .. "module %s) ; commandes envoyées par %s : %s%s", c.name, NET, c.name,
                    #sent > 0 and (#sent .. ", dont " .. tostring(sent[1].cmd)) or "aucune",
                    #srvFiles == 0 and " ; il n'y a aucun fichier dans server/" or ""))
            end
            local snap = H.net:find({ dir = "S>C", to = c.name, cmd = "snap", delivered = true })
            if #snap == 0 then
                H:fail(string.format("le serveur n'a jamais répondu à « hello » de %s (pas de « snap » reçu) ; gestionnaires "
                    .. "OnClientCommand sur le serveur : %d ; fichiers exécutés sur le serveur : %s", c.name,
                    #(S.handlers.OnClientCommand or {}), table.concat(S.files, ", ")))
            end
            say("%s : hello %s, snap reçu après %.0f ms", c.name, U.dump(hello[1].args, 2), snap[1].at - hello[1].t)
        end
        return "trois clients connectés, hello → snap"
    end }

    SC[#SC + 1] = { id = "a", title = "tous voient le même dragon sauvage, au même endroit, pendant son vol", fn = function()
        sandbox("WildDragons", 1); sandbox("AttackChance", 0); sandbox("PassHours", 0.25)
        local rec = { A = {}, B = {}, C = {} }
        local track = {}
        local fr = H:onFrame(function(p, f)
            local ds, all = {}, {}
            for _, d in ipairs(f.dragons) do
                table.insert(all, { x = d.x, y = d.y, z = d.z })
                if flying(d) then table.insert(ds, { x = d.x, y = d.y, z = d.z }) end
            end
            table.insert(rec[p.name], { t = f.t, px = p.localPlayer._x, py = p.localPlayer._y, ds = ds, all = all })
        end)
        local st = H:onServerTick(function()
            local ds = {}
            for _, d in ipairs(H:serverDragons()) do
                if d.state ~= "away" then table.insert(ds, { id = d.id, x = d.x, y = d.y, z = d.z or 0 }) end
            end
            table.insert(track, { t = H.now, ds = ds })
        end)
        local function enough()
            local lastDraw = 0
            for _, n in ipairs({ "A", "B", "C" }) do
                local k = 0
                for _, s in ipairs(rec[n]) do if #s.ds > 0 then k = k + 1; lastDraw = math.max(lastDraw, s.t) end end
                if k < 60 then return false end
            end
            return H.now - lastDraw > 3000
        end
        H:runUntil(enough, 300, 1.0)
        H:removeProbe(fr); H:removeProbe(st)
        -- comparaisons entre clients (images à moins de 40 ms l'une de l'autre)
        local cmp, worst, missing = 0, nil, nil
        local seenBy = {}
        for _, X in ipairs({ "A", "B", "C" }) do
            seenBy[X] = 0
            for _, s in ipairs(rec[X]) do if #s.ds > 0 then seenBy[X] = seenBy[X] + 1 end end
        end
        for _, X in ipairs({ "A", "B", "C" }) do
            for _, Y in ipairs({ "A", "B", "C" }) do
                if X ~= Y then
                    local ys, j = rec[Y], 1
                    for _, sx in ipairs(rec[X]) do
                        if #sx.ds > 0 then
                            while j < #ys and ys[j + 1].t <= sx.t do j = j + 1 end
                            local sy = ys[j]
                            if ys[j + 1] and math.abs(ys[j + 1].t - sx.t) < math.abs(sy.t - sx.t) then sy = ys[j + 1] end
                            if sy and math.abs(sy.t - sx.t) <= 40 then
                                for _, dx in ipairs(sx.ds) do
                                    if U.dist2(sy.px, sy.py, dx.x, dx.y) <= 25 then
                                        local dy, dd = nearest(sy.ds, dx.x, dx.y)
                                        -- au passage du seuil « en vol » (z 1,5) pendant un atterrissage ou un décollage,
                                        -- Y peut déjà dessiner le dragon juste sous le seuil (ou X juste au-dessus) : ce
                                        -- n'est pas un dragon manquant si Y en dessine un tout près, sous le seuil
                                        local da, dda = nearest(sy.all or {}, dx.x, dx.y)
                                        local transition = (not dy) and da ~= nil and dda <= TOL.sameDragon * 3
                                            and (da.z < 1.5 + TOL.sameDragonDz)
                                        if not transition then cmp = cmp + 1 end
                                        if transition then
                                            -- comptée à part, sans écart
                                        elseif not dy then
                                            missing = missing or string.format("à %.2f s, %s dessine un dragon en vol en (%.1f, %.1f, z %.1f), "
                                                .. "à %.0f cases de %s, mais %s n'en dessine aucun", sx.t / 1000, X, dx.x, dx.y, dx.z,
                                                U.dist2(sy.px, sy.py, dx.x, dx.y), Y, Y)
                                        else
                                            local dz = math.abs(dy.z - dx.z)
                                            if not worst or dd > worst.dd then
                                                worst = { dd = dd, dz = dz, t = sx.t, X = X, Y = Y, a = dx, b = dy }
                                            end
                                            if dz > TOL.sameDragonDz and (not worst.dzBad) then worst.dzBad = dz end
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
        say("images avec un dragon en vol : A %d, B %d, C %d ; %d comparaisons", seenBy.A, seenBy.B, seenBy.C, cmp)
        H:check(cmp > 0, string.format("aucun dragon sauvage vu en vol par deux clients à la fois en %.0f s (A %d images, "
            .. "B %d, C %d)", H.now / 1000, seenBy.A, seenBy.B, seenBy.C))
        H:check(not missing, (missing or "") .. " : chaque client a ses propres dragons (R1 §5.1) ?")
        H:check(worst.dd <= TOL.sameDragon, string.format("à %.2f s, %s et %s dessinent le dragon à %.2f cases l'un de l'autre "
            .. "(%s : %.1f, %.1f ; %s : %.1f, %.1f ; au plus %.1f)", worst.t / 1000, worst.X, worst.Y, worst.dd,
            worst.X, worst.a.x, worst.a.y, worst.Y, worst.b.x, worst.b.y, TOL.sameDragon))
        H:check(not worst.dzBad, string.format("hauteur différente entre deux clients : %.2f étage", worst.dzBad or 0))
        -- comparaison avec le serveur (position interpolée entre deux tics)
        local srvMax, srvN = 0, 0
        for _, X in ipairs({ "A", "B", "C" }) do
            local k = 1
            for _, s in ipairs(rec[X]) do
                if #s.ds > 0 then
                    while k < #track and track[k + 1].t <= s.t do k = k + 1 end
                    local t1, t2 = track[k], track[k + 1]
                    if t1 and t2 and #t1.ds > 0 then
                        for _, d in ipairs(s.ds) do
                            local best = 1e9
                            for _, a in ipairs(t1.ds) do
                                local b2
                                for _, b in ipairs(t2.ds) do if b.id == a.id then b2 = b end end
                                local f = (s.t - t1.t) / math.max(1, t2.t - t1.t)
                                local x = b2 and (a.x + (b2.x - a.x) * f) or a.x
                                local y = b2 and (a.y + (b2.y - a.y) * f) or a.y
                                best = math.min(best, U.dist2(x, y, d.x, d.y))
                            end
                            srvN = srvN + 1
                            srvMax = math.max(srvMax, best)
                        end
                    end
                end
            end
        end
        if srvN > 0 then
            say("écart avec le serveur : au plus %.2f case(s) sur %d images", srvMax, srvN)
            H:check(srvMax <= TOL.serverGap, string.format("un client dessine le dragon à %.2f cases de sa position sur le serveur (au plus %.1f)",
                srvMax, TOL.serverGap))
        else
            say("dragons du serveur illisibles (ModData DragonBloodline.dragons) : pas de comparaison avec le serveur")
        end
        return string.format("%d comparaisons entre clients, écart max %.2f case(s)%s", cmp, worst.dd,
            srvN > 0 and string.format(", %.2f avec le serveur", srvMax) or "")
    end }

    SC[#SC + 1] = { id = "b", title = "un dragon sauvage attaque B (sans le trait)", fn = function()
        sandbox("AttackChance", 100); sandbox("WildDragons", 1); sandbox("PassHours", 0.25)
        H:setVehicle(A, true); H:setVehicle(C, true)          -- A et C à l'abri dans une voiture, à côté de B
        say("A et C en voiture à côté de B (%.1f, %.1f) : seul B peut être visé", lp(B)._x, lp(B)._y)
        local strikes, claw = 0, false
        local res = {}
        while strikes < 5 and not claw do
            local srv0, loc0, bump0 = Stubs.wounds(sp(B)), Stubs.wounds(lp(B)), lp(B)._bumpCount
            local hit = H:runUntil(function()
                return #Stubs.wounds(sp(B)) > #srv0 or #Stubs.wounds(lp(B)) > #loc0 or lp(B)._bumpCount > bump0
            end, 600, 0.1)
            H:check(hit, string.format("B n'a pas été attaqué en 600 s (AttackChance 100, B dehors) ; %d attaque(s) avant", strikes))
            strikes = strikes + 1
            local t0 = H.now
            H:run(0.6)
            local srvNew = diff(Stubs.wounds(sp(B)), srv0)
            local locNew = diff(Stubs.wounds(lp(B)), loc0)
            say("attaque %d à %.1f s : serveur %s ; client de B %s", strikes, t0 / 1000,
                #srvNew > 0 and table.concat(srvNew, ",") or "rien", #locNew > 0 and table.concat(locNew, ",") or "rien")
            if #srvNew == 0 and #locNew == 0 then
                H:fail(string.format("B renversé (setBumpType) mais blessé nulle part, ni sur le serveur ni chez lui"))
            end
            if #srvNew == 0 then
                H:run(2.5)
                H:fail(string.format("B blessé seulement sur son client (%s), rien sur le serveur : le serveur fait autorité sur le "
                    .. "BodyDamage, ces blessures sont effacées par sa synchro (après 2,5 s chez B : %s) ; blesser sur le serveur "
                    .. "puis sendDamage (R3 §3)", table.concat(locNew, ","),
                    #Stubs.wounds(lp(B)) > 0 and table.concat(Stubs.wounds(lp(B)), ",") or "rien"))
            end
            H:run(2.5)
            local after = Stubs.wounds(lp(B))
            for _, w in ipairs(srvNew) do
                local found = false
                for _, x in ipairs(after) do if x == w then found = true end end
                H:check(found, "blessure " .. w .. " du serveur absente chez B après 2,5 s (sendDamage ?)")
            end
            local kind = (has(srvNew, ":cut") or has(srvNew, ":scratch")) and "griffes" or "feu"
            if kind == "griffes" then
                claw = true
                H:check(lp(B)._bumpCount > bump0, "griffes : pas de renversement chez la victime (setBumpType sur le joueur LOCAL "
                    .. "de B, par son client ; le serveur ne joue pas d'animation, R3 §3.3)"
                    .. (sp(B)._bumpServer > 0 and " — setBumpType appelé sur la copie du serveur" or ""))
            else
                H:check((B.lastFireDraw or -1) >= t0 - 1000, "feu : pas de jet de flammes dessiné chez la victime B")
            end
            noDoubles({ B, C }, t0 - 5000, H.now, "pendant l'attaque")
            local halos = {}
            for _, h in ipairs(B.halos) do if h.t >= t0 - 3000 then table.insert(halos, h.kind .. h.text) end end
            say("   %s ; blessures persistantes chez B ; textes chez B : %s", kind, #halos > 0 and table.concat(halos, " ") or "aucun")
            table.insert(res, kind)
        end
        sandbox("AttackChance", 0)
        if not claw then say("pas de coup de griffes en %d attaques : renversement non vérifié", strikes) end
        H:setVehicle(A, false); H:setVehicle(C, false)
        return string.format("%d attaque(s) (%s), blessures du serveur gardées par B, %s", strikes, table.concat(res, ", "),
            claw and "renversement chez B" or "renversement non vérifié")
    end }

    SC[#SC + 1] = { id = "c", title = "A (dragonnier) appelle un dragon et monte", fn = function()
        sandbox("WildDragons", 0); sandbox("AttackChance", 0)
        local ds, readable = H:serverDragons()
        if readable then
            -- un dragon sauvage posé pour se reposer (jusqu'à 1,5 h de jeu = 225 s) empêcherait l'appel
            H:runUntil(function()
                for _, d in ipairs(H:serverDragons()) do if d.state ~= "away" then return false end end
                return true
            end, 300, 1.0)
        end
        H:setVehicle(A, false); H:setVehicle(C, false)      -- au cas où (b) s'est arrêté avant de les faire sortir
        H:teleport(A, 100.5, 100.5, 0); H:teleport(B, 104.5, 97.5, 0)
        H:walk(C, 110.5, 103.5)
        H:run(1)
        local t0 = H.now
        H:press(A, KEY.action)
        local landed = H:runUntil(function()
            local d = drawnNear(A, lp(A)._x, lp(A)._y, 8)
            return d and d.anim == "idle"
        end, 70, 0.2)
        if not landed then
            local call = H.net:find({ dir = "C>S", from = "A", cmd = "call", since = t0 })
            local ds, halos = {}, {}
            for _, d in ipairs(A.frame.dragons) do
                table.insert(ds, string.format("%s à %.0f cases", d.anim, U.dist2(d.x, d.y, lp(A)._x, lp(A)._y)))
            end
            for _, h in ipairs(A.halos) do if h.t >= t0 then table.insert(halos, h.kind .. h.text) end end
            H:fail(string.format("%s ; A dessine : %s ; textes chez A : %s",
                #call == 0 and "A a appuyé sur la touche d'action mais n'a pas envoyé « call » au serveur (plan § 4)"
                    or "aucun dragon posé près de A 70 s après son appel (« call » envoyé)",
                #ds > 0 and table.concat(ds, ", ") or "aucun dragon", #halos > 0 and table.concat(halos, " ") or "aucun"))
        end
        H:run(1.0)
        local d = drawnNear(A, lp(A)._x, lp(A)._y, 8)
        say("dragon posé chez A en (%.1f, %.1f) à %.1f case(s) de A, %.1f s après l'appel", d.x, d.y,
            U.dist2(d.x, d.y, lp(A)._x, lp(A)._y), (H.now - t0) / 1000)
        for _, c in ipairs({ B, C }) do
            local e, dd = drawnNear(c, d.x, d.y, 20)
            H:check(e, string.format("%s ne dessine pas le dragon posé près de A (en %.1f, %.1f)", c.name, d.x, d.y))
            H:check(dd <= TOL.sameDragon and e.anim == "idle", string.format("%s dessine le dragon posé à %.2f cases de l'image de A (%s)",
                c.name, dd, e.anim))
        end
        ctx.landed = { x = d.x, y = d.y }
        -- 0.10.5 : une clé que le serveur seul a écrite dans les données de A (un autre mod, ou DBL_letter) doit
        -- survivre à la montée (la 0.10.4 renvoyait toute la copie du jeu, qui remplaçait celle du serveur)
        H.server.players[A.spec.id]._md.AutreMod_cle = 42
        local t1 = H.now
        H:press(A, KEY.action)
        local ok = H:runUntil(function() return seated(A) end, 3)
        H:check(ok, "A n'est pas monté (assis avec DBL_Riding) 3 s après la touche d'action")
        H:run(0.5)
        local p = lp(A)
        H:check((p._noclip or H.game >= 23) and p._block, "A monté sans noclip ou sans déplacements bloqués")
        -- 0.10.4 : le serveur garde « DBL_mounted » (ce qui revient au jeu de A s'il se reconnecte en vol ; si seule
        -- la copie du jeu l'avait, elle serait perdue à la reconnexion : 42.22.2, banc de pz-modkit). 0.10.5 : envoyé
        -- par la commande « flags », plus avec toute la copie du jeu de A
        local okMd = H:runUntil(function() local md = H:serverPlayerModData(A.spec.id); return md and md.DBL_mounted ~= nil end, 1.5)
        H:check(okMd, "le serveur n'a pas « DBL_mounted » de A : après une reconnexion en vol, son jeu ne saurait pas "
            .. "qu'il était en selle (0.10.4)")
        H:check((H:serverPlayerModData(A.spec.id) or {}).AutreMod_cle == 42, "montée : la clé écrite par le serveur seul "
            .. "dans les données de A a disparu (le jeu de A a envoyé toute sa copie, qui a remplacé celle du serveur)")
        local dd = drawnNear(A, p._x, p._y, 3)
        H:check(dd and U.dist2(dd.x, dd.y, p._x, p._y) < 0.1 and math.abs(dd.z - p._z) < 0.1, "A pas sur la selle de son image du dragon")
        local seats = seatMsgs(t1, function(a) return a.r == A.spec.id end)
        local got = {}
        for _, e in ipairs(seats) do got[e.to] = true; ctx.dragonId = ctx.dragonId or e.args.i end
        for _, c in ipairs(CL) do
            H:check(got[c.name], string.format("%s n'a pas reçu « seat » avec r = %d (A cavalier, plan § 4)", c.name, A.spec.id))
        end
        local okC = H:runUntil(function() local r = C.players[A.spec.id]; return r and riding(r._vars.DBL_Riding) end, 1.5)
        H:check(okC, "C ne pose pas DBL_Riding sur sa copie de A (la variable n'est pas synchronisée, plan § 6)")
        return string.format("dragon #%s posé près de A, vu au même endroit par B et C ; A en selle, « seat » reçu par tous",
            tostring(ctx.dragonId))
    end }

    SC[#SC + 1] = { id = "d", deps = { "c" }, title = "B (sans le trait) monte derrière A ; refus pour C", fn = function()
        local d = drawnNear(B, ctx.landed.x, ctx.landed.y, 20)
        H:check(d, "B ne voit pas le dragon de A")
        if setBond(dragonId(), 60) then H:run(0.5) end -- (0.5 : un passager demande un lien de 60)
        H:walkTo(B, d.x - d.hx * 2.5 + d.hy * 1.0, d.y - d.hy * 2.5 - d.hx * 1.0, 15)
        -- 0.10.18 (relecture du 2026-12-22) : une marque de marche vers la rive et un endroit sec d'un vol d'avant (à des
        -- kilomètres) ne survivent pas à la montée en passager
        -- (mod de référence de l'autotest, opts.skip04 : ni DragonBloodline.Ride ni marche vers la rive)
        local BR = not opts.skip04 and B.env.DragonBloodline.Ride or nil
        if BR then
            lp(B):getModData().DBL_ashore = true
            BR.lastDry = { x = 5000.5, y = 5000.5 }
        end
        local t0 = H.now
        H:press(B, KEY.action)
        local ok = H:runUntil(function() return seated(B) end, 3)
        if not ok then
            local sent = H.net:find({ dir = "C>S", from = "B", since = t0 })
            H:fail(string.format("B n'est pas monté derrière A 3 s après la touche d'action (commandes de B : %s ; textes : %s)",
                #sent > 0 and sent[1].cmd or "aucune", #B.halos > 0 and B.halos[#B.halos].text or "aucun"))
        end
        H:run(0.5)
        local p = lp(B)
        H:check(p._block, "B passager sans déplacements bloqués")
        if BR then
            local okMd = H:runUntil(function() local md = H:serverPlayerModData(B.spec.id); return md and md.DBL_passenger ~= nil end, 1.5)
            H:check(okMd, "le serveur n'a pas « DBL_passenger » de B (commande « flags », 0.10.5)")
            local smB = H:serverPlayerModData(B.spec.id) or {}
            H:check(p:getModData().DBL_ashore == nil and smB.DBL_ashore == nil, string.format("B monté en passager : marque "
                .. "DBL_ashore restée (chez lui %s, sur le serveur %s)", tostring(p:getModData().DBL_ashore), tostring(smB.DBL_ashore)))
            H:check(BR.lastDry == nil or U.dist2(BR.lastDry.x, BR.lastDry.y, p._x, p._y) < 12, string.format("B monté en "
                .. "passager : endroit sec d'un vol d'avant gardé (%s)", BR.lastDry and (BR.lastDry.x .. "," .. BR.lastDry.y) or "nil"))
        end
        local e = drawnNear(B, p._x, p._y, 3)
        H:check(e, "B ne dessine pas le dragon sous lui")
        local dh = U.dist2(e.x, e.y, p._x, p._y)
        local behind = (p._x - e.x) * e.hx + (p._y - e.y) * e.hy
        say("B : %.2f case derrière la selle de son image (%.2f le long du dragon), dz %.2f", dh, behind, p._z - e.z)
        H:check(dh >= 0.3 and dh <= 1.0 and behind < 0, string.format("B pas sur le siège arrière (%.2f case de la selle, "
            .. "%.2f le long du dragon ; attendu 0,3 à 1 case derrière)", dh, behind))
        H:check(math.abs(p._z - e.z) < TOL.seatDz, string.format("B pas à la hauteur de la selle (dz %.2f)", p._z - e.z))
        local seats = seatMsgs(t0, function(a) return a.p == B.spec.id end)
        local got = {}
        for _, s in ipairs(seats) do got[s.to] = true end
        for _, c in ipairs(CL) do
            H:check(got[c.name], string.format("%s n'a pas reçu « seat » avec p = %d (B passager)", c.name, B.spec.id))
        end
        -- refus : C trop loin, puis C près mais le siège est pris
        local tC = H.now
        say("C à %.1f cases du dragon appuie sur la touche d'action", U.dist2(lp(C)._x, lp(C)._y, e.x, e.y))
        H:press(C, KEY.action)
        H:run(1.5)
        H:check(not lp(C)._sit and #seatMsgs(tC, function(a) return a.p == C.spec.id or a.r == C.spec.id end) == 0,
            "C monté sur le dragon à plus de 4,5 cases")
        H:walkTo(C, e.x + e.hy * 2.5, e.y - e.hx * 2.5, 15)
        tC = H.now
        H:press(C, KEY.action)
        local okC, errC = pcall(function()
            local sent = H.net:find({ dir = "C>S", from = "C", since = tC })
            if #sent == 0 then C.env.sendClientCommand(lp(C), NET, "board", { i = dragonId() }) end
        end)
        if not okC and Harness.isFailure(errC) then error(errC, 0) end
        H:run(1.5)
        H:check(not lp(C)._sit and #seatMsgs(tC, function(a) return a.p == C.spec.id or a.r == C.spec.id end) == 0,
            "C monté alors que le siège arrière est pris")
        H:walkTo(C, 110.5, 103.5, 15)
        return "B assis derrière la selle ; C refusé (trop loin, puis siège pris)"
    end }

    SC[#SC + 1] = { id = "e", deps = { "d" }, title = "vol : A et B épinglés, visibles et à la bonne hauteur chez C", fn = function()
        for _, c in ipairs({ A, B }) do sp(c)._maxFallSpeed = 0 end
        local fall0 = #H.fallDamage
        local st = { A = { n = 0, bad = 0, worst = 0, hid = 0, gap = 0 }, B = { n = 0, bad = 0, worst = 0, dz = 0, hid = 0, gap = 0 },
                     C = {} }
        -- chez lui, un joueur monté n'est dessiné que si sa case courante est à son étage (FBORenderCell.renderPlayer
        -- → IsoGridSquare.IsOnScreen, calculé à l'étage de la case ; Knox Parachute, test en jeu du 2026-11-29)
        local function ownGap(who)
            local q = lp(who)
            if q._z < 1 then return end
            local sq = q:getCurrentSquare()
            local gap = sq and (q._z - sq._z) or 99
            local s = st[who.name]
            s.gap = math.max(s.gap, gap)
            if gap >= 1 then s.hid = s.hid + 1 end
        end
        for _, who in ipairs({ A, B }) do
            st.C[who.name] = { frames = 0, vis = 0, measured = 0, hOk = 0, worstDz = 0, ride = 0, run = 0, maxRun = 0,
                               lastVisible = nil, pose = 0 }
        end
        local tStart = H.now
        local probe = H:onFrame(function(p, f)
            if f.t - tStart < 1000 then return end            -- 1 s de grâce au décollage
            if p == A and seated(A) then
                ownGap(A)
                local e = nearest(f.dragons, lp(A)._x, lp(A)._y)
                if e then
                    st.A.n = st.A.n + 1
                    local dd = math.sqrt(U.dist2(e.x, e.y, lp(A)._x, lp(A)._y) ^ 2 + (e.z - lp(A)._z) ^ 2)
                    st.A.worst = math.max(st.A.worst, dd)
                    if dd > TOL.riderPin then st.A.bad = st.A.bad + 1 end
                end
            elseif p == B then
                ownGap(B)
                local e = nearest(f.dragons, lp(B)._x, lp(B)._y)
                if e then
                    st.B.n = st.B.n + 1
                    local dh = U.dist2(e.x, e.y, lp(B)._x, lp(B)._y)
                    local dz = math.abs(e.z - lp(B)._z)
                    st.B.worst = math.max(st.B.worst, dh)
                    st.B.dz = math.max(st.B.dz, dz)
                    if dh > 1.2 or dz > TOL.seatDz or not seated(B) then st.B.bad = st.B.bad + 1 end
                end
            elseif p == C then
                for _, who in ipairs({ A, B }) do
                    local s = st.C[who.name]
                    local r = C.players[who.spec.id]
                    s.frames = s.frames + 1
                    if r and r._inWorld and not r._gone then
                        s.vis = s.vis + 1
                        if s.lastInvisible then
                            s.maxRun = math.max(s.maxRun, (f.t - s.lastInvisible) / 1000)
                            s.lastInvisible = nil
                        end
                        if riding(r._vars.DBL_Riding) then s.ride = s.ride + 1 end
                        if ridePose(r) then s.pose = s.pose + 1 end
                        local e, dh = nearest(f.dragons, r._x, r._y)
                        if e and dh > TOL.seatDh and dh <= 12 then
                            s.offSeat = (s.offSeat or 0) + 1
                            s.worstDh = math.max(s.worstDh or 0, dh)
                        end
                        if e and dh <= TOL.seatDh then
                            s.measured = s.measured + 1
                            local dz = math.abs(r._z - e.z)
                            s.worstDz = math.max(s.worstDz, dz)
                            if dz < TOL.seatDz then s.hOk = s.hOk + 1 end
                        end
                    else
                        s.lastInvisible = s.lastInvisible or f.t
                    end
                end
            end
        end)
        local stood0 = lp(B)._stoodUp
        local ride0 = #H.net:find({ dir = "C>S", from = "A", cmd = "ride" })
        local tFly = H.now
        H:check(H:pilotTo(A, { z = 5.5 }, 8), "le dragon de A n'a pas décollé (touche monter, 8 s)")
        H:check(H:pilotTo(A, { x = 110, y = 112, z = 5.5 }, 15), "A n'atteint pas le premier point du vol")
        -- 0.10.22 : copies de A et B chez C remises à zéro en plein vol (resetState du jeu : copie retirée du monde puis
        -- revenue, gel du serveur, image très lente). Le jeu ne renvoie pas l'état assis à un joueur qui ne change pas
        -- d'état, et il tient en « movement » une copie dont la position du réseau avance (essai en partie hébergée du
        -- 2026-12-22 : copies debout sur le dragon, puis « en marche » tout le vol, plus de 15 minutes). Pas d'état
        -- assis possible en vol : C doit leur garder la pose de cavalier (DBL_RideCopy)
        do
            local rA, rB = C.players[A.spec.id], C.players[B.spec.id]
            H:check(rA and rB and rA._sit and rB._sit, "copies de A et B pas assises chez C en plein vol")
            rA._sit, rB._sit = false, false
            local tR = H.now
            local okR = H:runUntil(function() return ridePose(rA) and ridePose(rB) end, 0.5)
            say("copies de A et B remises à zéro chez C en plein vol (resetState) : pose de cavalier en %.2f s",
                (H.now - tR) / 1000)
            H:check(okR, "copies de A et B remises à zéro chez C en plein vol (resetState) sans la pose de cavalier "
                .. "0,5 s plus tard : debout sur le dragon, puis « en marche » en l'air, tout le vol")
        end
        if H.game < 23 then
            -- le serveur coupe le noclip (commande d'administrateur, changement de rôle) : remis au tic suivant ?
            H:serverResetsNoclip(A)
            H:runUntil(function() return lp(A)._noclipResetAt ~= nil end, 1)
            local tn = lp(A)._noclipResetAt
            H:check(H:runUntil(function() return lp(A)._noclip end, 0.2),
                "noclip coupé par le serveur et pas remis en 0,2 s (le remettre à chaque tic de vol, R2 §5)")
            say("noclip remis %.0f ms après sa coupure par le serveur", H.now - tn)
        else
            -- 0.10.5 : en 42.23 le no-clip est refusé à un joueur sans le rôle ; le vol tient sans lui, et le refus
            -- n'est pas redemandé à chaque image
            local nr = lp(A)._proc.stats.noclipRefused
            H:check(nr <= 2, string.format("no-clip redemandé %d fois pendant le vol (refusé : à ne demander qu'une fois)", nr))
            say("42.23 : no-clip demandé %d fois, refusé ; vol sans lui", nr)
        end
        H:check(H:pilotTo(A, { x = 123.5, y = 108.5, z = 2.4, tol = 2.0 }, 15), "A n'atteint pas le point bas à côté du bâtiment")
        say("A en vol stationnaire à côté du bâtiment (%.1f, %.1f, z %.2f) : cases d'air sur le serveur", lp(A)._x, lp(A)._y, lp(A)._z)
        -- C tente de monter sur un dragon en vol
        H:walkTo(C, 122.5, 111.5, 8)
        local tC = H.now
        H:press(C, KEY.action)
        C.env.sendClientCommand(lp(C), NET, "board", { i = dragonId() })
        H:run(2.0)
        H:check(not lp(C)._sit and #seatMsgs(tC, function(a) return a.p == C.spec.id or a.r == C.spec.id end) == 0,
            "C est monté sur un dragon en vol")
        H:run(4.0)
        H:walk(C, 110.5, 103.5)
        H:check(H:pilotTo(A, { x = 108, y = 96, z = 5.0 }, 15), "A n'atteint pas le dernier point du vol")
        H:run(1.0)
        H:removeProbe(probe)
        local dur = (H.now - tFly) / 1000
        local rides = #H.net:find({ dir = "C>S", from = "A", cmd = "ride" }) - ride0
        -- bilan
        say("A : %d images, écart à la selle au plus %.3f ; B : %d images, au plus %.2f case et dz %.2f de la selle ; %.1f « ride »/s",
            st.A.n, st.A.worst, st.B.n, st.B.worst, st.B.dz, rides / dur)
        H:check(st.A.n > 100 and st.A.bad == 0, string.format("A pas épinglé sur la selle de son image (%d images sur %d, écart max %.3f)",
            st.A.bad, st.A.n, st.A.worst))
        H:check(st.B.n > 100 and st.B.bad == 0, string.format("B pas épinglé sur le siège arrière de son image pendant le vol "
            .. "(%d images sur %d ; distance max %.2f, dz max %.2f)", st.B.bad, st.B.n, st.B.worst, st.B.dz))
        H:check(lp(B)._stoodUp == stood0, "B s'est relevé en plein vol")
        for _, who in ipairs({ A, B }) do
            local s = st[who.name]
            H:check(s.hid == 0, string.format("%s pas dessiné chez lui sur %d images : sa case est jusqu'à %.2f étage(s) sous lui "
                .. "(créer les cases autour de son siège, Ride.keepVisible)", who.name, s.hid, s.gap))
        end
        for _, who in ipairs({ A, B }) do
            local s = st.C[who.name]
            if s.lastInvisible then s.maxRun = math.max(s.maxRun, (H.now - s.lastInvisible) / 1000) end
            local fv = s.vis / math.max(1, s.frames)
            say("chez C, %s : visible %d/%d images (%.0f %%), plus longue disparition %.2f s, hauteur juste %d/%d (pire %.2f), "
                .. "DBL_Riding %d, pose de cavalier %d", who.name, s.vis, s.frames, fv * 100, s.maxRun, s.hOk, s.measured,
                s.worstDz, s.ride, s.pose)
            H:check(fv >= TOL.visible and s.maxRun <= TOL.invisibleRun, string.format("%s retiré du monde chez C pendant le vol "
                .. "(visible %.0f %% des images, disparition jusqu'à %.2f s) : la case (x, y, étage) n'existe pas chez C ; créer les "
                .. "cases autour du siège (createNewGridSquare, R2 §2, plan § 6)", who.name, fv * 100, s.maxRun))
            if (s.offSeat or 0) > s.vis * 0.03 then
                H:fail(string.format("la copie de %s chez C n'est pas sur le siège du dragon que C dessine (%d images sur %d à plus de "
                    .. "%.1f case, jusqu'à %.1f) : épingler la copie distante au siège à chaque OnTick (plan § 6)", who.name,
                    s.offSeat, s.vis, TOL.seatDh, s.worstDh))
            end
            H:check(s.measured >= s.vis * 0.5, string.format("C ne dessine pas le dragon sous %s (%d images mesurées sur %d)",
                who.name, s.measured, s.vis))
            H:check(s.hOk >= s.measured * TOL.heightOk, string.format("%s pas à la hauteur de la selle chez C (%d/%d images justes, "
                .. "écart jusqu'à %.2f étage ; z est arrondi à l'étage dans les paquets, R2 §1 : épingler la copie)", who.name,
                s.hOk, s.measured, s.worstDz))
            H:check(s.ride >= s.vis * TOL.visible, string.format("DBL_Riding absent sur la copie de %s chez C (%d/%d images)",
                who.name, s.ride, s.vis))
            H:check(s.pose >= s.vis * TOL.pose, string.format("copie de %s sans la pose de cavalier chez C (%d/%d images)",
                who.name, s.pose, s.vis))
        end
        for i = fall0 + 1, #H.fallDamage do
            local f = H.fallDamage[i]
            H:fail(string.format("dégâts de chute sur le serveur pour %s à %.1f s (vitesse %.1f) : remettre la chute à zéro des "
                .. "montés à chaque OnTick du serveur (R2 §3)", f.user, f.t / 1000, f.speed))
        end
        for _, c in ipairs({ A, B }) do
            H:check(sp(c)._maxFallSpeed < 1.0, string.format("la copie de %s tombe sur le serveur (vitesse de chute jusqu'à %.1f "
                .. "étage/s, près du bâtiment) : setFallTime(0), setLastFallSpeed(0), setbFalling(false) à chaque OnTick (R2 §3)",
                c.name, sp(c)._maxFallSpeed))
        end
        for _, v in ipairs(H.speedViolations) do H:fail(string.format("anti-triche de vitesse : %s à %.1f cases/s", v.user, v.v)) end
        return string.format("%.0f s de vol, A et B visibles chez C (%.0f %% et %.0f %%), hauteur à %.2f près, pas de chute sur le serveur",
            dur, st.C.A.vis / math.max(1, st.C.A.frames) * 100, st.C.B.vis / math.max(1, st.C.B.frames) * 100,
            math.max(st.C.A.worstDz, st.C.B.worstDz))
    end }

    SC[#SC + 1] = { id = "f", deps = { "e" }, title = "souffle de A : vrais feux sur le serveur, flammes chez C, zombies", fn = function()
        H:walk(C, 95.5, 111.5)
        H:check(H:pilotTo(A, { x = 94, y = 116, z = 2.5 }, 15), "A n'atteint pas le point de départ du souffle")
        H:pilot(A, { x = 100, y = 116, z = 2.5, coast = 0.5 })
        H:runUntil(function() return lp(A)._x >= 98.5 end, 6)
        H:pilot(A, { z = 2.5 })
        H:run(1.2)
        local e = drawnNear(A, lp(A)._x, lp(A)._y, 3)
        H:check(e, "A ne dessine pas son dragon")
        local hx, hy = e.hx, e.hy
        local function at(dist, lat) return e.x + hx * dist - hy * lat, e.y + hy * dist + hx * lat end
        local zs = {}
        local function zombie(dist, lat, owner, inCone)
            local x, y = at(dist, lat)
            local t = H.world:addZombie(x, y, 0, owner)
            table.insert(zs, { t = t, owner = owner, cone = inCone })
        end
        zombie(3.0, 0.0, "C", true); zombie(3.5, -0.4, "C", true); zombie(4.5, 0.4, "C", true)
        zombie(5.0, 0.0, "A", true); zombie(6.0, -0.3, "A", true); zombie(5.5, 0.3, "B", true)
        zombie(-4.0, 0.0, "C", false)
        for _, tr in ipairs({ { 5.5, 1.0 }, { 6.5, -1.0 } }) do
            local x, y = at(tr[1], tr[2])
            H.world:addTree(math.floor(x), math.floor(y))
        end
        H:run(0.6)
        local local0 = 0
        for _, c in ipairs(CL) do local0 = local0 + c.stats.localFires end
        local t0 = H.now
        H:press(A, KEY.fire)
        H:run(1.5)
        -- vrais feux
        local fires = serverFiresSince(t0)
        local sent = H.net:find({ dir = "C>S", from = "A", cmd = "breath", since = t0 })
        H:check(#fires >= 1, string.format("aucun vrai feu sur le serveur 1,5 s après le souffle de A (« breath » envoyé : %d ; "
            .. "StartFire ne fait rien sur un client, R3 §1.1 ; appels sur les clients : %d)", #sent,
            A.stats.clientStartFire + B.stats.clientStartFire + C.stats.clientStartFire))
        H:check(#fires <= 4, "plus de 4 vrais feux pour un souffle : " .. #fires)
        local localNow = 0
        for _, c in ipairs(CL) do localNow = localNow + c.stats.localFires end
        H:check(localNow == 0, string.format("%d feu(x) au sol créé(s) sur un client (IsoFire + AddTileObject) : ils n'existent que chez "
            .. "lui (R3 §5.1) ; en MP, pas de petites flammes au sol (plan § 1)", localNow))
        -- flammes chez C et B
        for _, c in ipairs({ C, B }) do
            H:check((c.lastFireDraw or -1) >= t0, c.name .. " ne dessine pas les flammes du souffle de A (« breathFx », plan § 4)")
        end
        -- zombies
        local function onFireAt(p, z) local c = p.zombieById[z.t.id]; return c and c._onFire end
        local function litBy(z)
            local who = {}
            for _, l in ipairs(H.fireLog) do if l.zid == z.t.id and l.t >= t0 then who[l.proc] = true end end
            local k = {}
            for n in pairs(who) do table.insert(k, n) end
            table.sort(k)
            return table.concat(k, ",")
        end
        local owners = { A = A, B = B, C = C }
        local lit = 0
        for _, z in ipairs(zs) do
            local own = owners[z.owner]
            if z.cone then
                H:check(onFireAt(own, z), string.format("zombie de %s dans le cône pas en feu chez son propriétaire (SetOnFire appelé par : %s) ; "
                    .. "chaque client enflamme SES zombies du cône (not z:isRemoteZombie(), R3 §2.5)", z.owner, litBy(z) ~= "" and litBy(z) or "personne"))
                lit = lit + 1
            else
                H:check(not onFireAt(own, z), "zombie derrière le dragon en feu")
            end
        end
        H:run(3.0)
        for _, z in ipairs(zs) do
            if z.cone then
                H:check(onFireAt(owners[z.owner], z) and onFireAt(S, z), string.format("zombie de %s enflammé puis éteint", z.owner))
                for _, c in ipairs(CL) do
                    H:check(onFireAt(c, z), string.format("zombie de %s en feu chez son propriétaire mais pas chez %s", z.owner, c.name))
                end
            end
        end
        noDoubles(CL, t0 - 500, H.now, "pendant le souffle")
        ctx.lastBreath = t0
        local sv = 0
        for _, f in ipairs(H.startFireCalls) do if f.t >= t0 and f.proc ~= "S" then sv = sv + 1 end end
        return string.format("%d vrai(s) feu(x) sur le serveur, flammes chez B et C, %d zombies enflammés par leur propriétaire%s",
            #fires, lit, sv > 0 and string.format(" (StartFire appelé %d fois sur un client, sans effet)", sv) or "")
    end }

    SC[#SC + 1] = { id = "i1", deps = { "e" }, title = "messages forgés pendant le vol (ride, dismount, breath)", fn = function()
        local id = dragonId()
        local e = drawnNear(C, lp(A)._x, lp(A)._y, 10)
        H:check(e, "C ne dessine pas le dragon de A")
        -- 1. B envoie « ride » pour le dragon de A : position plausible (5 cases, sous la limite de saut de 8 cases),
        --    numéros de séquence plus grands que ceux du cavalier : seul le contrôle de l'expéditeur peut le refuser
        local fx, fy, fz = e.x + e.hy * 5, e.y - e.hx * 5, e.z + 0.5
        local bad = 0
        local pr = H:onFrame(function(p, f)
            if p ~= C then return end
            for _, d in ipairs(f.dragons) do if U.dist2(d.x, d.y, fx, fy) < 1.5 then bad = bad + 1 end end
        end)
        for k = 1, 5 do
            B.env.sendClientCommand(lp(B), NET, "ride", { i = id, q = 1000000 + k, x = fx, y = fy, z = fz, a = e.hx, b = e.hy,
                                                           u = 0, w = 0, m = "fly", f = 1 })
            H:run(0.12)
        end
        H:run(1.0)
        H:removeProbe(pr)
        H:check(bad == 0, string.format("« ride » forgé par B (pas le cavalier) accepté : C dessine le dragon au point forgé (%d images)", bad))
        for _, d in ipairs(H:serverDragons()) do
            H:check(U.dist2(d.x, d.y, fx, fy) > 1.5, "« ride » forgé par B : le serveur a déplacé le dragon au point forgé")
        end
        -- 2. B envoie « dismount »
        local t2 = H.now
        B.env.sendClientCommand(lp(B), NET, "dismount", { i = id, x = lp(B)._x, y = lp(B)._y, z = 0 })
        H:run(1.0)
        H:check(seated(A) and #seatMsgs(t2, function(a) return a.i == id and a.r == nil end) == 0,
            "« dismount » forgé par B : A a perdu son dragon")
        -- 3. A envoie un souffle à 20 cibles (après le délai de 3 s)
        H:run(math.max(0, 3.5 - (H.now - (ctx.lastBreath or 0)) / 1000))
        local d = drawnNear(A, lp(A)._x, lp(A)._y, 3)
        local targets = {}
        for k = 0, 19 do
            local dist, lat = 2 + (k % 5), (k // 5) - 1.5
            local x = math.floor(d.x + d.hx * dist - d.hy * lat)
            local y = math.floor(d.y + d.hy * dist + d.hx * lat)
            table.insert(targets, { x, y, 0, "tree", x = x, y = y, z = 0, k = "tree" })
        end
        local t3 = H.now
        A.env.sendClientCommand(lp(A), NET, "breath", { i = id, x = d.x, y = d.y, z = d.z, a = d.hx, b = d.hy, r = 10, t = targets })
        H:run(2.5)
        local n3 = #serverFiresSince(t3)
        H:check(n3 <= 4, string.format("« breath » forgé avec 20 cibles : %d vrais feux sur le serveur (au plus 4, plan § 4)", n3))
        -- 4. cibles à 100 cases du dragon (près de C, déplacé là-bas pour que le serveur ait les cases)
        H:run(3.5)
        local cx, cy = math.floor(d.x) + 100.5, math.floor(d.y) + 0.5
        H:teleport(C, cx, cy, 0)
        H:run(1.0)
        local far = {}
        for k = 3, 6 do table.insert(far, { cx + k, cy, 0, "tree", x = math.floor(cx + k), y = math.floor(cy), z = 0, k = "tree" }) end
        local t4 = H.now
        A.env.sendClientCommand(lp(A), NET, "breath", { i = id, x = d.x, y = d.y, z = d.z, a = d.hx, b = d.hy, r = 10, t = far })
        H:run(2.5)
        for _, f in ipairs(serverFiresSince(t4)) do
            H:check(U.dist2(f.x, f.y, cx, cy) > 10, string.format("« breath » forgé avec des cibles à 100 cases du dragon : feu allumé en %d,%d",
                f.x, f.y))
        end
        H:teleport(C, 95.5, 111.5, 0)
        -- 5. B (passager) envoie un souffle
        H:run(3.5)
        local t5 = H.now
        B.env.sendClientCommand(lp(B), NET, "breath", { i = id, x = d.x, y = d.y, z = d.z, a = d.hx, b = d.hy, r = 10,
                                                         t = { targets[1], targets[2] } })
        H:run(2.0)
        H:check(#serverFiresSince(t5) == 0, "« breath » forgé par B (passager, pas le cavalier) : feux allumés")
        -- 6. messages mal formés : le serveur ne doit pas planter
        local okm, errm = pcall(function()
            B.env.sendClientCommand(lp(B), NET, "ride", {})
            B.env.sendClientCommand(lp(B), NET, "ride", { i = "x", q = "y", x = "z" })
            A.env.sendClientCommand(lp(A), NET, "breath", { i = id, t = "nope" })
            A.env.sendClientCommand(lp(A), NET, "breath", { i = id, t = { { "a", "b" } } })
            C.env.sendClientCommand(lp(C), NET, "mount", { i = { 1 } })
            C.env.sendClientCommand(lp(C), NET, "zzz", { a = 1 })
            C.env.sendClientCommand(lp(C), NET, "board", {})
            H:run(1.0)
        end)
        if not okm then
            if Harness.isFailure(errm) then errm = errm.msg end
            H:fail("le serveur plante sur un message mal formé : " .. tostring(errm))
        end
        H:check(seated(A) and seated(B), "après les messages forgés, A ou B n'est plus en selle")
        return "ride et dismount de B ignorés, souffle à 20 cibles plafonné, cibles lointaines et souffle du passager refusés, "
            .. "messages mal formés sans erreur"
    end }

    SC[#SC + 1] = { id = "g", deps = { "e" }, title = "A se pose et descend ; B descend aussi", fn = function()
        H:walk(C, 110.5, 106.5)
        H:check(H:pilotTo(A, { x = 104.5, y = 112.5, z = 2.5, tol = 1.5 }, 15), "A n'atteint pas l'endroit où se poser")
        H:pilot(A, { down = true })
        local ok = H:runUntil(function()
            local e = drawnNear(A, lp(A)._x, lp(A)._y, 3)
            return e and e.anim == "idle"
        end, 12, 0.1)
        H:stopPilot(A)
        H:check(ok, string.format("le dragon de A ne s'est pas posé (z %.2f)", lp(A)._z))
        H:run(0.5)
        -- 0.10.22 : copies remises à zéro chez C, dragon posé : C les rassoit (EventSitOnGround), en 1 s (essai en jeu)
        do
            local rA, rB = C.players[A.spec.id], C.players[B.spec.id]
            if rA and rB then
                rA._sit, rB._sit = false, false
                local tR = H.now
                local okR = H:runUntil(function() return rA._sit and rB._sit end, 2)
                say("copies de A et B remises à zéro chez C, dragon posé : rassises en %.2f s", (H.now - tR) / 1000)
                H:check(okR, "copies de A et B remises à zéro chez C, dragon posé, pas rassises en 2 s")
            else
                H:fail("C ne voit pas A et B sur le dragon posé")
            end
        end
        local falls0 = { A = #lp(A)._falls, B = #lp(B)._falls }
        local w0 = { A = Stubs.wounds(sp(A)), B = Stubs.wounds(sp(B)) }
        local fd0 = #H.fallDamage
        local t0 = H.now
        H:press(A, KEY.action)
        local okA = H:runUntil(function() return not lp(A)._sit and not lp(A)._block end, 3)
        if not okA then
            local sent = H.net:find({ dir = "C>S", from = "A", cmd = "dismount", since = t0 })
            local zs = {}
            for _, d in ipairs(H:serverDragons()) do table.insert(zs, string.format("#%s %s z %.2f", tostring(d.id), tostring(d.state), d.z or 0)) end
            H:fail(string.format("A pas descendu du dragon posé 3 s après la touche d'action, pressée 0,5 s après l'atterrissage "
                .. "(« dismount » envoyé : %d ; dragons du serveur : %s) ; le serveur sait-il déjà que le dragon est posé ? "
                .. "(« ride » à 2 Hz posé : envoyer un état tout de suite à l'atterrissage)", #sent, table.concat(zs, ", ")))
        end
        local okB = H:runUntil(function() return not lp(B)._sit and not lp(B)._block end, 3)
        H:check(okB, "B pas libéré quand A descend (plan § 4 : le passager descend aussi)")
        H:run(1.0)
        for _, c in ipairs({ A, B }) do
            local p = lp(c)
            H:check(math.abs(p._z) < 0.05 and not p._noclip, string.format("%s pas au sol après la descente (z %.2f, noclip %s)",
                c.name, p._z, tostring(p._noclip)))
            for i = falls0[c.name] + 1, #p._falls do
                H:check(p._falls[i].height <= TOL.fall, string.format("%s est tombé de %.1f étage(s) en descendant", c.name, p._falls[i].height))
            end
            H:check(#diff(Stubs.wounds(sp(c)), w0[c.name]) == 0, c.name .. " blessé en descendant : " .. table.concat(diff(Stubs.wounds(sp(c)), w0[c.name]), ","))
        end
        H:check(#H.fallDamage == fd0, "dégâts de chute sur le serveur à la descente")
        H:run(2.0)
        for _, c in ipairs({ A, B }) do
            H:check(not riding(lp(c)._vars.DBL_Riding), c.name .. " garde la pose de cavalier (DBL_Riding) 3 s après la descente")
            local r = C.players[c.spec.id]
            H:check(r and not riding(r._vars.DBL_Riding), "C garde DBL_Riding sur sa copie de " .. c.name .. " après la descente")
            H:check(r and not r._sit, "C voit encore " .. c.name .. " assis 3 s après la descente")
            H:check(r and not ridePose(r), "C voit encore " .. c.name .. " en pose de cavalier 3 s après la descente "
                .. "(DBL_RideCopy)")
        end
        local e = drawnNear(C, lp(A)._x, lp(A)._y, 8)
        H:check(e and e.anim == "idle", "C ne voit pas le dragon posé à côté de A")
        ctx.landed = { x = e.x, y = e.y }
        local free = seatMsgs(t0, function(a) return a.i == dragonId() and a.r == nil and a.p == nil end)
        say("dragon posé en (%.1f, %.1f) ; « seat » sans cavalier ni passager reçu par %d client(s)", e.x, e.y, #free)
        return "A et B au sol, sans chute ni blessure, pose retirée partout"
    end }

    SC[#SC + 1] = { id = "i2", deps = { "g" }, title = "messages forgés au sol (mount sans le trait, board sans cavalier)", fn = function()
        local id = dragonId()
        local e = drawnNear(C, ctx.landed.x, ctx.landed.y, 20)
        H:check(e, "C ne voit pas le dragon posé")
        H:walkTo(C, e.x + e.hy * 2.5, e.y - e.hx * 2.5, 15)
        local t0 = H.now
        C.env.sendClientCommand(lp(C), NET, "mount", { i = id })
        H:run(1.5)
        H:check(not lp(C)._sit and #seatMsgs(t0, function(a) return a.r == C.spec.id end) == 0, "« mount » forgé par C (sans le trait) accepté")
        t0 = H.now
        H:press(C, KEY.action)
        H:run(1.5)
        H:check(not lp(C)._sit and #seatMsgs(t0, function(a) return a.r == C.spec.id or a.p == C.spec.id end) == 0,
            "C (sans le trait) est monté avec la touche d'action")
        t0 = H.now
        B.env.sendClientCommand(lp(B), NET, "board", { i = id })
        H:run(1.5)
        H:check(not lp(B)._sit and #seatMsgs(t0, function(a) return a.p == B.spec.id end) == 0,
            "« board » accepté sur un dragon sans cavalier (plan : dragon monté et posé)")
        H:walkTo(C, 110.5, 106.5, 15)
        return "mount sans le trait et board sans cavalier refusés"
    end }

    SC[#SC + 1] = { id = "h", deps = { "g" }, title = "A se déconnecte en vol avec B : le dragon se pose, B libéré sans dégâts", fn = function()
        local d = drawnNear(A, ctx.landed.x, ctx.landed.y, 20)
        H:check(d, "A ne voit plus le dragon posé")
        if U.dist2(lp(A)._x, lp(A)._y, d.x, d.y) > 3 then H:walkTo(A, d.x - d.hy * 2, d.y + d.hx * 2, 10) end
        H:press(A, KEY.action)
        H:check(H:runUntil(function() return seated(A) end, 3), "A ne remonte pas sur le dragon")
        H:walkTo(B, d.x - d.hx * 2.5, d.y - d.hy * 2.5, 15)
        H:press(B, KEY.action)
        H:check(H:runUntil(function() return seated(B) end, 3), "B ne remonte pas derrière A")
        H:check(H:pilotTo(A, { z = 5.5 }, 8), "le dragon ne décolle pas")
        H:stopPilot(A)
        H:run(1.0)
        local z0 = lp(B)._z
        H:check(z0 > 3 and seated(B), string.format("B n'est pas en l'air avec le dragon avant la déconnexion (z %.2f) : "
            .. "son client suit-il sa copie du dragon monté par A ?", z0))
        local rc = C.players[B.spec.id]
        H:check(rc and rc._inWorld and rc._z > 3, "C ne voit pas B en l'air avant la déconnexion de A")
        local falls0 = #lp(B)._falls
        local w0 = Stubs.wounds(sp(B))
        local fd0 = #H.fallDamage
        local t0 = H.now
        say("A se déconnecte à %.1f s, B à z %.2f", t0 / 1000, z0)
        H:disconnect(A)
        local zmin, zprev, maxDrop = z0, z0, 0
        local hidB, gapB = 0, 0
        local pr = H:onFrame(function(p, f)
            if p ~= B then return end
            local z = lp(B)._z
            -- B, seul sur le dragon : plus personne ne crée de cases autour de lui ; chez lui, il n'est dessiné que
            -- si sa case courante est à son étage (FBORenderCell.renderPlayer, Knox Parachute 0.1.4)
            if lp(B)._sit and z >= 1 then
                local sq = lp(B):getCurrentSquare()
                local gap = sq and (z - sq._z) or 99
                gapB = math.max(gapB, gap)
                if gap >= 1 then hidB = hidB + 1 end
            end
            if lp(B)._sit then maxDrop = math.max(maxDrop, zprev - z) end
            zprev = z
            zmin = math.min(zmin, z)
        end)
        local ok = H:runUntil(function() return not lp(B)._sit and not lp(B)._block and lp(B)._z < 0.05 end, 30, 0.1)
        H:removeProbe(pr)
        if not ok then
            H:fail(string.format("B pas libéré au sol 30 s après la déconnexion de A (z %.2f, assis %s, bloqué %s) : le serveur "
                .. "doit vérifier chaque seconde que le cavalier est en ligne et poser le dragon (plan § 5)", lp(B)._z,
                tostring(lp(B)._sit), tostring(lp(B)._block)))
        end
        local tRel = (H.now - t0) / 1000
        say("B libéré au sol %.1f s après la déconnexion ; descente au plus %.2f étage par image", tRel, maxDrop)
        H:check(maxDrop < 0.5, string.format("B descend de %.2f étage en une image : chute au lieu d'une descente avec le dragon", maxDrop))
        H:check(hidB == 0, string.format("B, seul sur le dragon, pas dessiné chez lui sur %d images : sa case est jusqu'à %.2f "
            .. "étage(s) sous lui (créer les cases autour de son siège, Ride.keepVisible)", hidB, gapB))
        H:run(1.0)
        for i = falls0 + 1, #lp(B)._falls do
            H:check(lp(B)._falls[i].height <= TOL.fall, string.format("B est tombé de %.1f étage(s) (libéré en l'air ?)", lp(B)._falls[i].height))
        end
        H:check(#H.fallDamage == fd0, "dégâts de chute sur le serveur pour B")
        H:check(#diff(Stubs.wounds(sp(B)), w0) == 0, "B blessé : " .. table.concat(diff(Stubs.wounds(sp(B)), w0), ","))
        H:check(not lp(B)._noclip, "B garde le noclip après sa libération")
        H:run(2.0)
        H:check(not riding(lp(B)._vars.DBL_Riding), "B garde la pose de cavalier après sa libération")
        H:check(C.players[A.spec.id] == nil, "C voit encore A après sa déconnexion")
        return string.format("dragon posé avec B depuis z %.1f, B libéré au sol %.1f s après la déconnexion, sans chute ni blessure", z0, tRel)
    end }

    -- 0.10.20 (essai du 2026-12-22, partie solo, au-dessus du parking de Louisville) : au-dessus du toit d'une tour
    -- plus haut que l'étage 7, le plafond de vol se comptait depuis l'étage 7 ; le serveur aussi (Server.limitRide) :
    -- il rabattait le cavalier monté jusqu'au palier au-dessus du toit
    SC[#SC + 1] = { id = "tc", v04 = true, title = "0.10.20 — plafond de vol au-dessus du toit d'une tour (étage 9), sur le serveur", fn = function()
        sandbox("Progression", true)
        local U2 = H:connect("U", { id = 78, user = "joueurU", x = 456.5, y = 462.5, z = 0, trait = false, level = 1 })
        H:run(2)
        local D = S.env.DragonBloodline
        local SV, Skill = D.Server, D.Skill
        local p = S.players[78]
        H:check(p ~= nil and U2 ~= nil, "U pas connecté au serveur")
        -- (0.10.20) bornes de la carte de l'AEBS cherchées au démarrage du serveur (OnServerStarted) : la carte chargée
        -- (cellules 0 à 3 de 250 cases), pas toute la grille (-10 à 10 ici, -250 à 250 dans le jeu 42.23.0)
        local bd = D.Radio.bounds
        H:check(bd and bd[1] == 0 and bd[2] == 0 and bd[3] == 1000 and bd[4] == 1000, "serveur : bornes de la carte "
            .. (bd and table.concat(bd, ",") or "pas cherchées au démarrage"))
        local d = { id = 998, x = 462.5, y = 462.5, z = 12, hx = 1, hy = 0, state = "mounted", ground = 7 }
        local saddle = D.saddleLevels(d)
        local t = Skill.tier(p)
        local want = 9 + Skill.maxAlt(t) + saddle
        local st = { fast = 0, alt = 0, tired = 0 }
        H:check(D.floorZ(d.x, d.y, 20, true) == 9 and D.floorZ(d.x, d.y, 20) == 7, "tour du banc : toit pas à l'étage 9")
        d.z = want
        local _, _, z1 = SV.limitRide(d, p, d.x, d.y, want, { u = 0, w = 0, g = 7 }, 1.0, st)
        say("palier %s (%d étages) au-dessus du toit de la tour (étage 9) : z %.2f gardé %.2f par le serveur", tostring(t),
            Skill.maxAlt(t), want, z1)
        H:check(math.abs(z1 - want) < 0.01 and st.alt == 0, string.format("au-dessus du toit d'une tour : le serveur "
            .. "rabat le cavalier à %.2f (plafond %.2f compté depuis le toit)", z1, want))
        local _, _, z4, g4 = SV.limitRide(d, p, d.x, d.y, 9 + saddle, { u = 0, w = 0, g = 7 }, 1.0, st)
        H:check(g4 == 9 and z4 >= 9 + saddle - 0.01, string.format("au-dessus du toit d'une tour : sol du serveur %s, "
            .. "z %.2f (le dragon doit pouvoir s'y poser)", tostring(g4), z4))
        d.z = want
        local _, _, z2 = SV.limitRide(d, p, d.x, d.y, want + 3, { u = 0, w = 0, g = 7 }, 1.0, st)
        H:check(z2 <= want + 0.31 and z2 >= want and st.alt == 1, string.format("au-dessus du toit d'une tour, 3 étages "
            .. "plus haut que le palier : gardé %.2f (plafond %.2f)", z2, want))
        -- à côté de la tour (sol à l'étage 0) : plafond compté depuis le sol, le dragon redescend (0,9 étage/s au moins)
        local _, _, z3 = SV.limitRide(d, p, d.x - 8, d.y, want, { u = 0, w = 0, g = 0 }, 1.0, st)
        H:check(z3 < want - 0.5, string.format("à côté de la tour : plafond du toit gardé (z %.2f)", z3))
        sandbox("Progression", false)
        return string.format("palier %s : plafond à %.2f au-dessus du toit de la tour, 3 étages de plus rabattus à %.2f",
            tostring(t), want, z2)
    end }

    -- 0.10.15 (essai du 2026-12-21 sur un serveur dédié) : le cavalier part au-dessus d'un toit plat ; le dragon se
    -- posait sur le toit et y laissait le passager, qui n'a pas forcément de dragon à appeler pour redescendre
    SC[#SC + 1] = { id = "pt", v04 = true, title = "0.10.15 — passager au-dessus d'un toit plat : posé au sol, pas sur le toit", fn = function()
        local T = H:connect("T", { id = 61, user = "joueurT", x = 396.5, y = 404.5, z = 0, trait = false, level = 0 })
        H:run(2)
        local Sim = S.env.DragonBloodline.Sim
        local inside = function(x, y) return x >= 400 and x < 410 and y >= 400 and y < 410 end
        local d = { id = 999, x = 404.5, y = 404.5, z = 4.5, hx = 1, hy = 0, state = "mounted" }
        local lis = Sim.listener
        Sim.listener = {}
        local ok, err = pcall(Sim.landWithPassenger, d)
        Sim.listener = lis
        H:check(ok, "Sim.landWithPassenger : " .. tostring(err))
        say("dragon au-dessus du toit plat (étage 2) : il se pose en %s,%s à l'étage %s", tostring(d.lx), tostring(d.ly), tostring(d.ground))
        H:check(d.ground == 0 and d.lx and not inside(d.lx, d.ly) and U.dist2(d.lx, d.ly, d.x, d.y) <= 17,
            string.format("passager posé sur le toit plat (étage %s, en %s,%s) au lieu du sol à côté", tostring(d.ground),
                tostring(d.lx), tostring(d.ly)))
        -- (dragon perdu de vue, retour après une coupure) le jeu du passager le pose lui-même
        local px, py, pz = T.env.DragonBloodline.Sim.passengerGround(404.5, 404.5, 4.5)
        H:check(pz == 0 and not inside(px, py), string.format("passager posé par son jeu sur le toit plat (étage %s)", tostring(pz)))
        local qx, qy, qz = T.env.DragonBloodline.Sim.passengerGround(396.5, 404.5, 3.0)
        H:check(qz == 0 and qx == 396.5 and qy == 404.5, "passager au-dessus de la rue : pas posé à la verticale")
        H:disconnect(T)
        return string.format("au-dessus du toit plat : dragon posé au sol en %.1f,%.1f ; passager posé au sol par son jeu", d.lx, d.ly)
    end }

    -- 0.10.16 (essai du 2026-12-21 sur un serveur dédié) : le cavalier part au-dessus de l'Ohio ; le dragon se posait sur
    -- l'eau et y libérait le passager, qui ne pouvait plus bouger (collision vers chaque case d'eau voisine). Le lac du
    -- banc : 600..659 × 600..659 ; la rive la plus proche du centre est à 30 cases.
    SC[#SC + 1] = { id = "eau", v04 = true, title = "0.10.16 — passager au-dessus de l'eau : posé sur la rive, jamais sur l'eau", fn = function()
        local W = H.world
        local T = H:connect("T2", { id = 62, user = "joueurT2", x = 590.5, y = 630.5, z = 0, trait = false, level = 0 })
        H:run(2)
        local Sim = S.env.DragonBloodline.Sim
        -- 1. le serveur : le dragon va se poser sur la rive, en volant
        local d = { id = 998, x = 630.5, y = 630.5, z = 4.5, hx = 1, hy = 0, state = "mounted" }
        local lis = Sim.listener
        Sim.listener = {}
        local ok, err = pcall(Sim.landWithPassenger, d)
        Sim.listener = lis
        H:check(ok, "Sim.landWithPassenger : " .. tostring(err))
        say("dragon au-dessus du lac : il se pose en %s,%s à l'étage %s", tostring(d.lx), tostring(d.ly), tostring(d.ground))
        H:check(d.lx and not W:isLake(math.floor(d.lx), math.floor(d.ly)) and d.ground == 0
            and U.dist2(d.lx, d.ly, d.x, d.y) <= 31,
            string.format("dragon posé sur l'eau avec son passager (en %s,%s)", tostring(d.lx), tostring(d.ly)))
        -- 1 bis. son vol jusqu'à la rive, lien fort (appel à 18 cases/s) : un joueur porté ne dépasse pas 15 cases/s
        -- (anti-triche de vitesse : 20), et il y arrive en volant (pas de saut au bout de 25 s)
        d.bond, d.t = 90, 0
        local DS = S.env.DragonBloodline
        local wx, wy, vmax, stepMax, flew = d.x, d.y, 0, 0, 0
        Sim.listener = {}
        for i = 1, 400 do
            local px, py = d.x, d.y
            local okU, errU = pcall(Sim.update, d, 0.05, sp(T), DS.hours())
            if not okU then H:fail("Sim.update (dragon qui va se poser) : " .. tostring(errU)); break end
            stepMax = math.max(stepMax, U.dist2(px, py, d.x, d.y))
            flew = flew + 0.05
            if i % 20 == 0 then vmax = math.max(vmax, U.dist2(wx, wy, d.x, d.y)); wx, wy = d.x, d.y end
            if d.state ~= "landing" then break end
        end
        Sim.listener = lis
        say("vol jusqu'à la rive avec le passager : %.1f s, %.1f cases/s au plus, état %s en %.1f,%.1f", flew, vmax, tostring(d.state), d.x, d.y)
        H:check(d.state == "landed" and U.dist2(d.x, d.y, d.lx, d.ly) < 0.1 and stepMax < 1.5,
            string.format("dragon pas posé sur la rive en volant (état %s, pas de %.1f cases au plus)", tostring(d.state), stepMax))
        H:check(vmax <= 15, string.format("passager porté à %.1f cases/s jusqu'à la rive (anti-triche : 20, marge du mod : 15)", vmax))
        -- 2. le jeu du passager (dragon perdu de vue) : posé à la verticale, puis mené à la rive par bonds sous la limite
        -- de l'anti-triche (20 cases par seconde)
        local p = lp(T)
        p:setX(630.5); p:setY(630.5); p:setZ(3.0); p:setLastX(630.5); p:setLastY(630.5); p:setLastZ(3.0)
        H:run(0.3)
        local TD = T.env.DragonBloodline
        local ok2, err2 = pcall(TD.Ride.dropPassenger, p, "banc : dragon perdu de vue au-dessus du lac")
        H:check(ok2, "Ride.dropPassenger : " .. tostring(err2))
        -- (bonds comptés depuis la verticale du lâcher : un saut tout droit sur la rive, à 30 cases, doit se voir ; le
        -- contrôle de vitesse du banc dort 15 s après la connexion, comme celui du jeu)
        local jumps, lastX, lastY, lastJump, minGap, maxJump = 0, 630.5, 630.5, nil, 99, 0
        local pr = H:onFrame(function(c)
            if c ~= T then return end
            local j = U.dist2(lastX, lastY, lp(T)._x, lp(T)._y)
            if j > 1 then
                jumps = jumps + 1
                maxJump = math.max(maxJump, j)
                if lastJump then minGap = math.min(minGap, (H.now - lastJump) / 1000) end
                lastJump = H.now
            end
            lastX, lastY = lp(T)._x, lp(T)._y
        end)
        H:run(0.1)          -- (une image au moins : posé tout droit sur la rive, runUntil n'en ferait aucune)
        local okA = H:runUntil(function() return TD.Ride.ashore == nil and not W:isLake(math.floor(lp(T)._x), math.floor(lp(T)._y)) end, 15, 0.1)
        H:removeProbe(pr)
        say("passager lâché au-dessus du lac : %d bonds (au plus %.1f cases, %.1f s au moins entre deux), sur la rive en %.1f,%.1f",
            jumps, maxJump, minGap, lp(T)._x, lp(T)._y)
        H:check(okA, string.format("passager laissé sur l'eau (en %.1f,%.1f, étage %.2f)", lp(T)._x, lp(T)._y, lp(T)._z))
        H:check(lp(T)._z < 0.05, string.format("passager sur la rive à l'étage %.2f", lp(T)._z))
        H:check(maxJump <= 10.01 and minGap >= 1.4, string.format("bonds de %.1f cases à %.1f s d'écart : l'anti-triche "
            .. "du serveur compte plus de 20 cases en une seconde", maxJump, minGap))
        -- 2 bis. dragon disparu alors que le joueur est déjà au niveau de l'eau (Ride.abort), et siège repris par le
        -- serveur en l'air (Ride.forcedOff)
        local function ashoreAfter(label, z, fn)
            p:setX(625.5); p:setY(625.5); p:setZ(z); p:setLastX(625.5); p:setLastY(625.5); p:setLastZ(z)
            H:run(0.3)
            local okF, errF = pcall(fn)
            H:check(okF, label .. " : " .. tostring(errF))
            -- en chemin, la marche est notée dans les données du personnage (reprise après une coupure)
            H:check(TD.Ride.ashore ~= nil and p:getModData().DBL_ashore == true,
                label .. " : marche vers la rive non notée dans les données du personnage (DBL_ashore)")
            local okR = H:runUntil(function() return TD.Ride.ashore == nil and lp(T)._z < 0.05
                and not W:isLake(math.floor(lp(T)._x), math.floor(lp(T)._y)) end, 15, 0.1)
            H:check(okR, string.format("%s : laissé sur l'eau (en %.1f,%.1f, étage %.2f)", label, lp(T)._x, lp(T)._y, lp(T)._z))
            H:check(p:getModData().DBL_ashore == nil, label .. " : marque DBL_ashore restée une fois sur la rive")
        end
        ashoreAfter("dragon disparu, joueur sur l'eau (Ride.abort)", 0, function() TD.Ride.abort(p, "banc : dragon disparu") end)
        ashoreAfter("siège repris par le serveur au-dessus du lac (Ride.forcedOff)", 2.5,
            function() TD.Ride.forcedOff(p, { id = 997, x = 625.5, y = 625.5, z = 2.5 }, "banc") end)
        H:disconnect(T)
        H:run(1)
        -- 3. retour en jeu d'un passager sauvegardé en l'air au-dessus du lac (Ride.rejoinStep)
        local V = H:connect("V2", { id = 63, user = "joueurV2", x = 630.5, y = 640.5, z = 3, trait = false, level = 0,
                                    md = { DBL_passenger = 998 } })
        local okV = H:runUntil(function() return V.env.DragonBloodline.Ride.ashore == nil and lp(V)._z < 0.05
            and not W:isLake(math.floor(lp(V)._x), math.floor(lp(V)._y)) end, 20, 0.1)
        H:check(okV, string.format("passager revenu au-dessus du lac : laissé sur l'eau (en %.1f,%.1f, étage %.2f)",
            lp(V)._x, lp(V)._y, lp(V)._z))
        H:disconnect(V)
        -- 4. revenus déjà au niveau de l'eau (vu en jeu, 42.23.0 : cavalier coupé en vol au-dessus de l'Ohio, revenu à
        -- z 0 sur l'eau, bloqué) : un cavalier, puis un joueur coupé pendant qu'il était mené à la rive
        local function rejoinsAshore(slot, id, label, md)
            local J = H:connect(slot, { id = id, user = "joueur" .. slot, x = 640.5, y = 630.5, z = 0, trait = false,
                                        level = 0, md = md })
            local okJ = H:runUntil(function() return J.env.DragonBloodline.Ride.ashore == nil and lp(J)._z < 0.05
                and not W:isLake(math.floor(lp(J)._x), math.floor(lp(J)._y)) end, 20, 0.1)
            H:check(okJ, string.format("%s : laissé sur l'eau (en %.1f,%.1f, étage %.2f)", label, lp(J)._x, lp(J)._y, lp(J)._z))
            H:check(lp(J):getModData().DBL_ashore == nil, label .. " : marque DBL_ashore restée une fois sur la rive")
            H:disconnect(J)
        end
        rejoinsAshore("W2", 64, "cavalier revenu à z 0 sur le lac", { DBL_mounted = 998 })
        rejoinsAshore("X2", 65, "joueur coupé en chemin vers la rive", { DBL_ashore = true })
        -- témoin : un joueur sur l'eau qui ne vient pas d'un dragon n'est pas déplacé
        local Y = H:connect("Y2", { id = 66, user = "joueurY2", x = 640.5, y = 630.5, z = 0, trait = false, level = 0 })
        H:run(3)
        H:check(math.abs(lp(Y)._x - 640.5) < 0.01 and math.abs(lp(Y)._y - 630.5) < 0.01 and Y.env.DragonBloodline.Ride.ashore == nil,
            string.format("joueur sur l'eau sans dragon déplacé en %.1f,%.1f", lp(Y)._x, lp(Y)._y))
        H:disconnect(Y)
        -- relecture du 2026-12-21 :
        local function putAt(P, x, y)
            local q = lp(P)
            q:setX(x); q:setY(y); q:setZ(0); q:setLastX(x); q:setLastY(y); q:setLastZ(0)
        end
        local function onLake(P) return W:isLake(math.floor(lp(P)._x), math.floor(lp(P)._y)) end
        -- 5. coupé pendant la marche vers la rive : la marque est aussi dans la copie du serveur, celle qui revient à la
        -- reconnexion (avant : seulement dans le jeu du joueur, perdue ; il revenait bloqué sur l'eau)
        local T3 = H:connect("T3", { id = 67, user = "joueurT3", x = 590.5, y = 630.5, z = 0, trait = false, level = 0 })
        H:run(2)
        putAt(T3, 630.5, 630.5)
        H:run(0.3)
        T3.env.DragonBloodline.Ride.abort(lp(T3), "banc : dragon disparu sur le lac")
        H:run(2.0)
        local smd = U.deepcopy(H:serverPlayerModData(67) or {})
        local cx, cy = lp(T3)._x, lp(T3)._y
        H:check(onLake(T3), "coupé en chemin : déjà sur la rive (le banc doit couper avant)")
        H:check(smd.DBL_ashore == true, "marche vers la rive absente de la copie du serveur (DBL_ashore) : perdue à la reconnexion")
        H:disconnect(T3)
        H:run(1)
        local J3 = H:connect("T4", { id = 68, user = "joueurT3", x = cx, y = cy, z = 0, trait = false, level = 0, md = smd })
        local okJ3 = H:runUntil(function() return J3.env.DragonBloodline.Ride.ashore == nil and lp(J3)._z < 0.05
            and not onLake(J3) end, 20, 0.1)
        H:check(okJ3, string.format("coupé en chemin vers la rive, revenu avec la copie du serveur : laissé sur l'eau (en %.1f,%.1f)",
            lp(J3)._x, lp(J3)._y))
        H:run(1.5)
        H:check((H:serverPlayerModData(68) or {}).DBL_ashore == nil, "marque DBL_ashore restée dans la copie du serveur une fois sur la rive")
        H:disconnect(J3)
        -- 6. lâché en plein vol à 5 cases de la rive : pas posé dessus tout de suite (avec le vol de la dernière seconde,
        -- jusqu'à 15 cases/s, l'anti-triche du serveur compterait plus de 20 cases en une seconde), mais au premier bond
        local K = H:connect("K2", { id = 69, user = "joueurK2", x = 590.5, y = 640.5, z = 0, trait = false, level = 0 })
        local KR = K.env.DragonBloodline.Ride
        H:run(2)
        putAt(K, 604.5, 640.5)
        H:run(0.3)
        KR.abort(lp(K), "banc : dragon disparu près de la rive")
        H:run(0.5)
        H:check(U.dist2(lp(K)._x, lp(K)._y, 604.5, 640.5) < 0.1, string.format("lâché en vol à 5 cases de la rive : posé "
            .. "dessus tout de suite (en %.1f,%.1f), dans la même seconde que le vol", lp(K)._x, lp(K)._y))
        local okK = H:runUntil(function() return KR.ashore == nil and not onLake(K) end, 5, 0.1)
        H:check(okK, string.format("lâché à 5 cases de la rive : laissé sur l'eau (en %.1f,%.1f)", lp(K)._x, lp(K)._y))
        -- 7. déplacé par un autre (administrateur) pendant la marche : elle s'arrête, il n'est pas ramené vers l'eau
        putAt(K, 630.5, 640.5)
        H:run(0.3)
        KR.abort(lp(K), "banc : dragon disparu sur le lac")
        H:run(2.0)
        putAt(K, 590.5, 645.5)
        H:run(3.5)
        H:check(KR.ashore == nil and U.dist2(lp(K)._x, lp(K)._y, 590.5, 645.5) < 0.1, string.format("déplacé par un "
            .. "administrateur pendant la marche vers la rive : tiré de nouveau (en %.1f,%.1f)", lp(K)._x, lp(K)._y))
        H:check(lp(K):getModData().DBL_ashore == nil, "marche arrêtée par un déplacement : marque DBL_ashore restée")
        -- 8. nouveau personnage (réapparu après une mort) pendant une marche : elle n'est pas la sienne
        putAt(K, 630.5, 640.5)
        H:run(0.3)
        KR.abort(lp(K), "banc : dragon disparu sur le lac")
        H:run(0.3)
        lp(K):getModData().DBL_ashore = nil
        KR.resume(lp(K))
        H:run(3.5)
        H:check(KR.ashore == nil and U.dist2(lp(K)._x, lp(K)._y, 630.5, 640.5) < 0.1, string.format("nouveau personnage "
            .. "tiré vers la rive du précédent (en %.1f,%.1f)", lp(K)._x, lp(K)._y))
        H:disconnect(K)
        -- 9. au milieu d'un grand lac (rive à 60 cases) : le jeu n'en voit pas (Sim.SHORE_RADIUS), il la demande au serveur
        local L = H:connect("L2", { id = 70, user = "joueurL2", x = 879.5, y = 879.5, z = 0, trait = false, level = 0 })
        H:run(2)
        local d2 = { id = 997, x = 879.5, y = 879.5, z = 4.5, hx = 1, hy = 0, state = "mounted" }
        Sim.listener = {}
        local okL, errL = pcall(Sim.landWithPassenger, d2)
        Sim.listener = lis
        H:check(okL, "Sim.landWithPassenger (grand lac) : " .. tostring(errL))
        H:check(d2.lx and not W:isLake(math.floor(d2.lx), math.floor(d2.ly)) and d2.ground == 0,
            string.format("grand lac : dragon posé sur l'eau avec son passager (en %s,%s)", tostring(d2.lx), tostring(d2.ly)))
        local tL = H.now
        L.env.DragonBloodline.Ride.abort(lp(L), "banc : dragon disparu au milieu du grand lac")
        local okL2 = H:runUntil(function() return L.env.DragonBloodline.Ride.ashore == nil and not onLake(L) end, 25, 0.1)
        say("grand lac : %d demande(s) au serveur, %d réponse(s) ; joueur en %.1f,%.1f",
            #H.net:find({ dir = "C>S", cmd = "shore", from = "L2", since = tL }),
            #H.net:find({ dir = "S>C", cmd = "shore", to = "L2", since = tL, delivered = true }), lp(L)._x, lp(L)._y)
        H:check(okL2, string.format("grand lac : laissé sur l'eau, rive pas demandée au serveur (en %.1f,%.1f)", lp(L)._x, lp(L)._y))
        H:disconnect(L)
        -- 10. un Dragonnier qui voit l'aide (4 s après son arrivée) pendant qu'il est mené à la rive : le message de l'aide
        -- n'efface pas la marche de la copie du serveur (avant : envoyé à part, sans la marque)
        local Hh = H:connect("H2", { id = 71, user = "joueurH2", x = 879.5, y = 862.5, z = 0, trait = true, level = 1,
            md = { DBL_ashore = true } })
        local okH = H:runUntil(function() return (H:serverPlayerModData(71) or {}).DBL_hinted == true end, 10, 0.05)
        local smh = U.deepcopy(H:serverPlayerModData(71) or {})
        H:check(okH, "aide du dragonnier pas notée dans la copie du serveur")
        H:check(Hh.env.DragonBloodline.Ride.ashore ~= nil, "banc : marche vers la rive finie avant l'aide (cas pas essayé)")
        H:check(smh.DBL_ashore == true, "aide vue pendant la marche vers la rive : marque effacée de la copie du serveur")
        local okH2 = H:runUntil(function() return Hh.env.DragonBloodline.Ride.ashore == nil and not onLake(Hh) end, 12, 0.1)
        H:check(okH2, string.format("Dragonnier mené à la rive pendant l'aide : laissé sur l'eau (en %.1f,%.1f)", lp(Hh)._x, lp(Hh)._y))
        H:disconnect(Hh)
        -- 11. 0.10.17 : saut en parachute au-dessus du lac (Knox Parachute ne cherche la terre qu'à 8 cases : vu en jeu le
        -- 2026-12-22, personnage posé sur l'eau, bloqué). La réponse au saut est appelée directement (Ride.finishJump),
        -- la descente sous la voile est faite à la main.
        local function inAir(P, x, y, z)
            local q = lp(P)
            q:setX(x); q:setY(y); q:setZ(z); q:setLastX(x); q:setLastY(y); q:setLastZ(z)
        end
        local J = H:connect("J2", { id = 72, user = "joueurJ2", x = 590.5, y = 650.5, z = 0, trait = false, level = 0 })
        local JR = J.env.DragonBloodline.Ride
        H:run(2)
        inAir(J, 630.5, 645.5, 3)
        JR.finishJump(lp(J), { id = 996, x = 630.5, y = 645.5, z = 3, hx = 1, hy = 0 })
        for _ = 1, 15 do lp(J):setZ(3); H:run(0.1) end      -- sous la voile (le banc n'a pas Knox Parachute : retenu)
        H:check((H:serverPlayerModData(72) or {}).DBL_ashore == true, "saut au-dessus du lac : marque pas envoyée au serveur")
        H:check(JR.ashore == nil and math.abs(lp(J)._x - 630.5) < 0.01 and math.abs(lp(J)._y - 645.5) < 0.01,
            string.format("saut : déplacé pendant la descente (en %.1f,%.1f)", lp(J)._x, lp(J)._y))
        lp(J):setZ(0); lp(J):setLastZ(0)                    -- posé sur l'eau
        local okJ = H:runUntil(function() return JR.ashore == nil and JR.jumpWatch == nil and not onLake(J) end, 15, 0.1)
        H:check(okJ, string.format("saut en parachute posé sur le lac : laissé sur l'eau (en %.1f,%.1f)", lp(J)._x, lp(J)._y))
        H:run(1.5)
        H:check((H:serverPlayerModData(72) or {}).DBL_ashore == nil, "saut posé sur la rive : marque restée sur le serveur")
        -- coupé pendant la descente : revenu sur l'eau, mené à la rive
        inAir(J, 630.5, 645.5, 3)
        JR.finishJump(lp(J), { id = 996, x = 630.5, y = 645.5, z = 3, hx = 1, hy = 0 })
        for _ = 1, 15 do lp(J):setZ(3); H:run(0.1) end
        local smj = U.deepcopy(H:serverPlayerModData(72) or {})
        H:disconnect(J)
        H:run(1)
        local J3 = H:connect("J3", { id = 73, user = "joueurJ2", x = 630.5, y = 645.5, z = 0, trait = false, level = 0, md = smj })
        local okJ3 = H:runUntil(function() return J3.env.DragonBloodline.Ride.ashore == nil and lp(J3)._z < 0.05
            and not onLake(J3) end, 20, 0.1)
        H:check(okJ3, string.format("coupé pendant la descente en parachute, revenu sur l'eau : laissé là (en %.1f,%.1f)",
            lp(J3)._x, lp(J3)._y))
        H:disconnect(J3)
        -- 12. 0.10.17 (relecture du 2026-12-22) : loin de toute rive (l'Ohio fait près de 300 cases au nord de West Point :
        -- rive à 145 cases du milieu, plus loin que ce que cherchent le jeu et le serveur). L'endroit sec survolé
        -- (Ride.noteDry) part au serveur une fois en quittant la terre ; revenu au milieu du grand lac, sans rive vue par le
        -- serveur (Sim.SHORE_FAR ramené à 50 pour ce cas : rive à 60), il est mené de là, la rive cherchée à chaque bond.
        local P = H:connect("P2", { id = 74, user = "joueurP2", x = 810.5, y = 879.5, z = 0, trait = false, level = 0 })
        local PR = P.env.DragonBloodline.Ride
        H:run(2)
        PR.noteDry(lp(P))                                   -- au-dessus de la terre, à l'ouest du grand lac
        H:check(PR.lastDry ~= nil and not W:isLake(math.floor(PR.lastDry.x), math.floor(PR.lastDry.y)),
            "endroit sec survolé pas noté")
        inAir(P, 879.5, 879.5, 3)                           -- au-dessus du milieu du lac
        local tP = H.now
        for _ = 1, 12 do PR.noteDry(lp(P)); H:run(0.5) end
        local flagsP = 0
        for _, m in ipairs(H.net:find({ dir = "C>S", cmd = "flags", from = "P2", since = tP })) do
            if type(m.args) == "table" and m.args.dx ~= nil then flagsP = flagsP + 1 end
        end
        local smP = U.deepcopy(H:serverPlayerModData(74) or {})
        H:check(type(smP.DBL_dryX) == "number" and not W:isLake(math.floor(smP.DBL_dryX), math.floor(smP.DBL_dryY)),
            "au-dessus du lac : dernier endroit sec pas gardé dans la copie du serveur")
        H:check(flagsP == 1, string.format("6 s au-dessus du lac : %d envois de l'endroit sec (1 attendu)", flagsP))
        H:disconnect(P)
        H:run(1)
        local farS = Sim.SHORE_FAR
        Sim.SHORE_FAR = 50
        smP.DBL_mounted = 995                               -- sauvegardé en selle, revenu au niveau de l'eau
        local P3 = H:connect("P3", { id = 75, user = "joueurP2", x = 879.5, y = 879.5, z = 0, trait = false, level = 0, md = smP })
        local P3R = P3.env.DragonBloodline.Ride
        local jP, mP, gP, lastP, lxP, lyP = 0, 0, 99, nil, 879.5, 879.5
        local prP = H:onFrame(function(c)
            if c ~= P3 then return end
            local j = U.dist2(lxP, lyP, lp(P3)._x, lp(P3)._y)
            if j > 1 then
                jP = jP + 1
                mP = math.max(mP, j)
                if lastP then gP = math.min(gP, (H.now - lastP) / 1000) end
                lastP = H.now
            end
            lxP, lyP = lp(P3)._x, lp(P3)._y
        end)
        local okP = H:runUntil(function() return P3R.ashore == nil and P3R.rejoinUntil == nil and lp(P3)._z < 0.05
            and not onLake(P3) end, 40, 0.1)
        H:removeProbe(prP)
        Sim.SHORE_FAR = farS
        say("grand lac, rive hors de vue du serveur : %d bonds (au plus %.1f cases, %.1f s au moins entre deux), sur la rive en %.1f,%.1f",
            jP, mP, gP, lp(P3)._x, lp(P3)._y)
        H:check(okP, string.format("revenu au milieu du grand lac, sans rive vue par le serveur : laissé sur l'eau (en %.1f,%.1f)",
            lp(P3)._x, lp(P3)._y))
        H:check(mP <= 10.01 and gP >= 1.4, string.format("bonds de %.1f cases à %.1f s d'écart", mP, gP))
        H:run(1.5)
        H:check((H:serverPlayerModData(75) or {}).DBL_ashore == nil, "grand lac : marque restée sur le serveur une fois sur la rive")
        H:disconnect(P3)
        H:run(1)
        -- la rive trouvée par le serveur (à 60 cases) remplace la marche vers un endroit sec plus loin (coin du lac)
        local smQ = U.deepcopy(H:serverPlayerModData(75) or {})
        smQ.DBL_mounted, smQ.DBL_dryX, smQ.DBL_dryY = 995, 810.5, 810.5
        local tQ = H.now
        local P4 = H:connect("P4", { id = 76, user = "joueurP2", x = 879.5, y = 879.5, z = 0, trait = false, level = 0, md = smQ })
        local P4R = P4.env.DragonBloodline.Ride
        local okQ = H:runUntil(function() return P4R.ashore == nil and P4R.rejoinUntil == nil and lp(P4)._z < 0.05
            and not onLake(P4) end, 40, 0.1)
        local ans = H.net:find({ dir = "S>C", cmd = "shore", to = "P4", since = tQ, delivered = true })
        local a1 = ans[1] and ans[1].args or {}
        H:check(okQ, string.format("grand lac, endroit sec au coin : laissé sur l'eau (en %.1f,%.1f)", lp(P4)._x, lp(P4)._y))
        H:check(#ans >= 1 and type(a1.x) == "number" and U.dist2(lp(P4)._x, lp(P4)._y, a1.x, a1.y) < 0.1,
            string.format("rive du serveur (%s,%s) pas suivie : sur la rive en %.1f,%.1f", tostring(a1.x), tostring(a1.y),
            lp(P4)._x, lp(P4)._y))
        H:disconnect(P4)
        -- 0.10.18 (relecture du 2026-12-22) : pendant une marche lointaine, le serveur (qui voit à 100 cases, le jeu à 45)
        -- est redemandé toutes les 30 cases parcourues tant que le jeu ne voit pas la rive, pas à chaque bond (71 ms de
        -- recherche pour lui à chaque demande, mesurés sur le serveur dédié au milieu de l'Ohio). Ici le jeu ne voit qu'à 5 cases, le serveur
        -- aussi pendant 8 s, puis à 100 : sa réponse est suivie.
        H:run(1)
        local smR = U.deepcopy(H:serverPlayerModData(76) or {})
        smR.DBL_mounted, smR.DBL_dryX, smR.DBL_dryY = 995, 810.5, 810.5
        Sim.SHORE_FAR = 5
        local tR = H.now
        local P5 = H:connect("P5", { id = 77, user = "joueurP2", x = 879.5, y = 879.5, z = 0, trait = false, level = 0, md = smR })
        local P5R = P5.env.DragonBloodline.Ride
        P5.env.DragonBloodline.Sim.SHORE_RADIUS = 5
        H:run(8)
        Sim.SHORE_FAR = farS
        local okR = H:runUntil(function() return P5R.ashore == nil and P5R.rejoinUntil == nil and lp(P5)._z < 0.05
            and not onLake(P5) end, 40, 0.1)
        local askR = H.net:find({ dir = "C>S", cmd = "shore", from = "P5", since = tR })
        local gapR = 99
        for k = 2, #askR do gapR = math.min(gapR, (askR[k].t - askR[k - 1].t) / 1000) end
        local ansR = H.net:find({ dir = "S>C", cmd = "shore", to = "P5", since = tR, delivered = true })
        local aR = ansR[#ansR] and ansR[#ansR].args or {}
        say("grand lac, serveur redemandé pendant la marche : %d demandes (%.1f s au moins entre deux), %d réponse(s) ; "
            .. "sur la rive en %.1f,%.1f", #askR, gapR, #ansR, lp(P5)._x, lp(P5)._y)
        H:check(okR, string.format("grand lac, serveur redemandé : laissé sur l'eau (en %.1f,%.1f)", lp(P5)._x, lp(P5)._y))
        H:check(#askR >= 2 and #ansR >= 1 and type(aR.x) == "number" and U.dist2(lp(P5)._x, lp(P5)._y, aR.x, aR.y) < 0.1,
            string.format("marche lointaine : serveur pas redemandé, ou sa rive pas suivie (%d demandes, %d réponses)",
            #askR, #ansR))
        H:check(gapR >= 4.4, string.format("marche lointaine : serveur redemandé %.1f s après la demande d'avant (toutes les "
            .. "30 cases, 3 bonds de 1,5 s, attendu)", gapR))
        H:disconnect(P5)
        return string.format("au-dessus du lac : dragon posé sur la rive en %.1f,%.1f ; passager mené à la rive en %d bonds", d.lx, d.ly, jumps)
    end }

    -- ================================================================ scénarios de la 0.4 (docs/plan_0.4.md)
    -- Un nouveau dragonnier D (métier : bonus 2, niveau choisi par le banc sur sa copie du serveur, renvoyée à son
    -- jeu chaque seconde), puis E (dragonnier) pour le propriétaire. Progression activée. Le mod de référence ne
    -- les connaît pas (autotest : sautés).
    -- Ce qu'un client a dit au serveur en arrivant : sans « hello », pas de dragon créé ni d'état complet (« snap »).
    local function helloInfo(name)
        return string.format(" (« hello » envoyé par %s : %d, « snap » reçu : %d)", name,
            #H.net:find({ dir = "C>S", from = name, cmd = "hello", module = NET }),
            #H.net:find({ dir = "S>C", to = name, cmd = "snap", delivered = true }))
    end
    local function ownDragon(user)
        for _, d in ipairs(H:serverDragons()) do if d.owner == user then return d end end
        return nil
    end
    local function ownCount(user)
        local n = 0
        for _, d in ipairs(H:serverDragons()) do if d.owner == user then n = n + 1 end end
        return n
    end
    local function setLevel(c, lv) sp(c)._xp = lv <= 0 and 0 or Stubs.PERK_TOTAL[lv] end
    local function saddle() return S.env.DragonBloodline.saddleLevels() end
    local function lastRideQ(c)
        local l = H.net:find({ dir = "C>S", from = c.name, cmd = "ride" })
        return (#l > 0 and type(l[#l].args) == "table" and l[#l].args.q) or 0
    end
    -- état « ride » forgé par le cavalier lui-même (numéro juste après son dernier : ses vrais messages suivants
    -- restent acceptés)
    local function forgeRide(c, id, x, y, z)
        c.env.sendClientCommand(lp(c), NET, "ride", { i = id, q = lastRideQ(c) + 0.5, x = x, y = y, z = z, a = 1, b = 0,
                                                       u = 0, w = 0, m = "fly", f = 1, g = 0 })
    end
    local function haloSince(c, t, text)
        for _, h in ipairs(c.halos) do if h.t >= t and h.text == text then return true end end
        return false
    end
    local function landed(c)
        local e = drawnNear(c, lp(c)._x, lp(c)._y, 3)
        return e and e.anim == "idle"
    end
    local function landNow(c)
        H:pilot(c, { down = true })
        local ok = H:runUntil(function() return landed(c) end, 15, 0.1)
        H:stopPilot(c)
        H:run(0.6)
        return ok
    end
    -- son dragon (sur le serveur) posé près de lui : un autre dragon posé à côté ne compte pas
    local function ownLandedNear(c)
        local d = ownDragon(c.spec.user)
        return d and d.state == "landed" and U.dist2(d.x, d.y, lp(c)._x, lp(c)._y) < 8
    end
    local function callAndMount(c)
        local t0 = H.now
        H:press(c, KEY.action)
        local ok = H:runUntil(function() return ownLandedNear(c) end, 70, 0.2)
        H:check(ok, c.name .. " : son dragon n'est pas posé près de lui 70 s après l'appel")
        H:run(1.0)
        H:press(c, KEY.action)
        H:check(H:runUntil(function() return seated(c) end, 3), c.name .. " n'est pas monté sur son dragon")
        H:run(0.5)
        return t0
    end
    local function xpOf(user, n, since)
        local k = 0
        for _, e in ipairs(H.xpLog) do
            if e.user == user and e.t >= (since or 0) and (n == nil or math.abs(e.n - n) < 1e-9) and not e.noMult then k = k + 1 end
        end
        return k
    end
    -- souffles acceptés par le serveur depuis t : sa réponse « bres » au cavalier D (une par souffle accepté ; les
    -- « breathFx » partent, eux, à chaque joueur proche)
    local function breathFxSince(t)
        return #H.net:find({ dir = "S>C", cmd = "bres", to = "D", since = t })
    end

    SC[#SC + 1] = { id = "j", v04 = true, title = "0.4 — D (dragonnier, niveau 0) : paliers chez le joueur et refusés par le serveur", fn = function()
        sandbox("Progression", true); sandbox("WildDragons", 0); sandbox("AttackChance", 0)
        local D = H:connect("D", { id = 20, user = "joueurD", x = 96.5, y = 128.5, z = 0, trait = true, level = 0 })
        ctx.D = D
        H:run(2)
        local d = ownDragon("joueurD")
        H:check(d and d.state == "away" and d.wild == false and d.nameId, "pas de dragon créé au nid pour D à son bonjour")
        H:check(U.dist2(d.x, d.y, lp(D)._x, lp(D)._y) > 90, "le nid de D n'est pas loin de lui")
        for _, e in ipairs(H.net:find({ dir = "S>C", cmd = "dst" })) do
            H:check(e.to == "D" or type(e.args) ~= "table" or e.args.i ~= d.id, "« dst » du dragon de D envoyé à " .. e.to)
        end
        H:check(#H.net:find({ dir = "S>C", cmd = "dst", to = "D", delivered = true,
            where = function(e) return type(e.args) == "table" and e.args.i == d.id end }) > 0, "D n'a pas reçu la description de son dragon (dst)")
        callAndMount(D)
        local id = ownDragon("joueurD").id
        H:check(ownCount("joueurD") == 1, "plusieurs dragons pour le compte de D")
        -- altitude : 2 étages au-dessus du sol au niveau 0
        H:pilot(D, { z = 7 })
        H:run(5)
        H:stopPilot(D)
        H:run(0.5)
        local sd = ownDragon("joueurD")
        say("niveau 0 : D à z %.2f, son dragon sur le serveur à z %.2f (plafond %.2f)", lp(D)._z, sd.z, 2 + saddle())
        H:check(lp(D)._z <= 2 + saddle() + 0.15 and lp(D)._z >= 2 + saddle() - 0.3, "niveau 0 : D vole plus haut que 2 étages")
        -- le message forgé n'est gardé que jusqu'au vrai message suivant (100 ms) : on regarde le dragon du serveur
        -- à chaque tic
        local zMax, xDev, x0 = 0, 0, nil
        local probe = H:onServerTick(function()
            local o = ownDragon("joueurD")
            if o then
                zMax = math.max(zMax, o.z)
                if x0 then xDev = math.max(xDev, math.abs(o.x - x0)) end
            end
        end)
        forgeRide(D, id, sd.x, sd.y, 6.5)
        H:run(0.4)
        local zForged = zMax
        H:check(zForged <= 2 + saddle() + 0.4, string.format("serveur : « ride » forgé à z 6,5 accepté au niveau 0 (z %.2f)", zForged))
        x0 = ownDragon("joueurD").x
        -- (0.6) on lit aussi ce que le serveur garde de chaque message (Server.limitRide) : le vrai message suivant
        -- peut arriver dans le même tic que le faux et effacer le saut avant que la sonde ne le voie
        -- ; et le faux message est renvoyé tant que le serveur ne l'a pas traité (arrivé après un vrai message plus
        -- récent, il est jeté comme périmé : rien à vérifier)
        local SV = S.env.DragonBloodline.Server
        local limitRide0 = SV.limitRide
        local forgedSeen = false
        SV.limitRide = function(d0, p0, fx, ...)
            local rx, ry, rz, rg, ru, rw = limitRide0(d0, p0, fx, ...)
            if math.abs(fx - (x0 + 6)) < 0.01 then forgedSeen = true end
            xDev = math.max(xDev, math.abs(rx - x0))
            return rx, ry, rz, rg, ru, rw
        end
        for _ = 1, 8 do
            forgeRide(D, id, x0 + 6, sd.y, sd.z)
            H:run(0.4)
            if forgedSeen then break end
        end
        SV.limitRide = limitRide0
        H:removeProbe(probe)
        H:check(forgedSeen, "serveur : le faux message « ride » (saut de 6 cases) n'a jamais été traité")
        H:check(xDev < 3, string.format("serveur : saut de 6 cases en 0,1 s accepté (vitesse du niveau 0) : %.1f", xDev))
        -- vitesse annoncée : bornée à celle du palier ; sinon le regard devant pour les toits (3 + 0,9 × v cases)
        -- atteindrait le bâtiment à 17 cases et relèverait le plafond (relecture 0.4, point 6)
        H:check(H:pilotTo(D, { x = 108, y = 112, z = 2.5 }, 15), "D n'atteint pas le point près du bâtiment")
        H:stopPilot(D)
        H:run(0.5)
        do
            local o = ownDragon("joueurD")
            local bx, by = 122.5, 102.5                -- milieu du bâtiment du banc (toit à l'étage 2)
            local dx, dy = bx - o.x, by - o.y
            local dist = math.sqrt(dx * dx + dy * dy)
            local v = math.min(30, (dist - 3) / 0.9)
            local zTop = 0
            local pr = H:onServerTick(function() zTop = math.max(zTop, ownDragon("joueurD").z) end)
            for _ = 1, 3 do                            -- (un message forgé arrivé après le vrai suivant est ignoré)
                local q = ownDragon("joueurD")
                D.env.sendClientCommand(lp(D), NET, "ride", { i = id, q = lastRideQ(D) + 0.5, x = q.x, y = q.y, z = 3.7,
                    a = dx / dist, b = dy / dist, u = v * dx / dist, w = v * dy / dist, m = "fly", f = 1, g = 0 })
                H:run(0.15)
            end
            H:run(0.2)
            H:removeProbe(pr)
            say("vitesse annoncée %.1f cases/s vers le bâtiment à %.1f cases : dragon du serveur au plus à z %.2f", v, dist, zTop)
            H:check(zTop <= 2 + saddle() + 0.4, string.format("serveur : vitesse annoncée (%.0f cases/s) crue, le plafond monte "
                .. "au-dessus du toit lointain (z %.2f)", v, zTop))
        end
        H:run(1.0)
        H:check(seated(D), "D a perdu son dragon après les messages forgés")
        H:check(landNow(D), "D ne s'est pas posé")
        -- souffle refusé au niveau 0
        local t1 = H.now
        H:press(D, KEY.fire)
        H:run(0.5)
        H:check(#H.net:find({ dir = "C>S", from = "D", cmd = "breath", since = t1 }) == 0, "niveau 0 : le jeu de D envoie un souffle")
        local ch = ownDragon("joueurD").charges
        D.env.sendClientCommand(lp(D), NET, "breath", { i = id, x = sd.x + 5, y = sd.y, z = 0, a = 1, b = 0, r = 8 })
        H:run(0.5)
        H:check(breathFxSince(t1) == 0 and ownDragon("joueurD").charges == ch, "serveur : souffle forgé accepté au niveau 0")
        -- passager refusé au niveau 0, permis au niveau 4 (lien de 60 dès le départ : seul le palier refuse)
        setBond(id, 60)
        local e = drawnNear(B, lp(D)._x, lp(D)._y, 20)
        H:check(e, "B ne voit pas le dragon de D")
        H:walkTo(B, e.x - e.hx * 2.5 + e.hy * 1.0, e.y - e.hy * 2.5 - e.hx * 1.0, 20)
        local t2 = H.now
        H:press(B, KEY.action)
        B.env.sendClientCommand(lp(B), NET, "board", { i = id })
        H:run(1.5)
        H:check(not lp(B)._sit and #seatMsgs(t2, function(a) return a.p == B.spec.id end) == 0, "passager accepté au niveau 0 (palier 4)")
        setLevel(D, 4)
        H:run(1.5)
        H:press(B, KEY.action)
        H:check(H:runUntil(function() return seated(B) end, 3), "niveau 4 : B ne monte pas derrière D")
        H:run(0.5)
        H:press(B, KEY.action)
        H:check(H:runUntil(function() return not lp(B)._sit end, 3), "B ne redescend pas")
        H:walk(B, lp(B)._x + 6, lp(B)._y)
        -- niveau 4 : souffle sans vrai incendie ; niveau 5 : incendie
        local hx, hy = e.hx, e.hy
        local tx, ty = math.floor(e.x + hx * 5), math.floor(e.y + hy * 5)
        H.world:addTree(tx, ty)
        H:run(0.5)
        local t3 = H.now
        H:press(D, KEY.fire)
        H:run(2.0)
        H:check(breathFxSince(t3) > 0, "niveau 4 : souffle pas relayé")
        H:check(#serverFiresSince(t3) == 0, "niveau 4 : vrai incendie allumé (palier 5)")
        setLevel(D, 5)
        H:run(5.0)
        local t4 = H.now
        H:press(D, KEY.fire)
        H:run(2.0)
        H:check(#serverFiresSince(t4) >= 1, "niveau 5 : le souffle n'allume pas l'arbre")
        ctx.id = id
        return string.format("plafond 2 étages (serveur : ride forgé à z 6,5 ramené à z %.2f), saut forgé limité, souffle et "
            .. "passager refusés au niveau 0, passager au niveau 4, vrai incendie au niveau 5", zForged)
    end }

    SC[#SC + 1] = { id = "k", v04 = true, deps = { "j" }, title = "0.4 — XP de la compétence : donnée par le serveur, une seule fois", fn = function()
        local D = ctx.D
        local t0 = H.now
        local xp0 = sp(D)._xp
        local lost0 = #H.xpLost
        -- en plein air, la copie du serveur n'a pas de case : elle n'est pas « dans le monde » et addXp ne ferait
        -- rien (relecture 0.4, point 1) : l'XP du vol doit être gardée, puis versée une fois posé
        local outside = 0
        local probe = H:onServerTick(function() if not sp(D)._inWorld then outside = outside + 1 end end)
        H:pilot(D, { z = 2.6 })
        H:run(14)
        -- 0.10.9 : le jeu de D renvoie sa copie entière de ses données (la barre d'accès rapide du jeu le fait à chaque
        -- vêtement changé, ISHotbar.savePosition) : la réserve, gardée par le serveur, n'en dépend pas
        lp(D):transmitModData()
        H:run(8)
        H:stopPilot(D)
        H:check(landNow(D), "D ne s'est pas posé")
        H:run(2.5)
        H:removeProbe(probe)
        local got = 0
        for _, e in ipairs(H.xpLog) do if e.user == "joueurD" and e.t >= t0 and not e.noMult then got = got + e.n end end
        say("XP du serveur pour D : %.0f (vol + atterrissage) ; serveur %.1f → %.1f ; jeu de D %.1f ; hors du monde %d tic(s), "
            .. "%d appel(s) à addXp perdu(s)", got, xp0, sp(D)._xp, lp(D)._xp, outside, #H.xpLost - lost0)
        H:check(outside > 50, "la copie du serveur de D est restée « dans le monde » en plein vol (banc)")
        H:check(#H.xpLost == lost0, "addXp appelé alors que D n'était pas dans le monde : XP perdue (garder l'XP en réserve)")
        H:check(got >= 5 - 1e-9 and got <= 6 + 1e-9, string.format("XP du vol et de l'atterrissage : %.1f (attendu 2 ou 3 de vol + 3)", got))
        H:check(xpOf("joueurD", 3, t0) <= 1, "XP d'atterrissage donnée deux fois")
        H:check((D.stats.clientAddXp or 0) == 0 and (D.stats.clientXp or 0) == 0, "le jeu de D se donne de l'XP lui-même")
        H:check(math.abs(lp(D)._xp - sp(D)._xp) < 1e-6, "l'XP du serveur n'est pas arrivée chez D")
        -- appel : +2, au plus une fois par heure de jeu (1 h = 150 s ici)
        H:press(D, KEY.action)
        H:check(H:runUntil(function() return not lp(D)._sit end, 3), "D ne descend pas")
        -- le dragon posé est emmené à 80 cases (les états périodiques du serveur le montrent là-bas chez D) :
        -- l'appel suivant le fait revenir (appel réussi)
        local function sendFar()
            for _, d in pairs(S.modData.DragonBloodline.dragons) do
                if d.owner == "joueurD" then d.x = d.x + 80 end
            end
            H:run(0.8)
        end
        local lastCall = nil
        for _, e in ipairs(H.xpLog) do if e.user == "joueurD" and e.n == 2 then lastCall = e.t end end
        sendFar()
        local t1 = H.now
        H:press(D, KEY.action)
        H:run(1.0)
        H:check(haloSince(D, t1, "IGUI_DBL_Calling"), "D n'a pas rappelé son dragon (posé à 80 cases)")
        local want = (H.now - (lastCall or -1e12)) >= 150000 and 1 or 0
        H:check(xpOf("joueurD", 2, t1) == want, string.format("XP d'appel : %d (attendu %d, %.0f s après la précédente)",
            xpOf("joueurD", 2, t1), want, (H.now - (lastCall or 0)) / 1000))
        H:check(H:runUntil(function() return ownLandedNear(D) end, 70, 0.2), "le dragon de D ne revient pas")
        H:run(10.5)                                -- l'appel suivant (le jeu en impose 10 s)
        sendFar()
        local t2 = H.now
        H:press(D, KEY.action)
        H:run(1.0)
        H:check(haloSince(D, t2, "IGUI_DBL_Calling"), "D n'a pas rappelé son dragon une deuxième fois")
        H:check(xpOf("joueurD", 2, t2) == 0, "XP d'appel donnée deux fois dans la même heure de jeu")
        H:check(H:runUntil(function() return ownLandedNear(D) end, 70, 0.2), "le dragon de D ne revient pas")
        H:run(1.0)
        H:press(D, KEY.action)
        H:check(H:runUntil(function() return seated(D) end, 3), "D ne remonte pas")
        return string.format("%.0f XP de vol et d'atterrissage gardées en l'air puis versées, appel une fois par heure, "
            .. "rien donné par le jeu de D", got)
    end }

    SC[#SC + 1] = { id = "l", v04 = true, deps = { "k" }, title = "0.4 — endurance : avertissement, atterrissage forcé, pas de décollage sous 30 %", fn = function()
        local D = ctx.D
        local id = ctx.id
        local function srv() for _, d in pairs(S.modData.DragonBloodline.dragons) do if d.owner == "joueurD" then return d end end end
        H:pilot(D, { z = 2.6 })
        H:run(3)
        -- le sol « g » annoncé par le joueur n'est pas cru : un jeu modifié qui annonce un sol juste sous la selle
        -- (« posé ») en plein vol ne doit pas reposer son dragon (relecture 0.4, point 3)
        do
            local sad = saddle()
            local orig = D.env.sendClientCommand
            D.env.sendClientCommand = function(pl, m, c, a)
                if c == "ride" and type(a) == "table" and type(a.z) == "number" then a.g = math.ceil(a.z - sad - 0.05) end
                return orig(pl, m, c, a)
            end
            srv().stamina = 0.5
            H:run(10)
            D.env.sendClientCommand = orig
            say("« g » forgé pendant 10 s de vol : endurance 0,500 → %.3f, sol du serveur %s, dragon à z %.2f",
                srv().stamina, tostring(srv().ground), srv().z)
            H:check(srv().stamina < 0.49, string.format("serveur : sol annoncé par le joueur cru, le dragon se repose en vol "
                .. "(endurance 0,500 → %.3f)", srv().stamina))
            H:run(1)
        end
        local t0 = H.now
        srv().stamina = 0.2515
        H:run(2)
        H:check(haloSince(D, t0, "IGUI_DBL_StaminaLow"), "pas d'avertissement à 25 % chez D")
        local t1 = H.now
        srv().stamina = 0.004
        -- D continue de monter et d'avancer : le dragon doit se poser quand même (0.10.9 : en avançant, le décollage
        -- automatique le remontait sous TAKEOFF_ALT, et il ne se posait jamais)
        H:pilot(D, { z = 7, x = lp(D)._x + 400, y = lp(D)._y + 400 })
        local ok = H:runUntil(function() return srv().tired == true end, 3)
        H:run(0.3)
        H:check(ok and haloSince(D, t1, "IGUI_DBL_StaminaOut"), string.format("épuisé : pas de texte chez D (épuisé sur le "
            .. "serveur : %s, endurance %.3f)", tostring(srv().tired), srv().stamina or -1))
        local zAir = srv().z
        local zHi = 0
        local probeA = H:onServerTick(function() zHi = math.max(zHi, srv().z) end)
        forgeRide(D, id, srv().x, srv().y, zAir + 2)
        H:run(0.4)
        H:removeProbe(probeA)
        H:check(zHi <= zAir + 0.05, string.format("serveur : dragon épuisé qui remonte (%.2f → %.2f)", zAir, zHi))
        -- épuisé, le serveur le fait descendre lui-même (relecture 0.4, point 4) : un jeu modifié qui garde son altitude
        do
            local zKeep = srv().z
            local orig = D.env.sendClientCommand
            D.env.sendClientCommand = function(pl, m, c, a)
                if c == "ride" and type(a) == "table" then a.z = zKeep end
                return orig(pl, m, c, a)
            end
            H:run(1.5)
            D.env.sendClientCommand = orig
            say("épuisé, altitude gardée par un jeu modifié : serveur %.2f → %.2f en 1,5 s", zKeep, srv().z)
            H:check(srv().z <= math.max(zKeep - 0.9, saddle() + 0.02), string.format("serveur : dragon épuisé gardé en l'air "
                .. "(%.2f → %.2f en 1,5 s)", zKeep, srv().z))
        end
        local down = H:runUntil(function() return landed(D) end, 8, 0.1)
        H:stopPilot(D)
        H:check(down, string.format("épuisé : le dragon de D ne s'est pas posé tout seul (z %.2f)", lp(D)._z))
        H:run(3.0)                                  -- (un même texte de refus au plus toutes les 2,5 s)
        local t2 = H.now
        H:pilot(D, { z = 3 })
        H:run(2)
        H:stopPilot(D)
        H:check(landed(D) and haloSince(D, t2, "IGUI_DBL_TooTired"), "sous 30 % : D décolle")
        local g = srv().z
        local zTop = 0
        local probe = H:onServerTick(function() zTop = math.max(zTop, srv().z) end)
        forgeRide(D, id, srv().x, srv().y, g + 1.5)
        H:run(0.4)
        H:check(zTop <= g + 0.05, "serveur : décollage forgé accepté (dragon épuisé)")
        srv().tired, srv().stamina = false, 0.2     -- pas épuisé, mais sous 30 %
        zTop = 0
        forgeRide(D, id, srv().x, srv().y, g + 1.5)
        H:run(0.4)
        H:removeProbe(probe)
        H:check(zTop <= g + 0.05, "serveur : décollage forgé accepté sous 30 %")
        srv().stamina = 0.0
        srv().tired = true
        local t3 = H.now
        H:check(H:runUntil(function() return srv().tired ~= true end, 50, 0.5), "le dragon ne se repose pas")
        say("reposé en %.0f s (endurance %.2f)", (H.now - t3) / 1000, srv().stamina)
        H:run(0.8)                                  -- le texte arrive avec la latence du réseau
        H:check(haloSince(D, t3, "IGUI_DBL_StaminaBack"), "pas de texte quand le dragon a repris son souffle")
        H:check(H:pilotTo(D, { z = 2.5 }, 6), "reposé : D ne redécolle pas")
        H:check(landNow(D), "D ne se repose pas au sol")
        return string.format("avertissement, atterrissage forcé, montée et décollage refusés (aussi sur le serveur), reposé en %.0f s",
            (H.now - t3) / 1000)
    end }

    SC[#SC + 1] = { id = "m", v04 = true, deps = { "l" }, title = "0.4 — souffle à charges : 3 charges, délai, 6 zombies au plus", fn = function()
        local D = ctx.D
        local id = ctx.id
        local function srv() for _, d in pairs(S.modData.DragonBloodline.dragons) do if d.owner == "joueurD" then return d end end end
        setLevel(D, 8)
        srv().charges, srv().chargeAt = 3, nil
        H:run(1.5)
        local e = drawnNear(D, lp(D)._x, lp(D)._y, 3)
        H:check(e, "D ne dessine pas son dragon")
        local function at(dist, lat) return e.x + e.hx * dist - e.hy * lat, e.y + e.hy * dist + e.hx * lat end
        local zs = {}
        local owners = { "C", "D", "B", "C", "D", "B", "C", "D" }
        for k = 1, 8 do
            local x, y = at(1.6 + k * 0.7, (k % 2 == 0) and 0.3 or -0.3)
            table.insert(zs, H.world:addZombie(x, y, 0, owners[k]))
        end
        H:run(0.6)
        local procs = { B = B, C = C, D = D }
        local function lit(t) local c = procs[t.owner].zombieById[t.id]; return c and c._onFire end
        local t0 = H.now
        H:press(D, KEY.fire)
        H:run(1.5)
        local n = 0
        for _, t in ipairs(zs) do if lit(t) then n = n + 1 end end
        say("souffle sur 8 zombies : %d en feu chez leur propriétaire", n)
        H:check(n == 6, "zombies enflammés par un souffle : " .. n .. " (6 au plus)")
        H:check(not lit(zs[7]) and not lit(zs[8]), "les plus proches d'abord")
        H:run(2.0); H:press(D, KEY.fire)
        H:run(3.5); H:press(D, KEY.fire)
        H:run(3.5)
        H:check(srv().charges == 0, "3 souffles : charges sur le serveur " .. tostring(srv().charges))
        local t1 = H.now
        H:press(D, KEY.fire)
        H:run(0.5)
        H:check(#H.net:find({ dir = "C>S", from = "D", cmd = "breath", since = t1 }) == 0 and haloSince(D, t1, "IGUI_DBL_NoCharge"),
            "4e souffle : le jeu de D l'envoie quand même (ou sans texte)")
        D.env.sendClientCommand(lp(D), NET, "breath", { i = id, x = e.x + e.hx * 5, y = e.y + e.hy * 5, z = 0, a = e.hx, b = e.hy, r = 8 })
        H:run(0.5)
        H:check(breathFxSince(t1) == 0, "serveur : souffle forgé sans charge accepté")
        local t2 = H.now
        H:check(H:runUntil(function() return srv().charges >= 1 end, 60, 0.5), "aucune charge revenue en 60 s")
        say("une charge revenue %.0f s après le premier souffle (20 minutes de jeu = 50 s)", (H.now - t0) / 1000)
        H:check(H.now - t0 >= 45000, "charge revenue trop vite")
        H:run(1.2)
        local t3 = H.now
        H:press(D, KEY.fire)
        H:run(0.6)
        H:check(breathFxSince(t3) > 0, "souffle refusé avec une charge revenue")
        srv().charges = 3                           -- (des charges : seul le délai peut refuser le suivant)
        D.env.sendClientCommand(lp(D), NET, "breath", { i = id, x = e.x + e.hx * 5, y = e.y + e.hy * 5, z = 0, a = e.hx, b = e.hy, r = 8 })
        H:run(0.5)
        H:check(breathFxSince(t3) == 1, "serveur : souffle forgé 0,6 s après le précédent accepté (délai de 3 s)")
        -- souffle forgé vers l'arrière : le cône suit le cap du dragon connu du serveur (relecture 0.4, point 6)
        H:run(3.5)
        local behind = {}
        for k = 1, 3 do table.insert(behind, H.world:addZombie(e.x - e.hx * (2 + k), e.y - e.hy * (2 + k), 0, "C")) end
        H:run(0.6)
        local t4 = H.now
        D.env.sendClientCommand(lp(D), NET, "breath", { i = id, x = e.x - e.hx * 5, y = e.y - e.hy * 5, z = 0, a = -e.hx,
                                                         b = -e.hy, r = 8, ox = e.x, oy = e.y,
                                                         t = { { x = math.floor(e.x - e.hx * 4), y = math.floor(e.y - e.hy * 4), z = 0, k = "flammable" } } })
        H:run(1.5)
        local litBehind = 0
        for _, t in ipairs(behind) do if C.zombieById[t.id] and C.zombieById[t.id]._onFire then litBehind = litBehind + 1 end end
        H:check(breathFxSince(t4) == 1, "le souffle forgé vers l'arrière n'a pas été traité")
        H:check(litBehind == 0 and #serverFiresSince(t4) == 0, string.format("serveur : souffle forgé vers l'arrière : %d zombie(s) "
            .. "derrière le dragon en feu, %d vrai(s) feu(x)", litBehind, #serverFiresSince(t4)))
        -- charge retirée à l'avance chez D, mais le message se perd : rendue après 2 s (relecture 0.4, point 8)
        H:run(3.5)
        srv().charges, srv().chargeAt, srv().stamina = 1, nil, 1
        H:run(1.5)                                  -- (« dst » : une charge, endurance pleine : plus de « dst » ensuite)
        local orig = D.env.sendClientCommand
        D.env.sendClientCommand = function(pl, m, c, a)
            if c == "breath" then return end        -- message perdu
            return orig(pl, m, c, a)
        end
        H:press(D, KEY.fire)
        H:run(0.5)
        D.env.sendClientCommand = orig
        H:run(3.2)
        local t5 = H.now
        H:press(D, KEY.fire)
        H:run(1.0)
        H:check(#H.net:find({ dir = "C>S", from = "D", cmd = "breath", since = t5 }) == 1 and breathFxSince(t5) == 1,
            "charge retirée à l'avance et jamais rendue : le jeu de D refuse sa dernière vraie charge")
        -- souffle ignoré par le serveur (point visé trop loin) : il redit le vrai nombre de charges (« dst »)
        H:run(3.5)
        srv().charges, srv().stamina = 2, 1
        H:run(1.5)
        local t6 = H.now
        D.env.sendClientCommand(lp(D), NET, "breath", { i = id, x = e.x + e.hx * 60, y = e.y + e.hy * 60, z = 0, a = e.hx, b = e.hy, r = 8 })
        H:run(0.8)
        H:check(#H.net:find({ dir = "S>C", cmd = "dst", to = "D", since = t6 }) >= 1, "souffle ignoré sans réponse : le jeu "
            .. "de D garde une charge de moins à l'écran")
        -- (0.10.26) le serveur coupe la propagation du feu des zombies du cône, puis la rend à ceux qui ne brûlent pas
        local cut, burning, noted = 0, 0, 0
        for _, t in ipairs(zs) do if S.zombieById[t.id] and S.zombieById[t.id]._spread == 0 then cut = cut + 1 end end
        H:check(cut == 8, "serveur : propagation coupée pour " .. cut .. " zombie(s) sur les 8 du cône")
        -- (dans chaque jeu, un zombie de plus, éteint : tous ceux du cône peuvent encore y brûler, et rien n'y serait rendu)
        local extra = {}
        for _, P in pairs(procs) do
            for _, t in ipairs(behind) do
                local z = P.zombieById[t.id]
                if z and not z._onFire then P.env.DragonBloodline.Dragon.hush(z); extra[#extra + 1] = z; break end
            end
        end
        H:check(#extra > 0, "aucun zombie éteint à portée des joueurs : la remise de la propagation n'est pas essayée")
        for _, P in ipairs(H.procs) do
            local Dr = P.env.DragonBloodline and P.env.DragonBloodline.Dragon
            for _, h in pairs(Dr and Dr.hushed or {}) do h.ms, noted = h.ms - Dr.HUSH_MS, noted + (P == S and 1 or 0) end
        end
        H:run(1.5)
        for _, P in pairs(procs) do
            for z in pairs(P.env.DragonBloodline.Dragon.hushed) do H:check(z._onFire, "joueur : zombies éteints retenus pour rien") end
        end
        for _, z in ipairs(extra) do H:check(z._spread == 6, "joueur : propagation pas rendue au zombie de plus") end
        for _, t in ipairs(zs) do
            local z = procs[t.owner].zombieById[t.id]
            H:check(z == nil or z._onFire or z._spread == 6, "joueur : propagation pas rendue à un zombie éteint")
        end
        for _, t in ipairs(zs) do
            local z = S.zombieById[t.id]
            if z and z._onFire then burning = burning + 1 end
            H:check(z and z._spread == (z._onFire and 0 or 6), "serveur : propagation " .. tostring(z and z._spread) .. ", en feu "
                .. tostring(z and z._onFire))
        end
        say("propagation du feu : 8 zombies coupés sur le serveur, %d notés, %d brûlent encore, rendue aux autres", noted, burning)
        return string.format("6 zombies sur 8 (les plus proches), 3 charges puis refus (joueur et serveur), recharge en %.0f s, "
            .. "délai, cône suivant le cap du dragon, charge prédite rendue", (H.now - t2) / 1000)
    end }

    SC[#SC + 1] = { id = "n", v04 = true, deps = { "m" }, title = "0.4 — ton dragon : propriétaire seul, sauvage non montable, renommer", fn = function()
        local D = ctx.D
        local id = ctx.id
        local function srv() for _, d in pairs(S.modData.DragonBloodline.dragons) do if d.owner == "joueurD" then return d end end end
        H:press(D, KEY.action)
        H:check(H:runUntil(function() return not lp(D)._sit end, 3), "D ne descend pas")
        H:run(1.0)
        local sd = srv()
        local E = H:connect("E", { id = 25, user = "joueurE", x = sd.x + 3, y = sd.y + 1, z = 0, trait = true, level = 10 })
        ctx.E = E
        H:run(2)
        H:check(ownDragon("joueurE") and ownDragon("joueurE").id ~= id, "E n'a pas son propre dragon")
        local t0 = H.now
        E.env.sendClientCommand(lp(E), NET, "mount", { i = id })
        H:run(1.0)
        H:check(#seatMsgs(t0, function(a) return a.r == E.spec.id end) == 0 and srv().r == nil, "E (autre dragonnier) monte le dragon de D")
        local t1 = H.now
        H:press(E, KEY.action)
        H:run(1.0)
        H:check(#seatMsgs(t1, function(a) return a.r == E.spec.id end) == 0, "la touche d'action de E monte le dragon de D")
        H:check(#H.net:find({ dir = "C>S", from = "E", cmd = "call", since = t1 }) == 1, "E n'appelle pas son propre dragon")
        -- un dragon sauvage posé à côté de D
        local md = S.modData.DragonBloodline
        local wid = md.nextId
        md.nextId = wid + 1
        md.dragons["d" .. math.floor(wid)] = { id = wid, wild = true, state = "landed", x = lp(D)._x + 1.5, y = lp(D)._y - 1.5,
            z = saddle(), ground = 0, hx = 1, hy = 0, t = 0, returnAt = 0, restUntil = S.env.DragonBloodline.hours() + 1, called = true }
        H:run(1.0)
        local t2 = H.now
        D.env.sendClientCommand(lp(D), NET, "mount", { i = wid })
        H:run(1.0)
        H:check(#seatMsgs(t2, function(a) return a.i == wid and a.r ~= nil end) == 0, "serveur : D monte un dragon sauvage")
        H:press(D, KEY.action)
        H:check(H:runUntil(function() return seated(D) end, 3), "D ne monte pas sur son dragon (un sauvage est posé à côté)")
        H:check(srv().r == D.spec.id, "D est monté sur un autre dragon que le sien")
        H:press(D, KEY.action)
        H:check(H:runUntil(function() return not lp(D)._sit end, 3), "D ne redescend pas")
        md.dragons["d" .. math.floor(wid)] = nil
        -- renommer
        local t3 = H.now
        D.env.sendClientCommand(lp(D), NET, "name", { i = id, n = "Braisette" })
        H:run(1.0)
        H:check(srv().name == "Braisette", "D n'a pas pu renommer son dragon")
        H:check(#H.net:find({ dir = "S>C", cmd = "dst", to = "D", since = t3, delivered = true,
            where = function(e) return type(e.args) == "table" and e.args.nm == "Braisette" end }) > 0, "le nouveau nom n'arrive pas chez D")
        E.env.sendClientCommand(lp(E), NET, "name", { i = id, n = "Volé" })
        D.env.sendClientCommand(lp(D), NET, "name", { i = id, n = string.rep("x", 31) })
        D.env.sendClientCommand(lp(D), NET, "name", { i = id, n = 42 })
        H:run(1.0)
        H:check(srv().name == "Braisette", "nom changé par E, ou nom invalide accepté : " .. tostring(srv().name))
        H:check(ownCount("joueurD") == 1 and ownCount("joueurE") == 1, "un dragon par compte")
        return "E ne monte pas le dragon de D, sauvage refusé, renommé par D seulement (30 caractères au plus)"
    end }

    SC[#SC + 1] = { id = "o", v04 = true, deps = { "n" }, title = "0.4 — ton dragon rentre au nid, y reste, et revient à l'appel", fn = function()
        local D = ctx.D
        local id = ctx.id
        local function srv() for _, d in pairs(S.modData.DragonBloodline.dragons) do if d.owner == "joueurD" then return d end end end
        -- le nid à 1 000 cases (le joueur a voyagé depuis la création de son dragon) : en y rentrant, le dragon y
        -- est téléporté, loin de tous ; ceux qui le voyaient doivent l'apprendre (relecture 0.4, point 2)
        srv().homeX = srv().homeX + 1000
        local function copies(what)
            local bad = {}
            for _, P in ipairs({ D, B, C, ctx.E }) do
                if P and P.connected then
                    local v = P.env.DragonBloodline.view["d" .. tostring(id)]
                    if v and v.state ~= "away" then
                        table.insert(bad, string.format("%s : copie %s à %.0f cases", P.name, tostring(v.state),
                            U.dist2(v.x, v.y, lp(P)._x, lp(P)._y)))
                    end
                end
            end
            H:check(#bad == 0, what .. " : " .. table.concat(bad, " ; "))
        end
        srv().restUntil = S.env.DragonBloodline.hours()
        H:check(H:runUntil(function() return srv() and srv().state == "away" end, 90, 0.5), "le dragon de D ne repart pas")
        H:run(1.5)
        copies("dragon rentré à son nid lointain : copie figée chez un joueur (l'état « away » ne lui est pas arrivé)")
        H:run(20)
        local d = srv()
        H:check(d and d.id == id and d.state == "away", "le dragon de D a disparu du serveur")
        H:check(math.abs(d.x - d.homeX) < 1e-6 and math.abs(d.y - d.homeY) < 1e-6, "le dragon de D n'est pas à son nid")
        if not A.connected then
            local a = ownDragon("joueurA")
            H:check(a and a.state == "away", "le dragon de A (déconnecté) n'est plus au serveur, ou pas à son nid : "
                .. tostring(a and a.state))
        end
        H:run(10.5)
        callAndMount(D)
        H:check(srv().id == id and srv().name == "Braisette", "un autre dragon que celui de D est venu")
        H:check(landNow(D), "D ne se pose pas")
        H:press(D, KEY.action)
        H:run(1.0)
        -- une copie dont le serveur ne donne plus de nouvelles (dragon emmené loin sans annonce) est oubliée en 5 s
        srv().x = srv().x + 1000
        H:run(6.5)
        local left = {}
        for _, P in ipairs({ D, B, C }) do
            if P.connected and P.env.DragonBloodline.view["d" .. tostring(id)] then table.insert(left, P.name) end
        end
        H:check(#left == 0, "copie sans nouvelles depuis 6,5 s pas oubliée chez " .. table.concat(left, ", "))
        sandbox("Progression", false)
        return "gardé au nid à 1 000 cases (copies prévenues), rappelé : le même dragon, avec son nom ; celui de A aussi au "
            .. "nid ; copie sans nouvelles oubliée"
    end }

    SC[#SC + 1] = { id = "p", v04 = true, deps = { "o" }, title = "0.4 — partie 0.3 sur un serveur : le dragon de la famille va à son cavalier, jamais à un autre", fn = function()
        sandbox("Progression", true)
        local md = S.modData.DragonBloodline
        local function add(t)
            local i = md.nextId
            md.nextId = i + 1
            t.id = i
            md.dragons["d" .. math.floor(i)] = t
            return t
        end
        local cx, cy = lp(C)._x, lp(C)._y
        -- sauvegarde 0.3 : F montait L1 à l'arrêt du serveur ; L2, posé, avait été appelé par le joueur n° 30
        local L1 = add({ wild = false, state = "mounted", r = 55, rn = "joueurF", x = cx + 6, y = cy + 4, z = 2.8, ground = 0,
                         hx = 1, hy = 0, t = 0, returnAt = 0, motion = "fly", flap = 1 })
        local L2 = add({ wild = false, state = "landed", caller = 30, x = cx - 5, y = cy + 3, z = saddle(), ground = 0, hx = 1,
                         hy = 0, t = 0, returnAt = 0, restUntil = S.env.DragonBloodline.hours() + 5, called = true })
        S.env.DragonBloodline.Server.startCleanup()        -- (redémarrage du serveur)
        H:check(L1.r == nil and L1.legacyRider == "joueurF", "redémarrage : siège de L1 pas effacé, ou cavalier pas noté")
        H:run(40)                                            -- L1 décolle et repart : il doit attendre F
        H:check(md.dragons["d" .. math.floor(L1.id)] == L1, "le dragon de la famille de F a disparu avant son retour")
        -- G se connecte avec le numéro en ligne 30 (celui de l'ancien appelant de L2)
        local G = H:connect("G", { id = 30, user = "joueurG", x = cx - 3, y = cy + 1, z = 0, trait = true, level = 2 })
        H:run(2)
        H:check(L2.owner == nil, "G a reçu le dragon appelé par un autre joueur (numéro en ligne réutilisé)")
        H:check(L1.owner == nil, "G a reçu le dragon de F")
        local g = ownDragon("joueurG")
        H:check(g and g.id ~= L1.id and g.id ~= L2.id, "G n'a pas un dragon neuf" .. helloInfo("G"))
        -- F (le trait sans le métier : pas de bonus de départ, niveau 0) revient
        local F = H:connect("F", { id = 31, user = "joueurF", x = cx + 2, y = cy - 2, z = 0, trait = true, level = 0, boost = 0 })
        H:run(2.5)
        H:check(L1.owner == "joueurF" and L1.legacyRider == nil and ownCount("joueurF") == 1, "F n'a pas reçu son dragon de la famille")
        local granted = 0
        for _, e in ipairs(H.xpLog) do if e.user == "joueurF" and e.noMult then granted = granted + 1 end end
        H:check(granted == 1 and Stubs.levelOf(sp(F)._xp) == 2, string.format("F : niveau de départ %d, donné %d fois",
            Stubs.levelOf(sp(F)._xp), granted))
        H:disconnect(F); H:disconnect(G)
        sandbox("Progression", false)
        return "L1 gardé pour F et donné à son retour (niveau 2 donné une fois), L2 pas donné à G qui a l'ancien numéro"
    end }

    SC[#SC + 1] = { id = "q", v04 = true, title = "0.4.2 — robes : tirées par le serveur, vues par tous, préchargées, caractéristiques vérifiées", fn = function()
        sandbox("Robes", true); sandbox("Progression", true); sandbox("WildDragons", 0)
        local cx, cy = lp(C)._x, lp(C)._y
        local Hh = H:connect("H", { id = 41, user = "joueurH", x = cx + 4, y = cy + 2, z = 0, trait = true, level = 8 })
        H:run(2)
        H:run(3)      -- (préchargement : au moins 4 s de jeu)
        -- préchargement : chaque jeu a dessiné toutes les images de toutes les robes (sinon un dragon d'une robe pas
        -- encore chargée serait invisible un moment : Render3DItem ne dessine rien tant que le modèle charge)
        -- (0.4.3 : chaque robe dans sa forme : massif, elance, belier avec les données du mod ; 0.6 : 59 images x 4
        -- robes = 236 avec les données du mod, 26 x 4 = 104 avec celles d'essai : la marche n'est plus livrée)
        for _, c in ipairs(CL) do
            if c.connected then
                local Rb = c.env.DragonBloodline.Robes
                local missing, total = 0, 0
                for _, robe in ipairs({ "R", "N", "G", "P" }) do
                    local M = Rb.shapeOfRobe(robe).model()
                    for _, a in pairs(M.anims) do
                        for _, key in ipairs(a.frames) do
                            total = total + 1
                            if not c.modelsDrawn[Rb.modelName(key, robe, M)] then missing = missing + 1 end
                        end
                    end
                end
                H:check(missing == 0 and total == (opts.real and 236 or 104),
                    string.format("%s n'a pas préchargé %d modèle(s) de robe sur %d", c.name, missing, total))
            end
        end
        local function srv() return ownDragon("joueurH") end
        H:check(srv() and ({ R = true, N = true, G = true, P = true })[srv().robe], "le dragon de H n'a pas de robe tirée par le serveur")
        local r0 = srv().robe
        say("robe tirée par le serveur pour le dragon de H : %s", r0)
        H:check(#H.net:find({ dir = "S>C", cmd = "dst", to = "H", delivered = true,
            where = function(m) return type(m.args) == "table" and m.args.ro == r0 end }) > 0, "la robe tirée n'est pas dans « dst » chez H")
        srv().robe = "G"                               -- (le banc impose la robe pour la suite)
        H:press(Hh, KEY.action)
        H:check(H:runUntil(function() return ownLandedNear(Hh) end, 70, 0.2), "H : son dragon n'est pas posé près de lui")
        H:run(1.0)
        -- posé, sans cavalier : la robe arrive aux autres par l'état des dragons (« st »)
        for _, c in ipairs({ C, B }) do
            local e = drawnNear(c, srv().x, srv().y, 3)
            H:check(e and e.robe == "G", string.format("%s ne dessine pas le Gris de rivière posé de H avec son modèle (%s)", c.name,
                tostring(e and e.model)))
        end
        H:press(Hh, KEY.action)
        H:check(H:runUntil(function() return seated(Hh) end, 3), "H n'est pas monté sur son dragon")
        local id = srv().id
        H:run(1.0)
        -- monté : la robe arrive aussi par les messages du cavalier relayés (« rs »)
        for _, c in ipairs({ C, B }) do
            local e = drawnNear(c, srv().x, srv().y, 3)
            H:check(e and e.robe == "G", string.format("%s ne dessine pas le Gris de rivière de H avec son modèle (%s)", c.name,
                tostring(e and e.model)))
        end
        -- option décochée : dessiné en Rouille chez tous, sans caractéristique
        local Server = S.env.DragonBloodline.Server
        srv().robe = "G"
        sandbox("Robes", false)
        H:run(1.0)
        local e2 = drawnNear(C, srv().x, srv().y, 3)
        H:check(e2 and e2.robe == "R", "option décochée : C dessine encore la robe du Gris (" .. tostring(e2 and e2.model) .. ")")
        H:check(math.abs(Server.maxSpeed(8, srv()) - 7 * 1.8) < 1e-6, "option décochée : le Gris garde sa vitesse")
        sandbox("Robes", true)
        -- partie d'avant la 0.4.2 : dragon sans robe → Rouille (vu en Rouille par les autres)
        srv().robe = nil
        H:run(1.0)
        local e3 = drawnNear(C, srv().x, srv().y, 3)
        H:check(srv().robe == "R" and e3 and e3.robe == "R", "dragon sans robe : pas devenu Rouille")
        srv().robe = "G"
        H:run(0.6)
        -- vitesse : Gris + 15 % chez le joueur (niveau 8, course : 12,6 → 14,5), bornée de même par le serveur
        H:check(H:pilotTo(Hh, { z = 2.6 }, 6), "H ne décolle pas")
        H:stopPilot(Hh)
        H:check(math.abs(Server.maxSpeed(8, srv()) - 7 * 1.8 * 1.15) < 1e-6, "serveur : vitesse permise du Gris (+ 15 %)")
        srv().robe = "R"
        H:check(math.abs(Server.maxSpeed(8, srv()) - 7 * 1.8) < 1e-6, "serveur : vitesse permise de la Rouille")
        -- message « ride » forgé à 40 cases/s (1 s après le précédent) : le serveur garde au plus la vitesse de la robe
        local function forged(r)
            srv().robe = r
            local d = srv()
            local st = { fast = 0, alt = 0, tired = 0 }
            local x, y, _, _, u, w = Server.limitRide(d, sp(Hh), d.x + 40, d.y, d.z, { u = 40, w = 0, g = 0 }, 1.0, st)
            return x - d.x, math.sqrt(u * u + w * w)
        end
        local jG, vG = forged("G")
        local jR, vR = forged("R")
        say("message forgé à 40 cases/s : gardé %.1f cases (vitesse %.1f) pour le Gris, %.1f (%.1f) pour la Rouille", jG, vG, jR, vR)
        H:check(math.abs(jG - (7 * 1.8 * 1.15 * 1.25 + 1.5)) < 0.01 and math.abs(vG - 7 * 1.8 * 1.15) < 0.01
            and math.abs(jR - (7 * 1.8 * 1.25 + 1.5)) < 0.01 and math.abs(vR - 7 * 1.8) < 0.01,
            "serveur : message forgé trop rapide pas borné à la vitesse de la robe")
        srv().robe = "G"
        H:run(0.6)
        Hh.keys[17], Hh.keys[42] = true, true
        H:run(2.5)
        local x0, y0, t0 = lp(Hh)._x, lp(Hh)._y, H.now
        H:run(2.0)
        local v = U.dist2(x0, y0, lp(Hh)._x, lp(Hh)._y) / ((H.now - t0) / 1000)
        Hh.keys[17], Hh.keys[42] = nil, nil
        say("Gris de rivière, niveau 8, course : %.2f cases/s (Rouille : 12,6)", v)
        -- (0.6) +0,35 : la position est lue entre deux images ; sur 2 s, une image de 50 ms de plus ou de moins fait ±0,36
        H:check(v > 7 * 1.8 * 1.1 and v < 7 * 1.8 * 1.15 + 0.35, string.format("vitesse du Gris chez le joueur : %.2f", v))
        -- endurance : Gris 10 % plus courte, Rouille 20 % moins vite (consommation mesurée sur le serveur)
        local function drain(r)
            srv().robe = r
            H:run(0.6)
            H:pilot(Hh, { x = lp(Hh)._x + 200, y = lp(Hh)._y, z = 2.6 })
            H:run(1.5)
            srv().stamina = 0.9
            H:run(10)
            H:stopPilot(Hh)
            return 0.9 - srv().stamina
        end
        local base = 10 / 300 * (1 - 0.04 * 8)
        local dG, dR = drain("G"), drain("R")
        say("endurance en 10 s de croisière (serveur) : Gris %.4f, Rouille %.4f (base %.4f)", dG, dR, base)
        H:check(math.abs(dG - base / 0.9) < 0.003 and math.abs(dR - base * 0.8) < 0.003, "endurance des robes sur le serveur")
        H:check(landNow(Hh), "H ne se pose pas")
        -- Noir de gouffre : un zombie de plus et portée + 15 % (zombies choisis par le serveur)
        local e = drawnNear(Hh, lp(Hh)._x, lp(Hh)._y, 3)
        H:check(e, "H ne dessine pas son dragon")
        local function at(dist, lat) return e.x + e.hx * dist - e.hy * lat, e.y + e.hy * dist + e.hx * lat end
        local function breathOn(r, spots)
            srv().robe = r
            srv().charges = 3
            H:run(3.5)
            local made = {}
            for _, sp in ipairs(spots) do
                local x, y = at(sp[1], sp[2])
                table.insert(made, H.world:addZombie(x, y, 0, "H"))     -- (H est loin des autres : ses zombies)
            end
            H:run(0.6)
            H:press(Hh, KEY.fire)
            H:run(1.5)
            local n = 0
            for _, t in ipairs(made) do if Hh.zombieById[t.id] and Hh.zombieById[t.id]._onFire then n = n + 1 end end
            for _, t in ipairs(made) do
                for _, P in ipairs(H.procs) do local zc = P.zombieById[t.id]; if zc then zc._dead = true end end
            end
            return n
        end
        local eight = {}
        for k = 1, 8 do table.insert(eight, { 1.6 + k * 0.7, (k % 2 == 0) and 0.3 or -0.3 }) end
        local litR, litN = breathOn("R", eight), breathOn("N", eight)
        local farR, farN = breathOn("R", { { 9.3, 0 } }), breathOn("N", { { 9.3, 0 } })
        say("souffle sur 8 zombies : Rouille %d, Noir %d ; zombie à 9,3 cases : Rouille %d, Noir %d", litR, litN, farR, farN)
        H:check(litR == 6 and litN == 7, "Noir de gouffre : un zombie de plus par souffle (serveur)")
        H:check(farR == 0 and farN == 1, "Noir de gouffre : portée + 15 % (serveur)")
        -- souffle forgé à 30 cases de portée : le serveur le ramène à la portée de la robe (+ 1 case)
        local function forgedOn(r, dist)
            srv().robe = r
            srv().charges = 3
            H:run(3.5)
            local x, y = at(dist, 0)
            local t = H.world:addZombie(x, y, 0, "H")
            H:run(0.6)
            Hh.env.sendClientCommand(lp(Hh), NET, "breath", { i = id, x = e.x + e.hx * 5, y = e.y + e.hy * 5, z = 0, a = e.hx,
                                                             b = e.hy, r = 30, ox = e.x, oy = e.y })
            H:run(1.5)
            local zc = Hh.zombieById[t.id]
            local lit = (zc and zc._onFire) and 1 or 0
            for _, P in ipairs(H.procs) do local zz = P.zombieById[t.id]; if zz then zz._dead = true end end
            return lit
        end
        local fR, fN = forgedOn("R", 10.2), forgedOn("N", 10.2)
        say("souffle forgé à 30 cases, zombie à 10,2 cases : Rouille %d, Noir %d", fR, fN)
        H:check(fR == 0 and fN == 1, "serveur : portée d'un souffle forgé pas bornée à celle de la robe")
        -- Pie calcaire : 4 charges ; la 5e est refusée par le serveur
        srv().robe = "P"
        srv().charges, srv().chargeAt = 4, nil
        H:run(1.5)
        H:check(#H.net:find({ dir = "S>C", cmd = "dst", to = "H", delivered = true,
            where = function(m) return type(m.args) == "table" and m.args.cx == 4 end }) > 0, "Pie calcaire : « dst » sans 4 charges")
        local t5 = H.now
        for _ = 1, 5 do
            H:run(3.5)
            Hh.env.sendClientCommand(lp(Hh), NET, "breath", { i = id, x = e.x + e.hx * 5, y = e.y + e.hy * 5, z = 0, a = e.hx, b = e.hy, r = 8 })
        end
        H:run(1.0)
        local acc = #H.net:find({ dir = "S>C", cmd = "bres", to = "H", since = t5 })
        say("Pie calcaire : %d souffles acceptés sur 5", acc)
        H:check(acc == 4, "Pie calcaire : 4 souffles acceptés, la 5e charge refusée par le serveur (" .. acc .. ")")
        H:press(Hh, KEY.action)
        H:run(1.0)
        H:disconnect(Hh)
        sandbox("Robes", false); sandbox("Progression", false)
        return "toutes les robes préchargées, robe tirée par le serveur et vue par les autres, Gris + 15 % (joueur et serveur), "
            .. "endurance, Noir + 1 zombie et + 15 % de portée, Pie 4 charges, option décochée, dragon sans robe → Rouille"
    end }

    SC[#SC + 1] = { id = "r", v04 = true, title = "0.4.3 — formes des robes : vues par tous, selle et passager, souffle depuis la gueule, serveur", fn = function()
        sandbox("Robes", true); sandbox("Progression", true); sandbox("WildDragons", 0)
        local cx, cy = lp(C)._x, lp(C)._y
        local K = H:connect("K", { id = 42, user = "joueurK", x = cx - 4, y = cy + 3, z = 0, trait = true, level = 8 })
        H:run(5)
        local function srv() return ownDragon("joueurK") end
        local function copyOf(c, id)
            for _, d in ipairs(c.env.DragonBloodline.viewDragons()) do if d.id == id then return d end end
        end
        local SD = S.env.DragonBloodline.SHAPES_DATA
        H:check((opts.real == true) == (SD ~= nil and SD.massif ~= nil and SD.elance ~= nil and SD.belier ~= nil),
            "données des formes : chargées sur le serveur avec les données du mod seulement")
        local SHAPE = { R = "base", N = opts.real and "massif" or "base", G = opts.real and "elance" or "base",
                        P = opts.real and "belier" or "base" }
        srv().robe = "N"
        H:press(K, KEY.action)
        H:check(H:runUntil(function() local d = srv(); return d and d.state == "landed" and U.dist2(d.x, d.y, lp(K)._x, lp(K)._y) < 8 end,
            70, 0.2), "K : son dragon n'est pas posé près de lui")
        local id = srv().id
        -- chaque robe dans sa forme : hauteur posée sur le serveur, modèle dessiné et points chez les autres joueurs
        for _, robe in ipairs({ "N", "G", "P", "R" }) do
            srv().robe = robe
            H:run(1.0)
            local d = srv()
            local SR = S.env.DragonBloodline.Robes
            local M = SR.shapeOfRobe(robe).model()
            H:check(SR.shapeName(d) == SHAPE[robe], "serveur : robe " .. robe .. " dans la forme " .. SR.shapeName(d))
            H:check(math.abs(d.z - ((d.ground or 0) + M.saddleHeightIdle)) < 0.05,
                string.format("serveur : dragon %s posé à z %.3f au lieu de la selle de sa forme %.3f", robe, d.z, M.saddleHeightIdle))
            for _, c in ipairs({ C, B }) do
                local e = drawnNear(c, d.x, d.y, 3)
                local CR = c.env.DragonBloodline.Robes
                local want = CR.modelName(e and e.model and e.model:match("^(.-DBLF_%a+_%d+)") or "", robe, CR.shapeOfRobe(robe).model())
                H:check(e and e.robe == robe and e.shape == SHAPE[robe] and e.model == want,
                    string.format("%s : dragon %s dessiné avec %s (forme %s attendue)", c.name, robe, tostring(e and e.model), SHAPE[robe]))
                local cp = copyOf(c, id)
                local g = cp and c.env.DragonBloodline.Render.geometry(cp)
                local CM = CR.shapeOfRobe(robe).model()
                H:check(g and g.key and g.pts == CM.points[g.key], c.name .. " : points du dragon " .. robe .. " pas lus dans sa forme")
            end
            say("robe %s, forme %s : posé à %.3f étage sur le serveur, dessiné %s chez C et B", robe, SHAPE[robe],
                d.z - (d.ground or 0), drawnNear(C, d.x, d.y, 3).model:match("[^.]+$"))
        end
        -- Élancé monté : cavalier sur la selle de sa forme, passager assis sur le point « passenger » (plus bas)
        srv().robe = "G"
        H:run(1.0)
        H:press(K, KEY.action)
        H:check(H:runUntil(function() return seated(K) end, 3), "K n'est pas monté sur son dragon")
        H:run(1.0)
        local kc = copyOf(K, id)
        local ks = K.env.DragonBloodline.Render.saddleWorld(kc)
        H:check(math.abs(lp(K)._z - ks.z) < 0.05, string.format("K pas sur la selle de l'élancé (z %.3f, selle %.3f)", lp(K)._z, ks.z))
        local e = drawnNear(B, lp(K)._x, lp(K)._y, 20)
        H:check(e, "B ne voit pas le dragon de K")
        setBond(id, 60)                                -- (0.5 : un passager demande un lien de 60)
        H:run(0.5)
        H:walkTo(B, e.x - e.hx * 2.5 + e.hy * 1.0, e.y - e.hy * 2.5 - e.hx * 1.0, 20)
        H:press(B, KEY.action)
        H:check(H:runUntil(function() return seated(B) end, 3), "B ne monte pas derrière K")
        H:run(1.0)
        local bc = copyOf(B, id)
        local BR = B.env.DragonBloodline.Render
        local pw, bs = BR.passengerWorld(bc), BR.saddleWorld(bc)
        if opts.real then
            H:check(pw and math.abs(lp(B)._z - pw.z) < 0.05 and pw.z < bs.z - 0.03,
                string.format("B pas assis sur le point passager de l'élancé (z %.3f, point %s, selle %.3f)", lp(B)._z,
                    pw and string.format("%.3f", pw.z) or "nil", bs.z))
        else
            H:check(pw == nil and math.abs(lp(B)._z - bs.z) < 0.05, "forme actuelle : B plus à la hauteur de la selle")
        end
        say("élancé monté : K à %.3f étage (selle), B passager à %.3f étage", lp(K)._z - (kc.ground or 0), lp(B)._z - (kc.ground or 0))
        H:press(B, KEY.action)
        H:check(H:runUntil(function() return not lp(B)._sit end, 3), "B ne redescend pas")
        H:walk(B, lp(B)._x - 6, lp(B)._y)
        H:run(1.0)
        -- souffle : le cône part de la gueule de l'élancé (posé : + 0,39 case), chez K et sur le serveur ; d'abord loin
        -- du bâtiment du banc (x 120-125, y 100-105 : un zombie sous son toit n'est jamais touché)
        if opts.real then
            H:check(H:pilotTo(K, { x = 70.5, y = 140.5, z = 2.6 }, 30), "K n'atteint pas le champ dégagé")
            H:stopPilot(K)
            H:check(landNow(K), "K ne se pose pas")
            H:run(1.0)
            e = drawnNear(K, lp(K)._x, lp(K)._y, 3)
            local function at(dist) return e.x + e.hx * dist, e.y + e.hy * dist end
            local function breathOn(r, forged)
                srv().robe = r
                srv().charges = 3
                H:run(3.5)
                local x, y = at(8.85)
                local t = H.world:addZombie(x, y, 0, "K")
                H:run(0.6)
                if forged then             -- message sans origine : le serveur prend la gueule de la forme
                    K.env.sendClientCommand(lp(K), NET, "breath", { i = id, x = e.x + e.hx * 5, y = e.y + e.hy * 5, z = 0, a = e.hx,
                                                                    b = e.hy, r = 8.67 })
                else
                    H:press(K, KEY.fire)
                end
                H:run(1.5)
                local zc = K.zombieById[t.id]
                local lit = (zc and zc._onFire) and 1 or 0
                for _, P in ipairs(H.procs) do local zz = P.zombieById[t.id]; if zz then zz._dead = true end end
                return lit
            end
            local lG, lR, fG, fR = breathOn("G"), breathOn("R"), breathOn("G", true), breathOn("R", true)
            say("zombie à 8,85 cases du dragon posé : élancé %d, Rouille %d ; message sans origine : élancé %d, Rouille %d", lG, lR, fG, fR)
            H:check(lG == 1 and lR == 0, "le souffle de l'élancé ne part pas de sa gueule (jeu du cavalier)")
            H:check(fG == 1 and fR == 0, "serveur : origine d'un souffle sans origine pas à la gueule de la forme")
        end
        H:press(K, KEY.action)
        H:run(1.0)
        H:disconnect(K)
        sandbox("Robes", false); sandbox("Progression", false)
        return opts.real and "chaque robe dans sa forme (serveur, C et B), cavalier et passager de l'élancé sur leurs points, souffle "
            .. "depuis la gueule (jeu et serveur)" or "données d'essai : robes dans la forme actuelle"
    end }

    SC[#SC + 1] = { id = "s", v04 = true, title = "0.5 — besoins : décidés par le serveur, propriétaire seul informé, soins vérifiés, effets", fn = function()
        sandbox("Progression", true); sandbox("WildDragons", 0); sandbox("Robes", false)
        sandbox("HungerRate", 1.0); sandbox("DragonDamage", 1.0); sandbox("Mood", true); sandbox("FeedOthers", false)
        local Server, SNeeds = S.env.DragonBloodline.Server, S.env.DragonBloodline.Needs
        local N = H:connect("N", { id = 43, user = "joueurN", x = 70.5, y = 140.5, z = 0, trait = true, level = 8 })
        H:run(5)
        local function srv() return ownDragon("joueurN") end
        local function mine() return N.env.DragonBloodline.NetClient.mine end
        local d0 = srv()
        H:check(d0 and SNeeds.bondOf(d0) == 30 and d0.hunger < 0.001 and d0.health == 1 and d0.stress == 0,
            "nouveau dragon de N : lien 30, repu, en forme, calme (serveur)")
        H:check(mine() and mine().bond == 30 and mine().hunger ~= nil, "N n'a pas reçu les besoins de son dragon (dst)")
        local id = d0.id
        -- rattrapage : une journée de jeu passe (serveur sans tic pour ce temps-là)
        H.worldHours0 = H.worldHours0 + 24
        H:run(3)
        say("un jour plus tard : faim %.3f sur le serveur, %.2f chez N", srv().hunger, mine().hunger)
        H:check(math.abs(srv().hunger - 0.33) < 0.01 and math.abs(mine().hunger - srv().hunger) < 0.011, "faim d'un jour (rattrapage du serveur)")
        -- appel : posé près de N
        H:press(N, KEY.action)
        H:check(H:runUntil(function() return ownLandedNear(N) end, 70, 0.2), "N : son dragon n'est pas posé près de lui")
        srv().restUntil = H:worldHours() + 1000
        local dd = srv()
        -- posé près de N (pas au nid) : 2 heures de jeu rattrapées, faim +0,0275
        local hl = dd.hunger
        H.worldHours0 = H.worldHours0 + 2
        H:run(3)
        H:check(math.abs(dd.hunger - hl - 0.33 / 12) < 0.003, string.format("posé : faim de 2 heures (%.4f)", dd.hunger - hl))
        -- N le nourrit (commande, comme l'action du menu) : le serveur retire la viande, chez lui et chez N
        H:walkTo(N, dd.x + 1.5, dd.y, 10)
        local steakN, steakNs, uidN = Stubs.giveItem(H, N, { ft = "Base.Steak", foodType = "Beef", hunger = -0.4 })
        local x0, b0, hu0 = #H.xpLog, SNeeds.bondOf(dd), dd.hunger
        local t1 = H.now
        S.players[43]._hand = steakNs                       -- 0.10.26 : la viande est tenue en main
        N.env.sendClientCommand(lp(N), NET, "feed", { i = id, it = uidN })
        H:run(1.0)
        H:check(H.equips and #H.equips == 1 and H.equips[1].hand == nil, "viande tenue en main : les autres la voient encore")
        say("nourri par N : faim %.3f -> %.3f, lien %.0f -> %.0f, viande chez N : %s, sur le serveur : %s", hu0, dd.hunger, b0,
            SNeeds.bondOf(dd), tostring(lp(N):getInventory():contains(steakN)), tostring(S.players[43]:getInventory():contains(steakNs)))
        -- (numéro d'objet réaliste, > 1e7 : relecture 0.5, point 1 ; un steak retire 0,04 de faim : 0,4 du gain plein, point 3)
        H:check(uidN > 1e7, "banc : numéro d'objet irréaliste")
        H:check(math.abs(dd.hunger - (hu0 - 0.04)) < 0.002 and math.abs(SNeeds.bondOf(dd) - (b0 + 1.2)) < 0.01,
            "nourrir : faim et lien au prorata (serveur)")
        H:check(not lp(N):getInventory():contains(steakN) and not S.players[43]:getInventory():contains(steakNs),
            "nourrir : la viande n'est pas retirée (serveur et jeu de N)")
        H:check(haloSince(N, t1, "IGUI_DBL_Fed") and xpOf("joueurN", nil, t1) >= 1, "nourrir : pas de réponse ou pas d'XP")
        H:check(math.abs(mine().hunger - dd.hunger) < 0.006, "nourrir : N n'a pas la nouvelle faim (dst)")
        -- la même viande : refusée (la limite de fréquence : scénario de la cokerie)
        H:run(2.0)
        local t2b = H.now
        N.env.sendClientCommand(lp(N), NET, "feed", { i = id, it = uidN })
        H:run(0.6)
        H:check(haloSince(N, t2b, "IGUI_DBL_NoSuchMeat") and math.abs(SNeeds.bondOf(dd) - (b0 + 1.2)) < 0.01, "la même viande donnée deux fois")
        -- B (pas le dragonnier) : ni nourrir ni caresser le dragon de N (option décochée)
        H:walkTo(B, dd.x - 1.5, dd.y, 30)
        local steakB, steakBs, uidB = Stubs.giveItem(H, B, { ft = "Base.Steak", foodType = "Beef", hunger = -0.4 })
        local t3, hu3 = H.now, dd.hunger
        B.env.sendClientCommand(lp(B), NET, "feed", { i = id, it = uidB })
        B.env.sendClientCommand(lp(B), NET, "pet", { i = id })
        H:run(0.6)
        H:check(haloSince(B, t3, "IGUI_DBL_NotYourDragon") and math.abs(dd.hunger - hu3) < 0.001 and lp(B):getInventory():contains(steakB)
            and S.players[B.spec.id]:getInventory():contains(steakBs), "B a nourri ou caressé le dragon de N")
        -- option « Nourrir le dragon d'un autre » : B le nourrit (son propre lien, sans XP de Dressage)
        sandbox("FeedOthers", true)
        local t4 = H.now
        B.env.sendClientCommand(lp(B), NET, "feed", { i = id, it = uidB })
        H:run(0.6)
        H:check(haloSince(B, t4, "IGUI_DBL_Fed") and not lp(B):getInventory():contains(steakB)
            and math.abs(SNeeds.bondOf(dd, "joueurB") - 1.2) < 0.01 and math.abs(SNeeds.bondOf(dd) - (b0 + 1.2)) < 0.01
            and xpOf("joueurB", nil, t4) == 0, "option : B nourrit le dragon de N (lien de B 1,2, pas d'XP)")
        H:check(#H.equips == 1, "viande prise dans l'inventaire : mains envoyées pour rien")
        -- B ne connaît de ce dragon que sa robe et sa forme (pas de besoins dans sa copie : fiche « dragon d'un autre »)
        local bv = B.env.DragonBloodline.viewDragon(id)
        local bsheet = B.env.DragonBloodline.Dragon.sheetData(B.env.DragonBloodline.Dragon.info(bv) or bv, 8)
        H:check(bsheet and bsheet.foreign == true and #bsheet.bars == 0, "fiche de B : les besoins du dragon de N")
        sandbox("FeedOthers", false)
        -- les besoins ne partent qu'au propriétaire : aucun « dst » de ce dragon chez un autre, rien dans « st »
        for _, e in ipairs(H.net:find({ dir = "S>C", cmd = "dst" })) do
            H:check(e.to == "N" or type(e.args) ~= "table" or e.args.i ~= id, "« dst » du dragon de N envoyé à " .. tostring(e.to))
        end
        local leaked = #H.net:find({ dir = "S>C", cmd = "st", where = function(m)
            if type(m.args) ~= "table" or type(m.args.d) ~= "table" then return false end
            for _, e in pairs(m.args.d) do if type(e) == "table" and (e.hu ~= nil or e.bd ~= nil or e.he ~= nil) then return true end end
            return false
        end })
        H:check(leaked == 0, "besoins envoyés dans l'état des dragons (« st ») à tous")
        -- caresser : N oui (lien +2, humeur -10, XP), une fois par heure de jeu
        dd.stress = 30
        local b5, t5 = SNeeds.bondOf(dd), H.now
        N.env.sendClientCommand(lp(N), NET, "pet", { i = id })
        H:run(0.6)
        H:check(haloSince(N, t5, "IGUI_DBL_Petted") and SNeeds.bondOf(dd) == b5 + 2 and math.abs(dd.stress - 20) < 0.5
            and xpOf("joueurN", nil, t5) >= 1, "caresser : lien +2, humeur -10, XP (serveur)")
        local t6 = H.now
        N.env.sendClientCommand(lp(N), NET, "pet", { i = id })
        H:run(0.6)
        H:check(haloSince(N, t6, "IGUI_DBL_PetTooSoon") and SNeeds.bondOf(dd) == b5 + 2, "caressé deux fois dans l'heure")
        -- trop nerveux (> 80) : le serveur refuse de le laisser monter
        dd.stress = 85
        H:run(3)
        H:check(dd.nervous == true and mine().nervous == true, "humeur > 80 : pas nerveux (serveur, ou N pas prévenu)")
        local t7 = H.now
        N.env.sendClientCommand(lp(N), NET, "mount", { i = id })
        H:run(0.6)
        H:check(dd.r == nil and haloSince(N, t7, "IGUI_DBL_TooNervous"), "nerveux : monté par un message forgé")
        dd.stress, dd.nervousUntil, dd.nervous = 0, nil, false
        H:run(3)
        -- monté au sol : affamé, le serveur refuse le souffle et le décollage
        H:press(N, KEY.action)
        H:check(H:runUntil(function() return seated(N) end, 3), "N ne monte pas sur son dragon")
        -- états calculés par le serveur (relecture 0.5, point 7) : affamé à 0,802, envoyé « 0,80 » ; N le voit affamé
        local NN = N.env.DragonBloodline
        dd.hunger = 0.802
        H:run(1.0)
        local mn = mine()
        H:check(mn.srv and mn.srv.starving == true and mn.srv.canFly == false and mn.srv.canBreathe == false
            and NN.Needs.isStarving(mn) and NN.Dragon.takeOffBlock(mn) == "IGUI_DBL_TooHungryFly" and not NN.Needs.canBreathe(mn)
            and NN.Dragon.sheetData(mn, 8).flags.starving, string.format("affamé (0,802 sur le serveur, %.3f chez N) : N ne le voit pas "
            .. "affamé (états du serveur)", mn.hunger or -1))
        dd.hunger = 0.9
        H:run(1.0)
        local t8, ch8 = H.now, dd.charges
        N.env.sendClientCommand(lp(N), NET, "breath", { i = id, x = dd.x + 5, y = dd.y, z = 0, a = dd.hx, b = dd.hy, r = 8 })
        H:run(0.6)
        H:check(dd.charges == ch8 and #H.net:find({ dir = "S>C", cmd = "bres", to = "N", since = t8 }) == 0, "affamé : souffle accepté par le serveur")
        local zg = dd.z
        local st = { fast = 0, alt = 0, tired = 0 }
        local _, _, zz = Server.limitRide(dd, S.players[43], dd.x + 1, dd.y, zg + 2, { u = 0, w = 0, g = dd.ground }, 1.0, st)
        H:check(zz <= zg + 0.02, string.format("affamé : le serveur le laisse décoller (z %.2f -> %.2f)", zg, zz))
        dd.hunger = 0
        -- blessé (< 0,5) : vitesse permise × 0,8 sur le serveur
        -- blessé à 0,497 (envoyé « 0,50 ») : N le voit blessé (état du serveur)
        dd.health = 0.497
        H:run(1.0)
        H:check(NN.Needs.isHurt(mine()) and mine().srv.hurt == true, "blessé à 0,497 : N ne le voit pas blessé (états du serveur)")
        dd.health = 0.4
        H:check(math.abs(Server.maxSpeed(8, dd) - 7 * 1.8 * 0.8) < 1e-6, "blessé : vitesse permise par le serveur")
        local x9, _, _, _, u9, w9 = Server.limitRide(dd, S.players[43], dd.x + 40, dd.y, dd.z, { u = 40, w = 0, g = dd.ground }, 1.0, st)
        H:check(math.abs(math.sqrt(u9 * u9 + w9 * w9) - 7 * 1.8 * 0.8) < 0.01, "blessé : vitesse forgée gardée par le serveur")
        dd.health = 1
        -- lien 80 : il griffe un zombie collé à son cavalier posé (le jeu qui contrôle le zombie le tue)
        dd.bond.joueurN = 80
        local zt = H.world:addZombie(lp(N)._x + 0.6, lp(N)._y, 0, "C")
        H:run(3.5)
        local killed = false
        for _, k in ipairs(H.killLog or {}) do if k.zid == zt.id and k.owner and k.proc == "C" then killed = true end end
        H:check(killed and S.zombieById[zt.id]._dead and N.zombieById[zt.id]._dead, "lien 80 : le zombie collé au cavalier n'est pas tué par son propriétaire")
        -- 0.10.15 : le serveur apprend la mort d'un zombie griffé 3 à 7 s plus tard (vu en jeu le 2026-12-21) ; la
        -- griffe suivante, 3 s après, ne doit pas retomber sur lui : deux zombies collés, deux griffes, deux morts
        H:run(3.5)                                     -- (la griffe d'avant est oubliée : le dragon est prêt)
        H.deathLagMs = 5000
        local za = H.world:addZombie(lp(N)._x + 0.5, lp(N)._y, 0, "C")
        local zb = H.world:addZombie(lp(N)._x - 0.5, lp(N)._y, 0, "C")
        H:run(4.0)
        local ka, kb = 0, 0
        for _, k in ipairs(H.killLog or {}) do
            if k.owner and k.proc == "C" and k.zid == za.id then ka = ka + 1 end
            if k.owner and k.proc == "C" and k.zid == zb.id then kb = kb + 1 end
        end
        say("deux zombies collés, mort connue du serveur 5 s plus tard : griffés %d et %d fois en 4 s", ka, kb)
        H:check(ka == 1 and kb == 1, "lien 80 : la griffe retombe sur un zombie déjà tué (le serveur le croit vivant)")
        H.deathLagMs = nil
        H:run(5.5)                                     -- (le serveur les sait morts)
        -- lien < 60 : pas de passager, et B sait pourquoi
        dd.bond.joueurN = 59
        H:run(1.0)
        local cp = B.env.DragonBloodline.viewDragon(id)
        H:check(cp and cp.cp == false and cp.cr == "IGUI_DBL_NoPassengerBond", "lien 59 : B ne sait pas pourquoi il ne peut pas monter derrière")
        dd.bond.joueurN = 60
        H:run(1.0)
        H:check(B.env.DragonBloodline.viewDragon(id).cp == true, "lien 60 : passager toujours refusé")
        -- santé à 0, posé : il s'enfuit au nid ; N descend ; l'appel est refusé
        dd.health = 0.001                              -- (temps réel : 1/600 par seconde et par zombie collé)
        local zf = H.world:addZombie(dd.x + 0.4, dd.y, 0, "N")
        local t10 = H.now
        H:run(1.5)
        H:check(dd.state == "away" and dd.fled and not seated(N) and haloSince(N, t10, "IGUI_DBL_DragonFled"),
            "santé à 0 : pas enfui au nid (ou N encore assis)")
        for _, P in ipairs(H.procs) do local q = P.zombieById[zf.id]; if q then q._dead = true end end
        H:run(5.5)
        local t11 = H.now
        H:press(N, KEY.action)
        H:run(1.0)
        H:check(haloSince(N, t11, "IGUI_DBL_FledAway") and dd.state == "away", "enfui : il vient au sifflet")
        -- N se déconnecte : besoins figés (relecture 0.5, point 5) ; 30 heures de jeu passent (plus que sa fuite)
        dd.hunger, dd.stress = 0.6, 20
        H:run(3)
        local f0 = { hunger = dd.hunger, health = dd.health, bond = SNeeds.bondOf(dd), stress = dd.stress, left = dd.fledUntil - H:worldHours() }
        H:disconnect(N)
        H:run(6)                                       -- (le serveur a vu qu'il est parti)
        H.worldHours0 = H.worldHours0 + 30
        H:run(6)
        say("N hors ligne 30 h : faim %.3f -> %.3f, santé %.3f, lien %.1f -> %.1f, enfui %s", f0.hunger, dd.hunger, dd.health, f0.bond,
            SNeeds.bondOf(dd), tostring(dd.fled))
        H:check(math.abs(dd.hunger - f0.hunger) < 0.002 and dd.health == f0.health and math.abs(SNeeds.bondOf(dd) - f0.bond) < 0.01
            and math.abs(dd.stress - f0.stress) < 0.5 and dd.fled and math.abs(dd.fledUntil - H:worldHours() - f0.left) < 0.1,
            "propriétaire déconnecté : son dragon a eu faim, a perdu du lien ou est revenu de sa fuite")
        -- il revient juste après 30 autres heures sans aucun tic du serveur (serveur resté vide, sans pause) : ce temps-là
        -- ne compte pas non plus, même si la minute du serveur passe avant son « hello » ; sa fuite reprend où elle en était
        H.worldHours0 = H.worldHours0 + 30
        local N2 = H:connect("N2", { id = 43, user = "joueurN", x = 70.5, y = 140.5, z = 0, trait = true, level = 8 })
        H:run(5)
        say("retour de N après 30 h sans tic : faim %.3f, santé %.3f, enfui %s, fuite encore %.2f h (avant : %.2f h)", dd.hunger,
            dd.health, tostring(dd.fled), (dd.fledUntil or 0) - H:worldHours(), f0.left)
        H:check(ownDragon("joueurN") == dd and math.abs(dd.hunger - f0.hunger) < 0.005 and dd.health == f0.health and dd.fled
            and math.abs(dd.fledUntil - H:worldHours() - f0.left) < 0.1, "retour de N : le temps hors ligne a compté")
        H:disconnect(N2)
        sandbox("HungerRate", 0); sandbox("DragonDamage", 0); sandbox("Mood", false); sandbox("Progression", false)
        return "besoins tenus par le serveur (rattrapage d'un jour), envoyés au propriétaire seul ; nourrir (viande retirée chez lui "
            .. "et chez N, une seule fois), caresser, refus pour B (option : B nourrit) ; nerveux, affamé, blessé, lien 80 et 60, fuite au nid"
    end }

    -- 0.6 (relecture de stabilisation) : un « hello » répété par un jeu modifié figeait les besoins de son dragon à chaque
    -- fois ; un dragon retiré (mort) gardait sa description chez son propriétaire (moodles figés)
    SC[#SC + 1] = { id = "u", v04 = true, title = "0.6 — relecture : « hello » répété, dragon retiré", fn = function()
        sandbox("Progression", true); sandbox("WildDragons", 0); sandbox("Robes", false)
        sandbox("HungerRate", 1.0); sandbox("DragonDamage", 0); sandbox("Mood", false)
        local U = H:connect("U", { id = 44, user = "joueurU", x = 70.5, y = 150.5, z = 0, trait = true, level = 8 })
        H:run(5)
        local d = ownDragon("joueurU")
        H:check(d ~= nil and d.hunger ~= nil, "U n'a pas de dragon (ou pas de besoins)")
        local h0, t0 = d.hunger, H:worldHours()
        H:run(30)
        local normal = (d.hunger - h0) / (H:worldHours() - t0)
        local h1, t1 = d.hunger, H:worldHours()
        for _ = 1, 60 do
            U.env.sendClientCommand(lp(U), NET, "hello", { v = "forged" })
            H:run(0.5)
        end
        local spam = (d.hunger - h1) / (H:worldHours() - t1)
        say("faim par heure de jeu : %.4f sans rien, %.4f avec un « hello » toutes les 0,5 s", normal, spam)
        H:check(normal > 0 and spam > 0.5 * normal, "« hello » répété : la faim de son dragon ne monte plus (besoins figés)")
        local NCu = U.env.DragonBloodline.NetClient
        H:check(NCu.mine ~= nil and NCu.mine.id == d.id, "U n'a pas la description de son dragon (dst)")
        S.env.DragonBloodline.Sim.removeDragon(d)              -- comme sa mort (option « Le dragon peut mourir »)
        H:run(2)
        H:check(NCu.mine == nil, "dragon retiré : sa description gardée chez son propriétaire (moodles figés)")
        H:disconnect(U)
        sandbox("HungerRate", 0); sandbox("Progression", false)
        return "« hello » répété sans effet sur les besoins ; dragon retiré oublié par son propriétaire"
    end }

    -- 0.9.0 « Le souffle qui cuit » : tout passe par le serveur. Cokerie (charbons retirés et cokes donnés chez V et sur
    -- le serveur, jet court montré aux voisins, aucun vrai feu), mue (écaille créée par le serveur), onguents (objet
    -- retiré, usages synchronisés), sifflet d'un survivant (coupé par défaut en multijoueur), saut en parachute, reposoir.
    SC[#SC + 1] = { id = "v", v04 = true, title = "0.9 — le souffle qui cuit : cokerie, mue, onguents, sifflet, saut, reposoir (le serveur décide)", fn = function()
        sandbox("Progression", true); sandbox("WildDragons", 0); sandbox("Robes", false); sandbox("AttackChance", 0)
        sandbox("HungerRate", 1.0); sandbox("DragonDamage", 0); sandbox("Mood", true); sandbox("FeedOthers", false)
        local SD = S.env.DragonBloodline
        local V = H:connect("V", { id = 45, user = "joueurV", x = 100.5, y = 112.5, z = 0, trait = true, level = 8 })
        H:run(5)
        local heard = {}
        SD.API.onBreath(function(info) table.insert(heard, info) end)
        -- chez un joueur, l'API ne fait rien : les vrais dragons sont sur le serveur
        local VD = V.env.DragonBloodline
        local okc, whyc = VD.API.useBreath(lp(V), "forge")
        H:check(not okc and whyc == "IGUI_DBL_ServerOnly" and VD.API.dragonOf(lp(V)) == nil,
            "API chez un joueur : souffle ou dragon donnés hors du serveur")
        H:press(V, KEY.action)
        H:check(H:runUntil(function() return ownLandedNear(V) end, 70, 0.2), "V : son dragon n'est pas posé près de lui")
        local d = ownDragon("joueurV")
        local id = d.id
        d.restUntil = H:worldHours() + 1000
        H:walkTo(V, d.x + 1.5, d.y, 10)
        local invV, invS = lp(V):getInventory(), S.players[45]:getInventory()
        local function coalOf(inv) return inv:getCountType("Base.Charcoal") + inv:getCountType("Base.CharcoalCrafted") end
        -- ---------------------------------------------------------------- repas : une file arrivée d'un coup (0.10.26)
        local meals, hu5, b5 = {}, d.hunger, d.bond.joueurV
        d.hunger = 0.6
        for k = 1, 6 do meals[k] = { Stubs.giveItem(H, V, { ft = "Base.Steak", foodType = "Beef", hunger = -0.4 }) } end
        local function eaten()
            local n = 0
            for k = 1, 6 do if not invS:contains(meals[k][2]) and not invV:contains(meals[k][1]) then n = n + 1 end end
            return n
        end
        local t0 = H.now
        for k = 1, 6 do V.env.sendClientCommand(lp(V), NET, "feed", { i = id, it = meals[k][3] }) end
        H:run(0.8)
        H:check(eaten() == 4 and haloSince(V, t0, "IGUI_DBL_FeedTooSoon"),
            "six repas d'un coup : quatre comptent (gel du réseau), pas " .. eaten())
        H:run(2.0)
        for k = 1, 6 do                              -- les deux qui restent (le réseau du banc peut les avoir mélangés)
            if invS:contains(meals[k][2]) then V.env.sendClientCommand(lp(V), NET, "feed", { i = id, it = meals[k][3] }) end
        end
        H:run(0.8)
        H:check(eaten() == 5, "2,8 s plus tard : un seul repas de plus, pas " .. (eaten() - 4))
        d.hunger, d.bond.joueurV = hu5, b5
        -- ---------------------------------------------------------------- cokerie
        for k = 1, 8 do Stubs.giveItem(H, V, { ft = (k % 2 == 0) and "Base.Charcoal" or "Base.CharcoalCrafted", class = "InventoryItem" }) end
        local t1, ch1 = H.now, d.charges
        V.env.sendClientCommand(lp(V), NET, "coke", { i = id })
        H:run(1.0)
        say("cokerie : cokes %d sur le serveur, %d chez V ; charbons %d / %d ; charges %d -> %d", invS:getCountType("Base.Coke"),
            invV:getCountType("Base.Coke"), coalOf(invS), coalOf(invV), ch1, d.charges)
        H:check(invS:getCountType("Base.Coke") == 4 and invV:getCountType("Base.Coke") == 4, "cokerie : 4 cokes pas donnés (serveur ou V)")
        H:check(coalOf(invS) == 0 and coalOf(invV) == 0, "cokerie : charbons pas retirés (serveur ou V)")
        H:check(d.charges == ch1 - 1 and haloSince(V, t1, "IGUI_DBL_CokeDone"), "cokerie : pas de charge usée ou pas de réponse")
        local toV, toC = false, false
        for _, e in ipairs(H.net:find({ dir = "S>C", cmd = "breathFx", since = t1 })) do
            if type(e.args) == "table" and e.args.i == id and e.args.ck then
                if e.to == "V" then toV = true elseif e.to == "C" then toC = true end
            end
        end
        H:check(toV and toC, "cokerie : jet court pas montré à V et à C (voisin)")
        H:check(#serverFiresSince(t1) == 0, "cokerie : vrai feu allumé")
        H:check(#heard == 1 and heard[1].kind == "coke" and heard[1].owner == "joueurV" and heard[1].dragon == id,
            "API du serveur : pas de signal « après un souffle » pour la cokerie")
        -- B (pas le propriétaire) : cokerie forgée sur le dragon de V
        for _ = 1, 8 do Stubs.giveItem(H, B, { ft = "Base.Charcoal", class = "InventoryItem" }) end
        H:walkTo(B, d.x - 1.5, d.y, 30)
        local t2 = H.now
        B.env.sendClientCommand(lp(B), NET, "coke", { i = id })
        H:run(0.8)
        H:check(haloSince(B, t2, "IGUI_DBL_NotYourDragon") and S.players[B.spec.id]:getInventory():getCountType("Base.Charcoal") == 8
            and d.charges == ch1 - 1, "cokerie forgée par B sur le dragon de V : acceptée")
        -- ---------------------------------------------------------------- mue (tirage forcé sur le serveur)
        local zr = S.env.ZombRand
        S.env.ZombRand = function(a, b) if b == nil and a == 100 then return 0 end return zr(a, b) end
        sandbox("Robes", true)                         -- (le banc tourne sans les robes : ici, une robe Noir de gouffre)
        d.robe, d.bond.joueurV, d.petAt, d.moltAt = "N", 45, nil, nil
        local t3 = H.now
        V.env.sendClientCommand(lp(V), NET, "pet", { i = id })
        H:run(0.8)
        H:check(invS:getCountType("DragonBloodline.DBL_MoltScaleN") == 1 and invV:getCountType("DragonBloodline.DBL_MoltScaleN") == 1
            and haloSince(V, t3, "IGUI_DBL_PettedMolt"), "mue : écaille pas créée par le serveur (ou pas reçue par V)")
        -- 0.10.19 (relecture du 2026-12-22) : option des robes décochée, le dragon est montré Rouille : son écaille aussi
        -- (avant : celle de la robe tirée au sort, ici Noir de gouffre)
        sandbox("Robes", false)
        local rS0, rV0 = invS:getCountType("DragonBloodline.DBL_MoltScaleR"), invV:getCountType("DragonBloodline.DBL_MoltScaleR")
        d.petAt, d.moltAt = nil, nil
        V.env.sendClientCommand(lp(V), NET, "pet", { i = id })
        H:run(0.8)
        S.env.ZombRand = zr
        H:check(invS:getCountType("DragonBloodline.DBL_MoltScaleR") == rS0 + 1 and invV:getCountType("DragonBloodline.DBL_MoltScaleR") == rV0 + 1
            and invS:getCountType("DragonBloodline.DBL_MoltScaleN") == 1,
            "robes décochées : écaille de la robe tirée au sort, pas de la Rouille montrée")
        -- ---------------------------------------------------------------- onguents
        local pV, pS, pU = Stubs.giveItem(H, V, { ft = "DragonBloodline.DBL_ClayPoultice", class = "InventoryItem" })
        d.health = 0.5
        local t4 = H.now
        V.env.sendClientCommand(lp(V), NET, "heal", { i = id, it = pU })
        H:run(0.8)
        H:check(math.abs(d.health - 0.75) < 0.01 and not invS:contains(pS) and not invV:contains(pV) and haloSince(V, t4, "IGUI_DBL_Healed"),
            "cataplasme : santé, ou objet pas retiré chez V et sur le serveur")
        local lV, lS, lU = Stubs.giveItem(H, V, { ft = "DragonBloodline.DBL_LardSalve", class = "InventoryItem" })
        for k = 1, 3 do
            H:run(3.0)
            d.health, d.healAt = 0.5, nil
            V.env.sendClientCommand(lp(V), NET, "heal", { i = id, it = lU })
            H:run(0.8)
            H:check(math.abs(d.health - 0.65) < 0.01, "onguent au saindoux : soin " .. k .. " (santé " .. d.health .. ")")
        end
        say("onguent au saindoux : %d usages synchronisés, jarre vide %d sur le serveur, %d chez V", #(H.useLog or {}),
            invS:getCountType("Base.ClayJar"), invV:getCountType("Base.ClayJar"))
        H:check(not invS:contains(lS) and not invV:contains(lV) and invS:getCountType("Base.ClayJar") == 1
            and invV:getCountType("Base.ClayJar") == 1 and #(H.useLog or {}) == 3, "onguent au saindoux : usages pas synchronisés chez V")
        d.health = 1
        -- ---------------------------------------------------------------- sifflet d'un survivant (B)
        sandbox("WildDragons", 1); sandbox("AttackChance", 100)    -- (chance d'attaque > 0 : seule l'option décide)
        local w = SD.newDragon(true)
        w.state = "away"
        local _, _, wU = Stubs.giveItem(H, B, { ft = "DragonBloodline.DBL_HollowWhistle", class = "InventoryItem" })
        local t5 = H.now
        B.env.sendClientCommand(lp(B), NET, "whistle", { it = wU })
        H:run(0.8)
        -- (le serveur fait vivre ce sauvage : « away » peut devenir « pass » ; il ne doit simplement pas piquer)
        H:check(w.state ~= "dive" and haloSince(B, t5, "IGUI_DBL_WhistleNothing"),
            "sifflet de B en multijoueur, option par défaut (solo seulement) : un sauvage attiré")
        local heardBy = {}
        for _, e in ipairs(H.net:find({ dir = "S>C", cmd = "ev", since = t5 })) do
            if type(e.args) == "table" and e.args.e == "call" then heardBy[e.to] = true end
        end
        H:check(heardBy.V and not heardBy.B, "sifflet de B : pas entendu chez V (ou rejoué chez B)")
        sandbox("WhistleLure", 3)
        H:run(5.5)
        B.env.sendClientCommand(lp(B), NET, "whistle", { it = wU })
        H:run(0.5)
        H:check(w.state == "dive", "option « toujours » : aucun sauvage ne pique sur B (" .. tostring(w.state) .. ")")
        sandbox("WhistleLure", 2); sandbox("AttackChance", 0)
        -- ---------------------------------------------------------------- reposoir (serveur seul), jamais en ville
        w.state, w.x, w.y, w.ground, w.robe = "landed", 160.5, 160.5, 0, "G"
        S.env.ZombRand = function(a, b) if b == nil then return 0 end return zr(a, b) end
        local n0 = #(H.worldItems or {})
        sandbox("Robes", true)                         -- (le banc tourne sans les robes : ici, un Gris d'orage)
        local okT = SD.Server.leaveTrace(w)
        sandbox("Robes", false)
        H.zones = { { 150, 100, 170, 120, "TownZone" } }
        w.x, w.y = 160.5, 110.5
        H:check(S.cell:getGridSquare(160, 110, 0) ~= nil, "banc : case du reposoir en ville pas chargée")
        local okTown = SD.Server.leaveTrace(w)
        H.zones = nil
        S.env.ZombRand = zr
        local items = H.worldItems or {}
        H:check(okT and #items == n0 + 2 and items[n0 + 2].ft == "DragonBloodline.DBL_MoltScaleG" and not okTown,
            "reposoir : os et écaille pas posés par le serveur, ou posés en ville")
        H:check(items[n0 + 1].kept and items[n0 + 2].kept, "reposoir : trace pas gardée du nettoyage du serveur")   -- (0.10.30)
        SD.Sim.removeDragon(w)
        sandbox("WildDragons", 0)
        -- ---------------------------------------------------------------- saut en parachute (Knox Parachute)
        H.activeMods = { "KnoxParachute" }
        lp(V)._worn = { Stubs.newItem(V, "KnoxParachute.Parachute") }
        S.players[45]._worn = { Stubs.newItem(S, "KnoxParachute.Parachute") }
        H:walkTo(V, d.x + 1.5, d.y, 10)
        H:press(V, KEY.action)
        H:check(H:runUntil(function() return seated(V) end, 3), "V ne monte pas sur son dragon")
        H:pilotTo(V, { z = 6 }, 20)
        H:stopPilot(V)
        H:run(0.5)
        local h = d.z - (d.ground or 0)
        say("V en vol pour le saut : %.2f étages au-dessus du sol", h)
        H:check(h >= 3, "V pas assez haut pour sauter")
        -- B, parachute sur le dos lui aussi, forge un saut depuis le dragon de V en vol : refusé (pas son cavalier)
        lp(B)._worn = { Stubs.newItem(B, "KnoxParachute.Parachute") }
        S.players[B.spec.id]._worn = { Stubs.newItem(S, "KnoxParachute.Parachute") }
        local t6 = H.now
        B.env.sendClientCommand(lp(B), NET, "jump", { i = id, g = d.ground or 0 })
        H:run(0.5)
        H:check(d.r ~= nil and seated(V) and haloSince(B, t6, "IGUI_DBL_LandFirst"), "saut forgé par B : selle de V libérée")
        -- 0.10.14 (tour 10) : saut refusé par le serveur (sa copie de V n'a pas de parachute), refus reçu après les 3 s
        -- d'attente : la demande oubliée (Ride.late) part avec lui. Sinon, une selle reprise par le serveur dans les 15 s
        -- passait pour la réponse au saut : V lâché en l'air au lieu d'être posé au sol (vu avec Server.riderLost)
        do
            local wornS = S.players[V.spec.id]._worn
            S.players[V.spec.id]._worn = {}
            local lat0 = H.net.latency
            H.net.latency = 1900
            local tj = H.now
            H:check(VD.Ride.jump(lp(V)), "saut refusé en retard : Ride.jump refusé chez V")
            H:run(4.5)
            H.net.latency = lat0
            S.players[V.spec.id]._worn = wornS
            H:check(haloSince(V, tj, "IGUI_DBL_LandFirst") and seated(V), "saut refusé en retard : refus pas reçu, ou V "
                .. "plus en selle")
            H:check(VD.Ride.late == nil and VD.Ride.pending == nil, "saut refusé en retard : demande gardée en retard ("
                .. tostring(VD.Ride.late and VD.Ride.late.c) .. ") : une selle reprise dans les 15 s lâcherait V en l'air")
            H:run(0.5)
        end
        local t7 = H.now
        -- 0.10.5 : réseau lent (réponse « seat » après les 3 s d'attente de la demande) : V saute quand même, il n'est
        -- pas posé au sol comme si le serveur lui avait repris la selle
        local lat = H.net.latency
        H.net.latency = 1900
        local nLog = #lp(V)._proc.logLines
        H:check(VD.Ride.jump(lp(V)), "Ride.jump refusé chez V (" .. tostring(VD.Ride.jumpBlock(lp(V), VD.Ride.getDragon())) .. ")")
        H:runUntil(function() return d.r == nil and not seated(V) end, 8, 0.1)
        H.net.latency = lat
        H:run(1.0)
        local jumped, putDown = false, false
        for i = 1, #lp(V)._proc.logLines do
            local l = lp(V)._proc.logLines[i]
            if l:find("jumped from dragon", 1, true) then jumped = true end
            if l:find("removed by the server", 1, true) then putDown = true end
        end
        H:check(jumped and not putDown, "saut avec un réseau lent (réponse après 3 s) : V posé au sol comme si le serveur "
            .. "lui avait repris la selle, au lieu de sauter (demande oubliée trop tôt)")
        say("saut : assis %s, cavalier du dragon %s, état %s, V à z=%.2f", tostring(seated(V)), tostring(d.r), d.state, lp(V)._z)
        H:check(not seated(V) and d.r == nil and d.state ~= "mounted" and haloSince(V, t7, "IGUI_DBL_Jumped"),
            "saut : selle pas libérée par le serveur, ou V encore assis")
        H.activeMods = nil
        H:disconnect(V)
        sandbox("HungerRate", 0); sandbox("Mood", false); sandbox("Progression", false)
        return "cokerie, mue, onguents (usages synchronisés), sifflet coupé par défaut puis sauvage attiré, reposoir hors des villes, "
            .. "saut en parachute : tout décidé par le serveur, les objets arrivent chez le joueur"
    end }

    -- 0.10.0 « La radio du Creux » : la radio n'existe que sur le serveur (le jeu y diffuse, et envoie chaque ligne aux
    -- joueurs) ; le fichier serveur s'arrête chez un joueur ; un passage de sauvage est noté par le serveur seul ; la
    -- cassette est enregistrée partout (chaque machine lit ses textes dans sa langue).
    SC[#SC + 1] = { id = "w", v04 = true, title = "0.10 — la radio du Creux : radio sur le serveur seul, cassette partout", fn = function()
        local SD = S.env.DragonBloodline
        local W = H:connect("W", { id = 46, user = "joueurW", x = 100.5, y = 112.5, z = 0 })
        H:run(3)
        local WD = W.env.DragonBloodline
        H:check(SD.RadioServer ~= nil and SD.Radio ~= nil, "serveur : pas de radio du Creux")
        H:check(WD.RadioServer == nil, "joueur : DBL_RadioServer.lua ne s'est pas arrêté chez lui")
        H:check(WD.Radio ~= nil and WD.Radio.FREQ == SD.Radio.FREQ, "joueur : partie commune de la radio absente")
        local id = SD.Films.ID
        H:check(S.env.RecMedia and S.env.RecMedia[id] and W.env.RecMedia and W.env.RecMedia[id]
            and #W.env.RecMedia[id].lines == SD.Films.LINES, "cassette pas enregistrée sur le serveur et chez le joueur")
        -- un sauvage passe : noté sur le serveur, rien chez le joueur
        local w = SD.newDragon(true)
        w.x, w.y = 150.5, 120.5
        SD.Sim.setState(w, "pass")
        SD.removeDragon(w)
        local seen = SD.store().radioSeen
        H:check(seen and seen.x == 150.5 and seen.told == false, "passage d'un sauvage pas noté par le serveur")
        H:check(WD.store().radioSeen == nil, "passage noté chez le joueur")
        SD.store().radioSeen = nil
        H:disconnect(W)
        return "radio sur le serveur seul, fichier serveur arrêté chez le joueur, passage noté par le serveur, cassette partout"
    end }

    SC[#SC + 1] = { id = "x", v04 = true, title = "0.10.4 — retour en plein vol : « en selle » rendu par le serveur, puis effacé là-bas aussi", fn = function()
        -- 42.22.2 (banc de pz-modkit, 08/12/2026) : au retour d'un joueur, ses données sont la copie du serveur ; un
        -- envoi fait pendant OnGameStart ou OnCreatePlayer n'arrive jamais au serveur (3 connexions sur 3)
        local X = H:connect("X", { id = 47, user = "joueurX", x = 100.5, y = 130.5, z = 0, md = { DBL_mounted = 7 } })
        H:run(3)
        local XD = X.env.DragonBloodline
        H:check(XD.Ride.rejoinFrom == 7, "retour : le jeu de X n'a pas vu qu'il était en selle (DBL_mounted rendu par le serveur)")
        H:check(lp(X):getModData().DBL_mounted == nil, "retour : DBL_mounted pas effacé dans le jeu de X")
        local md = H:serverPlayerModData(47)
        H:check(md and md.DBL_mounted == nil, "retour : le serveur garde « DBL_mounted » de X (effacement envoyé pendant "
            .. "OnCreatePlayer : perdu dans le vrai jeu ; l'envoyer au premier tick)")
        H:check((X.stats.mdLostAtCreate or 0) == 0, string.format("retour : %d envoi(s) de données du joueur pendant "
            .. "OnGameStart ou OnCreatePlayer (perdus dans le vrai jeu)", X.stats.mdLostAtCreate or 0))
        H:disconnect(X)
        return "le jeu de X a vu « en selle » (copie du serveur), l'a effacé chez lui et sur le serveur, rien envoyé trop tôt"
    end }

    SC[#SC + 1] = { id = "y", v04 = true, title = "0.10.5 — un nouveau venu reprend le numéro d'un dragonnier parti : ni ses délais, ni son dragon", fn = function()
        -- le serveur redonne les numéros en ligne à chaque connexion (DBL_Server.lua, Server.startCleanup) : les
        -- horloges anti-répétition et l'appelant d'un dragon étaient gardés par numéro seul
        local function callRes(c, since)
            return H.net:find({ dir = "S>C", to = c.name, cmd = "res", since = since,
                                where = function(e) return e.args and e.args.c == "call" end })
        end
        local P1 = H:connect("P1", { id = 48, user = "joueurP1", x = 70.5, y = 165.5, z = 0, trait = true, level = 2 })
        H:run(3)
        local t0 = H.now
        H:press(P1, KEY.action)
        H:check(H:runUntil(function() return #callRes(P1, t0) > 0 end, 3), "P1 : pas de réponse à son appel")
        local d1 = ownDragon("joueurP1")
        H:check(d1 ~= nil and d1.state == "called", "P1 : son dragon n'est pas en route après l'appel")
        H:disconnect(P1)
        H:run(0.4)
        local P2 = H:connect("P2", { id = 48, user = "joueurP2", x = 70.5, y = 185.5, z = 0, trait = true, level = 2 })
        H:run(1.5)
        H:check(H.now - t0 < 5000, "scénario : le second appel doit partir moins de 5 s après le premier")
        -- 0.10.13 (tour 9) : le serveur ne garde pas l'objet d'un joueur parti (lastSeen), seulement ceux en ligne
        local SSk = S.env.DragonBloodline.Skill
        H:check(SSk.seenBy("joueurP1") == nil, "le serveur garde l'objet de P1, parti (lastSeen)")
        H:check(SSk.seenBy("joueurP2") ~= nil, "P2, en ligne, pas noté (lastSeen)")
        -- serveur vide (personne en ligne : la boucle du serveur s'arrête là) : il n'y garde pas non plus les objets
        local SD = S.env.DragonBloodline
        local onl = SD.onlinePlayers
        SD.onlinePlayers = function() return {} end
        local okE, errE = pcall(H.run, H, 0.3)
        SD.onlinePlayers = onl
        H:check(okE, "serveur vide : " .. tostring(errE))
        H:check(SSk.seenBy("joueurP2") == nil, "serveur vide : l'objet de P2 est gardé (lastSeen)")
        H:run(1.5)
        local t1 = H.now
        H:press(P2, KEY.action)
        H:check(H:runUntil(function() return #callRes(P2, t1) > 0 end, 3), "P2 (même numéro que P1, parti) : son appel, "
            .. string.format("%.1f s après celui de P1, est resté sans réponse (délais de P1 hérités)", (t1 - t0) / 1000))
        -- un piqué dont la victime (P1) est partie : le dragon renonce ; il ne fond pas sur P2, qui a son numéro sans
        -- avoir eu ni le tirage de la chance d'attaque ni l'alerte (copie du dragon, sans messages aux joueurs)
        local Sim = S.env.DragonBloodline.Sim
        local dv = U.deepcopy(d1)
        dv.state, dv.tgt, dv.tgtn = "dive", 48, "joueurP1"
        local lis = Sim.listener
        Sim.listener = {}
        local okF, focus = pcall(Sim.focus, dv, { sp(P2) })
        Sim.listener = lis
        H:check(okF, "Sim.focus : " .. tostring(focus))
        H:check(dv.state ~= "dive", "piqué : la victime (P1) partie, le dragon continue sur P2, qui a repris son numéro")
        -- 0.10.6 (relecture du 2026-12-18) : au redémarrage du serveur, Server.startCleanup efface la victime d'un piqué ;
        -- sans victime, Sim.focus visait le joueur le plus proche. Le piqué s'arrête, et un dragon appelé garde le compte
        -- de son appelant : il va vers lui quand il revient (nouveau numéro), pas vers le joueur le plus proche.
        local P1b = H:connect("P1b", { id = 50, user = "joueurP1", x = 70.5, y = 175.5, z = 0, trait = true, level = 2 })
        H:run(0.5)
        local dn = U.deepcopy(d1)
        dn.state, dn.tgt, dn.tgtn = "dive", nil, nil
        dn.x, dn.y = sp(P2):getX(), sp(P2):getY()
        Sim.listener = {}
        local okN, fN = pcall(Sim.focus, dn, { sp(P2), sp(P1b) })
        local dc = U.deepcopy(d1)
        dc.state, dc.caller, dc.callern = "called", nil, "joueurP1"
        dc.x, dc.y = sp(P2):getX(), sp(P2):getY()
        local okC, fC = pcall(Sim.focus, dc, { sp(P2), sp(P1b) })
        -- 0.10.15 : le même dragon qui se pose (landing, appelé) après le redémarrage, numéro de l'appelant effacé : le
        -- compte seul le retrouve (le bloc « called » de la 0.10.15 ne vaut pas pour landing)
        local dl = U.deepcopy(d1)
        dl.state, dl.called, dl.caller, dl.callern = "landing", true, nil, "joueurP1"
        dl.x, dl.y = sp(P2):getX(), sp(P2):getY()
        local okL, fL = pcall(Sim.focus, dl, { sp(P2), sp(P1b) })
        -- 0.10.15 (relecture du 2026-12-21) : l'appelant revenu après une coupure, sans redémarrage du serveur, a un
        -- nouveau numéro : son compte suffit ; parti, le dragon rentre au nid au lieu d'aller attendre près de P2
        local dr = U.deepcopy(d1)
        dr.state, dr.caller, dr.callern = "called", 48, "joueurP1"
        local okR, fR = pcall(Sim.focus, dr, { sp(P2), sp(P1b) })
        local dg = U.deepcopy(d1)
        dg.state, dg.caller, dg.callern = "called", 48, "joueurParti"
        local okG, fG = pcall(Sim.focus, dg, { sp(P2), sp(P1b) })
        Sim.listener = lis
        H:check(okR and fR == sp(P1b) and dr.caller == 50, "dragon appelé, appelant revenu après une coupure (nouveau numéro) : "
            .. "il va vers " .. tostring(okR and fR and fR:getUsername()) .. " (numéro noté " .. tostring(dr.caller) .. ")")
        H:check(okG and fG == nil and dg.state == "away", "dragon appelé, appelant parti : il va attendre près de "
            .. tostring(okG and fG and fG:getUsername()) .. " (état " .. tostring(dg.state) .. ")")
        H:check(okN and dn.state ~= "dive", "piqué sans victime connue (redémarrage) : le dragon continue sur le plus proche")
        H:check(okC and fC == sp(P1b), "dragon appelé, appelant revenu sous un autre numéro : il va vers le plus proche ("
            .. tostring(okC and fC and fC:getUsername()) .. ")")
        H:check(okL and fL == sp(P1b), "dragon qui se pose près de son appelant, revenu sous un autre numéro (numéro "
            .. "effacé) : il regarde " .. tostring(okL and fL and fL:getUsername()))
        local d2 = ownDragon("joueurP2")
        d1.state = "dive"
        d1.tgt, d1.tgtn = 48, "joueurP1"
        S.env.DragonBloodline.Server.startCleanup()          -- (redémarrage du serveur)
        H:check(d1.state == "climb" and d1.tgt == nil, "redémarrage pendant un piqué : état " .. tostring(d1.state))
        H:check(d2 ~= nil and d2.caller == nil and d2.callern == "joueurP2",
            "redémarrage : le compte de l'appelant du dragon de P2 effacé (" .. tostring(d2 and d2.callern) .. ")")
        -- 0.10.15 (vieilles sauvegardes, 2026-12-21) : un dragon appelé dans une partie d'avant la 0.10.5 n'a pas le
        -- compte de son appelant ; seul son propriétaire l'appelle : c'est lui, et non le premier joueur venu
        local keep = { state = d2.state, caller = d2.caller, callern = d2.callern, called = d2.called }
        d2.state, d2.caller, d2.callern = "called", 47, nil
        S.env.DragonBloodline.Server.startCleanup()          -- (redémarrage du serveur, partie 0.10.4)
        H:check(d2.caller == nil and d2.callern == "joueurP2", "redémarrage d'une partie 0.10.4 : dragon appelé sans le "
            .. "compte de son appelant (" .. tostring(d2.callern) .. ")")
        d2.state, d2.called, d2.caller, d2.callern = "landing", true, 47, nil
        S.env.DragonBloodline.Server.startCleanup()
        H:check(d2.callern == "joueurP2", "redémarrage d'une partie 0.10.4 : dragon qui se posait près de son appelant, "
            .. "compte de l'appelant (" .. tostring(d2.callern) .. ")")
        d2.state, d2.called, d2.caller, d2.callern = keep.state, keep.called, keep.caller, keep.callern
        -- 0.10.12 (tour 8) : un dragon monté dont le cavalier (P1) vient de partir, P2 ayant repris son numéro dans la
        -- seconde avant Server.checkSeats : l'XP de vol ne va pas à P2 (cavalier cherché par numéro ET nom)
        local dm = U.deepcopy(d1)
        dm.state, dm.r, dm.rn, dm.z = "mounted", 48, "joueurP1", 9
        local tx, n0 = H.now, #H.xpLog
        local okM, eM = pcall(S.env.DragonBloodline.Server.mountedStep, dm, 10.5)
        local gotXp = 0
        for i = n0 + 1, #H.xpLog do if H.xpLog[i].user == "joueurP2" then gotXp = gotXp + 1 end end
        local keptP2 = (S.env.DragonBloodline.store().xpKept or {}).joueurP2
        H:check(okM, "Server.mountedStep : " .. tostring(eM))
        H:check(gotXp == 0 and keptP2 == nil, string.format("dragon monté, cavalier P1 parti, numéro repris par P2 : XP de "
            .. "vol donnée à P2 (%d fois, réserve %s)", gotXp, tostring(keptP2 and keptP2.n)))
        H:disconnect(P1b)
        H:disconnect(P2)
        return string.format("appel de P2 répondu %.1f s après celui de P1 (même numéro) ; un piqué sur P1 parti ne "
            .. "vise pas P2 (état : %s) ; redémarrage : piqué arrêté, appelant retrouvé par son compte", (t1 - t0) / 1000,
            tostring(dv.state))
    end }

    SC[#SC + 1] = { id = "z", v04 = true, title = "0.10.5 — jeu figé en plein vol puis retour : « en selle » gardé par le serveur, ses autres clés aussi", fn = function()
        -- en jeu (42.23.0, 18/12/2026) : le serveur libère le siège d'un cavalier muet depuis 9 s avant de voir son
        -- départ ; « en selle » doit rester dans sa copie des données du joueur, et une clé que le serveur seul a écrite
        -- (un autre mod, DBL_letter) ne doit disparaître ni à la montée, ni à la descente, ni au retour
        local R = H:connect("R", { id = 49, user = "joueurR", x = 60.5, y = 140.5, z = 0, trait = true, level = 2 })
        H:run(3)
        S.players[49]._md.AutreMod_cle = 7
        callAndMount(R)
        local d = ownDragon("joueurR")
        H:check(d ~= nil and d.r == 49, "R : pas en selle sur son dragon pour le serveur")
        H:check(H:pilotTo(R, { z = 3.0 }, 8), "R : le dragon ne décolle pas")
        H:stopPilot(R)
        H:run(1.0)
        -- 0.10.5 : serveur qui rame (un tic toutes les 0,3 s) : le vol de croisière coûte la même endurance. Jusqu'à la
        -- 0.10.4, la distance d'un tic était divisée par 0,25 s (vitesse gonflée : vol compté comme un effort, × 2)
        local function cruise(sec, dir)
            local dd = ownDragon("joueurR")
            dd.stamina = 1
            H:pilot(R, { x = lp(R)._x + dir * 200, y = lp(R)._y, z = 3.0 })
            H:run(1.0)
            local s0 = dd.stamina
            H:run(sec)
            H:stopPilot(R)
            return s0 - dd.stamina
        end
        local drop1 = cruise(4, 1)
        local per = S.period
        S.period = 300
        local drop2 = cruise(4, -1)
        S.period = per
        H:run(1.0)
        say("croisière 4 s : endurance -%.4f (tics de %d ms), -%.4f (tics de 300 ms)", drop1, per, drop2)
        H:check(drop1 > 0 and math.abs(drop2 / drop1 - 1) < 0.2, string.format("serveur qui rame (tics de 0,3 s) : la "
            .. "croisière coûte %.2f fois l'endurance normale (vitesse mesurée sur 0,25 s au lieu du temps écoulé ?)",
            drop1 > 0 and drop2 / drop1 or 0))
        -- (0.10.22) le même temps compté sur place : en croisière, un tic compté 0,25 s au lieu de 0,3 s usait moins par
        -- tic, mais sa vitesse gonflée (× 1,2) le comptait parfois comme un effort (× 2) : les deux s'annulaient presque
        -- (croisière du banc à 0,88 fois la vitesse de base, rapport 1,18) et le contrôle passait. Sur place, sans
        -- vitesse, seul le temps compte : 0,98 juste, 0,81 avec le tic plafonné
        local function hover(sec)
            local dd = ownDragon("joueurR")
            dd.stamina = 1
            H:run(1.0)
            local s0 = dd.stamina
            H:run(sec)
            return s0 - dd.stamina
        end
        local hov1 = hover(4)
        S.period = 300
        local hov2 = hover(4)
        S.period = per
        say("sur place 4 s : endurance -%.4f (tics de %d ms), -%.4f (tics de 300 ms)", hov1, per, hov2)
        H:check(hov1 > 0 and math.abs(hov2 / hov1 - 1) < 0.08, string.format("serveur qui rame (tics de 0,3 s) : en vol sur "
            .. "place, %.2f fois l'endurance normale (temps du tic plafonné à 0,25 s au lieu du temps écoulé ?)",
            hov1 > 0 and hov2 / hov1 or 0))
        local md = H:serverPlayerModData(49) or {}
        H:check(md.DBL_mounted == d.id, string.format("en vol : le serveur n'a pas « DBL_mounted » de R (%s)", tostring(md.DBL_mounted)))
        H:check(md.AutreMod_cle == 7, "en vol : la clé écrite par le serveur seul a disparu de la copie du serveur")
        H:check(md.DBL_hinted == true, "l'aide du dragonnier, montée à R, n'est pas notée dans la copie du serveur (elle "
            .. "reviendrait à chaque connexion)")
        local x, y, z = sp(R)._x, sp(R)._y, sp(R)._z
        H:hang(R)
        H:run(12)
        H:check(ownDragon("joueurR").r == nil, "jeu figé 12 s : le serveur n'a pas libéré le siège du cavalier muet")
        md = H:serverPlayerModData(49) or {}
        H:check(md.DBL_mounted == d.id, "jeu figé : siège libéré, et « DBL_mounted » effacé de la copie du serveur avant "
            .. "le départ du joueur : à son retour, son jeu ne saura pas qu'il était en selle (chute)")
        local saved = U.deepcopy(md)
        H:disconnect(R)
        H:run(2)
        local R2 = H:connect("R2", { id = 50, user = "joueurR", x = x, y = y, z = math.floor(z), trait = true, level = 2, md = saved })
        H:run(4)
        local RD = R2.env.DragonBloodline
        H:check(RD.Ride.rejoinFrom == d.id, "retour : le jeu de R n'a pas vu qu'il était en selle")
        md = H:serverPlayerModData(50) or {}
        H:check(md.DBL_mounted == nil, "retour : le serveur garde « DBL_mounted » de R")
        H:check(md.AutreMod_cle == 7, "retour : la clé écrite par le serveur seul a disparu")
        -- descente et nouvelle montée : la clé reste
        H:check(H:runUntil(function() return lp(R2)._z < 0.05 end, 20, 0.1), "retour : R pas reposé au sol")
        H:run(1)
        H:disconnect(R2)
        return string.format("siège libéré pendant le gel, « en selle » gardé (dragon #%d), rendu au retour puis effacé ; "
            .. "clé du serveur gardée", d.id)
    end }

    -- 0.10.21 (partie hébergée du 2026-12-22) : serveur figé (6 images en 9,3 s) ; à la reprise, aucun message de vol lu
    -- depuis plus de 8 s : les deux cavaliers perdaient leur siège en plein vol (posés au sol, dragons rentrés au nid)
    SC[#SC + 1] = { id = "sg", v04 = true, title = "0.10.21 — serveur figé ou lent en plein vol : le cavalier garde son siège, le serveur le suit", fn = function()
        local A = H:connect("A", { id = 81, user = "joueurSG", x = 60.5, y = 160.5, z = 0, trait = true, level = 8 })
        H:run(3)
        callAndMount(A)
        local d = ownDragon("joueurSG")
        H:check(d ~= nil and d.r == 81, "A : pas en selle sur son dragon pour le serveur")
        H:check(H:pilotTo(A, { z = 3.0 }, 8), "A : le dragon ne décolle pas")
        -- la ligne y = 160 est libre d'un bord à l'autre de la carte du banc (1000 cases)
        H:pilot(A, { x = 940, y = lp(A)._y, z = 3.0 })
        H:run(1.0)
        local DS = S.env.DragonBloodline
        -- serveur figé 9,5 s ; dropRides : messages de vol envoyés pendant ce temps perdus (toute la machine figée, le jeu
        -- n'envoyait rien), sinon ils l'attendent et sont lus d'un coup à la reprise ; tickFirst : l'image du serveur passe
        -- avant eux (l'ordre du journal de la partie hébergée : « server stalled », puis les messages) ; midFirst : la file
        -- lue dans cet ordre, un message du milieu, puis un des trois quarts, puis les autres (le réseau ne garantit pas
        -- l'ordre : la série complète du banc tombait sur un tel ordre, le second prenait le crédit d'avant, la vraie
        -- position était refusée, « jump of 36.9 tiles (allowed 8.0) ») ; again : un second gel de 1,5 s juste après la file,
        -- avant tout message accepté de plus (la position notée au premier gel doit rester : la copie du serveur est
        -- alors une vieille position du milieu de la file)
        local function stall(dropRides, tickFirst, midFirst, again)
            S.nextAt = H.now + 9500
            H:run(9.45)
            local keep, n, rides = {}, 0, {}
            for _, m in ipairs(S.inbox) do
                local ride = m.from == A and m.kind == "ccmd" and m.payload.cmd == "ride"
                if ride then n = n + 1; rides[#rides + 1] = m end
                if not (ride and dropRides) then keep[#keep + 1] = m end
            end
            S.inbox = keep
            local shuffle0 = H.net.shuffle
            if midFirst and #rides >= 4 then
                table.sort(rides, function(a, b) return a.at < b.at end)
                local first = rides[1].at
                rides[#rides // 2].at, rides[(#rides * 3) // 4].at = first - 2, first - 1
                H.net.shuffle = false
            end
            say("gel : %d messages de vol %s ; prochain tic du serveur dans %d ms", n, dropRides and "perdus" or "en attente",
                S.nextAt - H.now)
            H:check(n >= 50, "serveur figé : " .. n .. " messages de vol seulement")
            -- (les positions du jeu arrivent toutes au même tic, mélangées : l'anti-triche de vitesse du jeu, imité par
            -- le banc, mesure alors d'une position ancienne à la dernière ; c'est le jeu, pas le mod : délai de grâce)
            S.players[81]._speedGraceUntil = H.now + (again and 5000 or 3000)
            local lead = DS.dist2(d.x, d.y, lp(A)._x, lp(A)._y)
            -- à la reprise : les messages en attente, la première image du serveur, puis le contrôle des sièges
            if tickFirst then DS.Server.onTick() end
            H:run(0.06)
            H.net.shuffle = shuffle0
            if again then
                S.nextAt = H.now + 1500
                H:run(1.45)
                DS.Server.onTick()
                H:run(0.5)
                -- la vraie position prise tout de suite ; avec une position du gel reprise à la copie du serveur (vieille
                -- position de la file), elle était refusée environ 1 s (le saut permis rattrape ensuite)
                local gap1 = DS.dist2(d.x, d.y, lp(A)._x, lp(A)._y)
                say("second gel juste après la file : copie du serveur %.1f cases derrière le cavalier 0,5 s après", gap1)
                H:check(gap1 < 8, string.format("second gel de 1,5 s juste après la file d'attente : copie du serveur %.1f "
                    .. "cases derrière le cavalier 0,5 s après la reprise (la position du premier gel oubliée)", gap1))
            end
            DS.Server.checkSeats()
            H:check(d.r == 81, "serveur figé 9,5 s : siège du cavalier libéré à la reprise (le gel du serveur compté comme "
                .. "un silence du cavalier)")
            -- le cavalier a volé pendant le gel : sa vraie position, loin devant la copie du serveur, doit être prise (le
            -- saut permis compte le temps du gel) ; sinon chaque message est refusé et le siège se perd 8 s plus tard
            H:run(2)
            local gap = DS.dist2(d.x, d.y, lp(A)._x, lp(A)._y)
            say("gel : cavalier %.1f cases devant la copie du serveur à la reprise, %.1f deux secondes plus tard", lead, gap)
            H:check(lead > 30 and gap < 8, string.format("serveur figé 9,5 s : copie du serveur %.1f cases derrière le "
                .. "cavalier 2 s après la reprise (%.1f à la reprise) : messages de vol refusés (saut trop grand)", gap, lead))
        end
        -- 1) toute la machine figée (partie hébergée du 2026-12-22 : 6 images du serveur en 9,3 s, les deux cavaliers
        -- posés au sol à la reprise)
        stall(true)
        -- la position du gel ne sert plus après la file d'attente : un bond forgé de 60 cases, encore dans les 8 s, est
        -- refusé (Server.limitRide n'est appelé que pour un message accepté ; renvoyé tant que le débit permis l'a
        -- peut-être jeté)
        local SV = DS.Server
        local limitRide0 = SV.limitRide
        local forgedX, forgedSeen = nil, false
        SV.limitRide = function(d0, p0, fx, ...)
            if forgedX and math.abs(fx - forgedX) < 0.01 then forgedSeen = true end
            return limitRide0(d0, p0, fx, ...)
        end
        for _ = 1, 6 do
            forgedX = d.x + 60
            forgeRide(A, d.id, forgedX, d.y, d.z)
            H:run(0.4)
            if forgedSeen then break end
        end
        SV.limitRide = limitRide0
        H:check(not forgedSeen, "après un gel du serveur : bond forgé de 60 cases accepté : la position du gel sert encore "
            .. "après la file d'attente")
        H:run(9)
        -- 2) le serveur seul figé (même partie, gel de 9,5 s en plein vol : 14 messages acceptés et 5 refusés au même tic,
        -- de vieilles positions ; puis la vraie, 131 cases plus loin, refusée : « jump of 131.0 tiles (allowed 16.2) »),
        -- dans les deux ordres
        stall(false, true)
        H:run(9)
        stall(false, false)
        H:run(9)
        stall(false, true, true)
        H:pilot(A, { x = 60.5, y = lp(A)._y, z = 3.0 })   -- demi-tour avant le bord de la carte
        H:run(9)
        stall(false, false, true)
        H:run(9)
        -- (au plus vite, touche de course : avec un cavalier lent, les messages de la file, à moins de 8 cases l'un de
        -- l'autre, passent un à un même sans la position du premier gel)
        A.keys[42] = true
        H:run(4)
        stall(false, true, true, true)
        A.keys[42] = nil
        H:run(9)
        -- un bond forgé (Server.limitRide n'est appelé que pour un message accepté) : vrai s'il a été accepté. Il est lu
        -- le premier de l'image suivante du serveur : mêlé aux vrais messages, le seau de jetons le jetait presque toujours
        -- (une quinzaine par image de 1,5 s, deux pris), et le contrôle passait sans rien vérifier
        local function forgedAccepted(dx, dy, tries)
            local limitRide1 = SV.limitRide
            local fx, fy, seen = nil, nil, false
            SV.limitRide = function(d0, p0, x0, y0, ...)
                if fx and math.abs(x0 - fx) < 0.01 and math.abs(y0 - fy) < 0.01 then seen = true end
                return limitRide1(d0, p0, x0, y0, ...)
            end
            for _ = 1, tries do
                H:run(math.max(0, (S.nextAt - H.now) / 1000 - 0.1))
                fx, fy = d.x + dx, d.y + dy
                forgeRide(A, d.id, fx, fy, d.z)
                local first
                for _, m in ipairs(S.inbox) do
                    if first == nil or m.at < first then first = m.at end
                end
                for _, m in ipairs(S.inbox) do
                    local a = m.payload and m.payload.args
                    if m.from == A and a and a.q and a.q % 1 == 0.5 and math.abs((a.x or 0) - fx) < 0.01 then
                        m.at = first - 1
                    end
                end
                local sh0 = H.net.shuffle
                H.net.shuffle = false
                H:run(0.15)
                H.net.shuffle = sh0
                if seen then break end
            end
            SV.limitRide = limitRide1
            return seen
        end
        -- 3) le serveur lent (la partie hébergée du 2026-12-22 : 6 images en 9,3 s) : une image toutes les 1,5 s pendant
        -- 30 s, chacune lit les messages arrivés depuis la précédente, mélangés ; la fenêtre ne se ferme pas, la position
        -- notée ne sert que 20 s (sa portée : 302 cases au plus) : un bond forgé de 350 cases sur le côté reste refusé
        do
            local period0 = S.period
            H:pilot(A, { x = lp(A)._x > 500 and 60.5 or 940, y = lp(A)._y, z = 3.0 })   -- loin du bord, en vol
            H:run(3)
            local x0 = lp(A)._x
            S.players[81]._speedGraceUntil = H.now + 45000
            S.period, S.nextAt = 1500, H.now + 1500
            H:run(30)
            local forged = forgedAccepted(0, 350, 3)
            S.period, S.nextAt = period0, H.now + period0
            local lead = DS.dist2(d.x, d.y, lp(A)._x, lp(A)._y)
            H:run(0.06)
            DS.Server.checkSeats()
            H:check(d.r == 81, "serveur lent (une image toutes les 1,5 s) : siège du cavalier libéré")
            H:check(not forged, "serveur lent 30 s : bond forgé de 350 cases accepté (la position notée à la première "
                .. "image lente sert plus de 20 s)")
            H:run(2)
            local gap = DS.dist2(d.x, d.y, lp(A)._x, lp(A)._y)
            say("serveur lent : %.0f cases volées, cavalier %.1f cases devant la copie du serveur à la fin, %.1f deux "
                .. "secondes plus tard", math.abs(lp(A)._x - x0), lead, gap)
            H:check(math.abs(lp(A)._x - x0) > 150, "serveur lent : le cavalier ne volait pas (" .. math.abs(lp(A)._x - x0)
                .. " cases)")
            H:check(gap < 8, string.format("serveur lent (une image toutes les 1,5 s pendant 30 s) : copie du serveur %.1f "
                .. "cases derrière le cavalier 2 s après (%.1f à la fin)", gap, lead))
        end
        -- 4) une seule image lente de 700 ms pendant un vol au plus vite (14 cases/s), messages lus dans l'ordre : le seau
        -- de jetons n'en prend que les deux plus anciens ; la copie restait 8,4 cases derrière, rattrapées à 1 case par
        -- seconde (64 cases derrière 4 s plus tard) ; le premier message de l'image passe avant ou après OnTick
        local function slowFrame(ms, tickFirst)
            A.keys[42] = true
            H:run(4)
            S.players[81]._speedGraceUntil = H.now + 4000
            local sh0 = H.net.shuffle
            H.net.shuffle = false
            S.nextAt = H.now + ms
            H:run(ms / 1000 - 0.05)
            if tickFirst then DS.Server.onTick() end
            H:run(0.1)
            H.net.shuffle = sh0
            H:run(0.5)
            local gap = DS.dist2(d.x, d.y, lp(A)._x, lp(A)._y)
            H:run(1.5)
            local gap2 = DS.dist2(d.x, d.y, lp(A)._x, lp(A)._y)
            A.keys[42] = nil
            say("image lente de %d ms (%s) : copie du serveur %.1f cases derrière le cavalier 0,5 s après, %.1f 2 s après",
                ms, tickFirst and "OnTick d'abord" or "messages d'abord", gap, gap2)
            H:check(gap < 8 and gap2 < 8, string.format("une image lente de %d ms (%s), cavalier au plus vite : copie du "
                .. "serveur %.1f cases derrière 0,5 s après, %.1f 2 s après (vraie position refusée)", ms,
                tickFirst and "OnTick d'abord" or "messages d'abord", gap, gap2))
        end
        slowFrame(700, false)
        H:run(3)
        slowFrame(700, true)
        H:pilot(A, { x = lp(A)._x > 500 and 60.5 or 940, y = lp(A)._y, z = 3.0 })
        -- 5) serveur dédié : après un gel de 9,5 s, la file lue en plusieurs images (4 commandes au plus par image), dans
        -- l'ordre, cavalier au plus vite. La position notée servait jusqu'au premier message accepté 1 s après la
        -- reprise : un vieux message de la file, encore loin derrière ; ensuite, la vraie position était refusée
        -- (serveur dédié du 2026-12-22 : « jump of 9.8 tiles (allowed 8.0); 26.4 from the stall point (allowed 18.9) »)
        do
            A.keys[42] = true
            H:run(4)
            S.nextAt = H.now + 9500
            H:run(9.45)
            S.players[81]._speedGraceUntil = H.now + 6000
            local lead = DS.dist2(d.x, d.y, lp(A)._x, lp(A)._y)
            local sh0 = H.net.shuffle
            H.net.shuffle, S.dueMax = false, 4
            local t0 = H.now
            -- la file du cavalier vidée : plus aucune de ses commandes en attente depuis plus de deux images du serveur.
            -- Elle dure ~3 s (commandes lues 4 par image, celles des autres joueurs comprises) : on compte depuis sa
            -- fin. La copie doit être à jour au plus 0,5 s après (0,1 s mesuré) ; sans la position du gel jusqu'à la fin
            -- de la file, elle rampait ensuite derrière le cavalier (1 s de plus)
            local drained = H:runUntil(function()
                for _, m in ipairs(S.inbox) do
                    if m.from == A and m.kind == "ccmd" and m.at <= H.now - 250 then return false end
                end
                return true
            end, 15, 0.1)
            local tq = (H.now - t0) / 1000
            local ok = H:runUntil(function() return DS.dist2(d.x, d.y, lp(A)._x, lp(A)._y) < 8 end, 0.5, 0.1)
            local took = (H.now - t0) / 1000
            H.net.shuffle, S.dueMax = sh0, nil
            A.keys[42] = nil
            say("file lue en plusieurs images : cavalier %.1f cases devant la copie du serveur à la reprise, file vidée "
                .. "en %.1f s, rattrapé en %.1f s", lead, tq, took)
            H:check(drained, string.format("serveur dédié, file lue en plusieurs images : file pas vidée en 15 s"))
            H:check(d.r == 81 and ok, string.format("serveur dédié, file lue en plusieurs images après un gel : copie du "
                .. "serveur pas revenue à moins de 8 cases du cavalier 0,5 s après la fin de la file (vidée en %.1f s ; "
                .. "%.1f à la reprise)", tq, lead))
            H:run(3)
        end
        -- 6) réseau du cavalier coupé 1,5 s (Wi-Fi, renvoi TCP), le serveur tourne : ses messages arrivent ensemble, le
        -- seau de jetons prend les deux plus vieux, puis la vraie position, 20 cases plus loin, était refusée à chaque
        -- message : au plus vite, l'écart ne se refermait pas (le saut permis grandit de 15 cases/s, le cavalier vole
        -- presque aussi vite) et le siège se perdait 8 s plus tard, faute de message accepté (serveur dédié chargé du
        -- 2026-12-22 : 51 et 46 bonds refusés de suite, les deux cavaliers posés au sol). Pas de gel : pas de position
        -- notée, la copie du serveur doit rattraper le cavalier d'elle-même
        H:pilot(A, { x = lp(A)._x > 500 and 60.5 or 940, y = lp(A)._y, z = 3.0 })
        do
            A.keys[42] = true
            H:run(4)
            -- (dans l'ordre : les paquets d'un même joueur arrivent dans l'ordre où il les a envoyés ; mélangés, le
            -- plus récent passait souvent le premier, et le cas ne vérifiait rien)
            local sh0 = H.net.shuffle
            H.net.shuffle = false
            H.net.holdFrom, H.net.holdUntil = A, H.now + 1500
            H:run(1.5)
            S.players[81]._speedGraceUntil = H.now + 3000
            local lead = DS.dist2(d.x, d.y, lp(A)._x, lp(A)._y)
            local t0 = H.now
            local ok = H:runUntil(function() return DS.dist2(d.x, d.y, lp(A)._x, lp(A)._y) < 8 end, 4, 0.1)
            local took = (H.now - t0) / 1000
            H.net.holdFrom, H.net.shuffle = nil, sh0
            H:run(9)
            DS.Server.checkSeats()
            local gap = DS.dist2(d.x, d.y, lp(A)._x, lp(A)._y)
            A.keys[42] = nil
            say("réseau du cavalier coupé 1,5 s : cavalier %.1f cases devant la copie du serveur, rattrapé en %.1f s, "
                .. "%.1f cases 9 s plus tard", lead, took, gap)
            H:check(lead > 12, string.format("réseau du cavalier coupé 1,5 s : copie du serveur %.1f cases derrière "
                .. "seulement (le cas ne vérifie rien)", lead))
            H:check(ok and d.r == 81, string.format("réseau du cavalier coupé 1,5 s, serveur normal : copie du serveur "
                .. "pas revenue à moins de 8 cases du cavalier en 4 s (%.1f au retour du réseau, %.1f 9 s plus tard, siège "
                .. "%s)", lead, gap, d.r == 81 and "gardé" or "perdu"))
        end
        H:run(1)
        local d2 = ownDragon("joueurSG")
        H:check(d2 ~= nil and d2.r == 81 and d2.state == "mounted", "après les gels du serveur : cavalier plus en selle ("
            .. tostring(d2 and d2.state) .. ")")
        H:check(lp(A)._z > 2, string.format("après les gels du serveur : cavalier posé au sol (z %.2f)", lp(A)._z))
        H:stopPilot(A)
        H:run(1)
        H:disconnect(A)
        return string.format("serveur figé six fois 9,5 s (une fois suivi d'un gel de 1,5 s), lent 30 s, deux images de "
            .. "700 ms, file lue en plusieurs images, réseau du cavalier coupé 1,5 s : siège gardé, copie du serveur à "
            .. "jour, en vol à z %.2f", lp(A)._z)
    end }

    -- 0.10.21 (essais du 2026-12-22, 42.23.0, tour de 29 étages de Louisville) : la recherche de toit s'arrêtait à
    -- l'étage 15, le dragon entrait dans la tour (son « sol » pris aux étages de la tour) ; au-dessus, le jeu laisse le
    -- cavalier à l'étage 31 ; le serveur ignorait chaque message au-dessus de z 18 (sa copie figée dans la tour)
    SC[#SC + 1] = { id = "tt", v04 = true, title = "0.10.21 — tour de 29 étages : par-dessus, jamais dedans ; le serveur suit jusqu'à l'étage 31", fn = function()
        local T = H:connect("T", { id = 79, user = "joueurTT", x = 474.5, y = 464.5, z = 0, trait = true, level = 8 })
        H:run(3)
        callAndMount(T)
        local d = ownDragon("joueurTT")
        H:check(d ~= nil and d.r == 79, "T : pas en selle sur son dragon pour le serveur")
        local inside = function(x, y) return x >= 480 and x < 490 and y >= 460 and y < 470 end
        local lowIn, hiC, lowSrvIn, lag = 99, 0, 99, 0
        local fp = H:onFrame(function(p)
            if p ~= T then return end
            local l = lp(T)
            if inside(l._x, l._y) then lowIn = math.min(lowIn, l._z) end
            hiC = math.max(hiC, l._z)
        end)
        local sp2 = H:onServerTick(function()
            if d and inside(d.x, d.y) then lowSrvIn = math.min(lowSrvIn, d.z) end
            if d then lag = math.max(lag, lp(T)._z - d.z) end
        end)
        H:pilotTo(T, { x = 486.5, y = 464.5, z = 6 }, 30)
        H:pilot(T, { z = 40 })
        H:run(4)
        H:stopPilot(T)
        H:run(1)
        H:removeProbe(fp)
        H:removeProbe(sp2)
        local l = lp(T)
        say("tour de 29 étages : cavalier à %.2f (le plus bas au-dessus de la tour : %.2f, le plus haut : %.2f) ; serveur "
            .. "%.2f (le plus bas au-dessus de la tour : %.2f, retard le plus grand sur le cavalier : %.2f)", l._z, lowIn, hiC,
            d.z, lowSrvIn, lag)
        local saddle = S.env.DragonBloodline.saddleLevels(d)
        H:check(inside(l._x, l._y), string.format("T n'est pas arrivé au-dessus de la tour (%.1f, %.1f)", l._x, l._y))
        -- (le toit plat du banc n'a pas d'objet : le plus haut étage occupé est le 28e, les pieds passent à l'étage 29)
        H:check(lowIn >= 29 + saddle - 0.06, string.format("dans la tour de 29 étages : cavalier à z %.2f au-dessus d'elle "
            .. "(il fallait %.2f)", lowIn, 29 + saddle))
        -- (le cavalier suit la selle, qui bouge de quelques centièmes avec l'animation ; avant : 35,8 dans le jeu)
        H:check(hiC <= 31.1, string.format("au-dessus de l'étage 31 : cavalier à z %.2f (le jeu le laisse à 31)", hiC))
        H:check(math.abs(d.z - l._z) < 0.35 and d.z > 30, string.format("serveur : copie à z %.2f, cavalier à %.2f (messages "
            .. "au-dessus de z 18 ignorés ?)", d.z, l._z))
        H:check(lowSrvIn >= 29 + saddle - 0.4, string.format("serveur : copie du dragon dans la tour (z %.2f)", lowSrvIn))
        -- arrêté contre la façade, il monte : la copie du serveur suit (le temps d'un message), elle ne reste pas en bas
        H:check(lag < 2.0, string.format("serveur : copie restée %.2f étages sous le cavalier (montée contre la façade "
            .. "rabotée ?)", lag))
        -- un jeu modifié qui annonce z 33 au-dessus de la tour : le serveur le garde à l'étage 31 (+ 0,3)
        -- (0.10.22) l'altitude gardée pour CE message, à la sortie de Server.limitRide (appelé pour un message accepté par
        -- le seau de jetons) : envoyé 60 ms après un vrai message, il était souvent jeté ; lu dans la même image qu'un
        -- vrai message, celui-ci ramenait la copie avant la mesure faite à chaque image du serveur : le contrôle passait
        -- sans rien vérifier (plafond du serveur à 31 retiré : pas vu)
        local zHi = 0
        local SV = S.env.DragonBloodline.Server
        local limitRide1 = SV.limitRide
        local read = false
        SV.limitRide = function(d0, p0, x0, y0, z0, ...)
            local a1, a2, a3, a4, a5, a6 = limitRide1(d0, p0, x0, y0, z0, ...)
            if z0 and z0 > 32.9 then read = true; zHi = math.max(zHi, a3 or 0) end
            return a1, a2, a3, a4, a5, a6
        end
        for _ = 1, 8 do
            forgeRide(T, d.id, d.x, d.y, 33)
            H:run(0.4)
            if read then break end
        end
        SV.limitRide = limitRide1
        H:check(read, "le message forgé (z 33) n'a jamais passé le seau de jetons du serveur en 8 essais : rien de vérifié")
        H:check(zHi <= 31.31, string.format("serveur : z 33 annoncé au-dessus de la tour, gardé à %.2f (étage 31 au "
            .. "plus)", zHi))
        landNow(T)
        H:check(math.abs(d.z - (29 + saddle)) < 0.1 and d.ground == 29, string.format("posé sur le toit de la tour de 29 "
            .. "étages : serveur z %.2f, sol %s", d.z, tostring(d.ground)))
        return string.format("au-dessus de la tour : cavalier %.2f, serveur %.2f, posé sur le toit (étage 29)", l._z, d.z)
    end }

    -- 0.10.22 (relecture) : chez un autre joueur, la copie d'un monté remise à zéro est rassise (keepSeated). Si
    -- « seat » arrive plus de 0,5 s après l'état « relevé » du jeu à la descente (les commandes du mod et les paquets du
    -- jeu ne prennent pas le même chemin : un paquet perdu, renvoyé), elle était rassise encore et restait assise à
    -- l'endroit de la selle : aucun état « relevé » ne vient plus. Relevée par l'observateur (forceGetUp), puis
    -- forceGetUp remis à faux : resté vrai, il relevait la copie à la montée suivante
    SC[#SC + 1] = { id = "rc", v04 = true, title = "0.10.22 — copie rassise chez un autre joueur, « seat » en retard à la descente : relevée, pas laissée assise", fn = function()
        local R = H:connect("R", { id = 83, user = "joueurRC", x = 60.5, y = 180.5, z = 0, trait = true, level = 8 })
        local O = H:connect("O", { id = 84, user = "joueurRO", x = 64.5, y = 183.5, z = 0 })
        H:run(3)
        callAndMount(R)
        local d = ownDragon("joueurRC")
        H:check(d ~= nil and d.r == 83, "R : pas en selle sur son dragon pour le serveur")
        H:run(1.0)
        local OR = O.env.DragonBloodline.Ride
        local rO = O.players[83]
        H:check(rO ~= nil and rO._sit and ridePose(rO), "O ne voit pas R assis sur son dragon posé")
        rO._sit = false                                     -- remise à zéro chez O (gel du serveur)
        H:check(H:runUntil(function() return rO._sit end, 2), "copie de R remise à zéro chez O, pas rassise en 2 s")
        H:check(OR.reseated[83] == true, "O ne note pas qu'il a rassis la copie de R")
        -- commandes du serveur vers O retenues 1,5 s ; les paquets du jeu (état, position) passent
        local net = H.net
        local post0 = net.post
        local untilMs = H.now + 1500
        net.post = function(self, from, to, kind, payload, entry)
            post0(self, from, to, kind, payload, entry)
            if to == O and kind == "scmd" and H.now < untilMs then
                local m = to.inbox[#to.inbox]
                if m and m.kind == "scmd" then m.at = math.max(m.at, untilMs) end
            end
        end
        local sx, sy = rO._x, rO._y                        -- la selle, chez O
        H:press(R, KEY.action)
        H:check(H:runUntil(function() return not lp(R)._sit and not lp(R)._block end, 3),
            "R pas descendu du dragon posé 3 s après la touche d'action")
        -- dans le jeu, la descente pose le joueur à côté du dragon : chez O, la copie tenue sur la selle, loin de sa
        -- position du réseau, reste en « movement » et n'est pas rassise (essai du 2026-12-22). Le cas reste possible
        -- quand cette position est à la selle : forcé ici (R posé au sol sous la selle)
        lp(R)._x, lp(R)._y = sx, sy
        local stoodNet, satAgain = false, false
        H:runUntil(function()
            if H.now < untilMs then
                if not rO._sit then stoodNet = true elseif stoodNet then satAgain = true end
            end
            return H.now > untilMs + 1500
        end, 6, 0.05)
        net.post = post0
        H:check(stoodNet and satAgain, string.format("cas pas atteint : chez O, copie de R relevée par le jeu %s, rassise "
            .. "avant « seat » %s", tostring(stoodNet), tostring(satAgain)))
        H:check(not rO._sit and not ridePose(rO), "O voit encore R assis 1,5 s après « seat » (copie rassise par O, « seat » "
            .. "en retard sur l'état « relevé » du jeu : laissée assise à l'endroit de la selle)")
        H:check(U.dist2(rO._x, rO._y, lp(R)._x, lp(R)._y) < 1.5, string.format("chez O, la copie de R ne suit plus R "
            .. "(%.1f,%.1f ; R en %.1f,%.1f)", rO._x, rO._y, lp(R)._x, lp(R)._y))
        H:check(rO._vars.forceGetUp ~= true, "chez O, forceGetUp resté vrai sur la copie de R")
        -- nouvelle montée : la copie est assise par l'état du jeu, O n'a pas à la rassoir
        H:press(R, KEY.action)
        H:check(H:runUntil(function() return seated(R) end, 3), "R ne remonte pas sur son dragon posé")
        H:run(2.0)
        H:check(rO._sit and ridePose(rO), "O ne voit pas R assis à sa nouvelle montée")
        H:check(OR.reseated[83] == nil, "O a dû rassoir la copie de R à sa nouvelle montée (forceGetUp resté vrai : la "
            .. "copie relevée dès que le jeu l'assoit)")
        H:press(R, KEY.action)
        H:check(H:runUntil(function() return not lp(R)._sit end, 3), "R ne redescend pas")
        H:run(2.0)
        H:check(not rO._sit and not ridePose(rO), "O voit encore R assis après sa seconde descente")
        H:disconnect(R)
        H:disconnect(O)
        return "copie rassise par O, relevée à la descente malgré « seat » 1,5 s en retard ; assise par le jeu à la montée "
            .. "suivante"
    end }

    -- 0.10.26 (relecture) : le serveur rame, le joueur redemande : monter et descendre réussissent sans message d'échec ;
    -- monté trop tard, le joueur déjà loin : le dragon l'attend au sol ; souffle visé hors des étages du jeu : pas relayé
    SC[#SC + 1] = { id = "sl", v04 = true, title = "0.10.26 — serveur lent : demandes répétées sans faux refus, dragon qui attend ; souffle à un étage impossible", fn = function()
        local R = H:connect("R", { id = 85, user = "joueurSL", x = 60.5, y = 240.5, z = 0, trait = true, level = 8 })
        H:run(3)
        callAndMount(R)
        local d = ownDragon("joueurSL")
        H:check(d ~= nil and d.r == 85, "R : pas en selle sur son dragon pour le serveur")
        local function refusals(since)
            local out = {}
            for _, m in ipairs(H.net:find({ dir = "S>C", to = "R", cmd = "res", since = since })) do
                if m.args.k ~= true and m.args.k ~= 1 then out[#out + 1] = tostring(m.args.c) .. " " .. tostring(m.args.w) end
            end
            return table.concat(out, ", ")
        end
        local function twice(cmd, args)
            local since = H.now
            for _ = 1, 2 do R.env.sendClientCommand(lp(R), NET, cmd, args) end
            H:run(1.5)
            return refusals(since)
        end
        local l = lp(R)
        local no = twice("dismount", { i = d.id, x = d.x, y = d.y, z = d.z, g = d.ground })
        H:check(d.state == "landed" and d.r == nil, "R pas descendu")
        H:check(no == "", "descendu, puis refus affiché pour la même demande : " .. no)
        H:teleport(R, d.x + 1.5, d.y, 0)
        H:run(0.5)
        no = twice("mount", { i = d.id })
        H:check(d.state == "mounted" and d.r == 85, "R pas remonté")
        H:check(no == "", "en selle, puis refus affiché pour la même demande : " .. no)
        -- un autre joueur ne profite pas du silence : un vrai refus reste dit
        local since = H.now
        R.env.sendClientCommand(l, NET, "dismount", { i = 99999 })
        H:run(1.0)
        H:check(refusals(since) ~= "", "descente d'un dragon inconnu : aucun refus")
        -- souffle à un étage impossible : rien chez les voisins
        for _, z in ipairs({ 1e7, -1e7, 32, -33 }) do
            since = H.now
            R.env.sendClientCommand(l, NET, "breath", { i = d.id, x = d.x + d.hx * 5, y = d.y + d.hy * 5, z = z, a = d.hx,
                b = d.hy, r = 8, t = {} })
            H:run(1.0)
            H:check(#H.net:find({ dir = "S>C", cmd = "breathFx", since = since }) == 0, "souffle relayé à l'étage " .. z)
        end
        twice("dismount", { i = d.id, x = d.x, y = d.y, z = d.z, g = d.ground })
        H:teleport(R, d.x + 1.5, d.y, 0)
        H:run(0.5)
        -- « seat » retenu 1 s, R s'éloigne de 14 cases avant qu'il arrive
        local net = H.net
        local post0 = net.post
        local untilMs = H.now + 1000
        net.post = function(self, from, to, kind, payload, entry)
            post0(self, from, to, kind, payload, entry)
            if to == R and kind == "scmd" and H.now < untilMs then
                local m = to.inbox[#to.inbox]
                if m and m.kind == "scmd" then m.at = math.max(m.at, untilMs) end
            end
        end
        R.env.sendClientCommand(l, NET, "mount", { i = d.id })
        H:run(0.4)
        H:check(d.state == "mounted" and d.r == 85, "cas pas atteint : montée pas acceptée")
        H:teleport(R, d.x + 14, d.y, 0)
        H:run(2.0)
        net.post = post0
        H:check(not l._sit and R.env.DragonBloodline.Ride.dragonId == nil, "R en selle à 14 cases de son dragon")
        H:check(d.state == "landed" and d.r == nil, "dragon pas laissé au sol : " .. tostring(d.state) .. ", cavalier "
            .. tostring(d.r))
        -- « seat » retenu 1 s, le joueur monte en voiture avant qu'il arrive : pas en selle au volant, siège rendu
        local function carFirst(c, cmd, seat)
            untilMs = H.now + 1000
            net.post = function(self, from, to, kind, payload, entry)
                post0(self, from, to, kind, payload, entry)
                if to == c and kind == "scmd" and H.now < untilMs then
                    local m = to.inbox[#to.inbox]
                    if m and m.kind == "scmd" then m.at = math.max(m.at, untilMs) end
                end
            end
            c.env.sendClientCommand(lp(c), NET, cmd, { i = d.id })
            H:run(0.4)
            H:check(d[seat] == lp(c)._id, "cas pas atteint : " .. cmd .. " pas accepté")
            H:setVehicle(c, true)
            H:run(2.0)
            net.post = post0
            H:check(not seated(c) and not lp(c)._sit, c.name .. " en selle et en voiture (" .. cmd .. ")")
            H:check(d[seat] == nil, c.name .. " en voiture : siège gardé sur le serveur")
            H:setVehicle(c, false)
            H:run(0.5)
        end
        H:teleport(R, d.x + 1.5, d.y, 0)
        H:run(0.5)
        carFirst(R, "mount", "r")
        H:check(d.state == "landed", "cavalier en voiture : dragon pas laissé au sol (" .. tostring(d.state) .. ")")
        -- le passager aussi : monter derrière, redemandé
        H:teleport(R, d.x + 1.5, d.y, 0)
        H:run(0.5)
        R.env.sendClientCommand(l, NET, "mount", { i = d.id })
        H:run(1.5)
        H:check(d.state == "mounted" and d.r == 85, "R pas remonté avant le passager")
        -- (0.10.26) monté depuis un banc : il se lève d'abord, puis prend la pose de selle ; de même derrière, depuis un lit
        R.env.sendClientCommand(l, NET, "dismount", { i = d.id })
        H:run(1.5)
        H:teleport(R, d.x + 1.5, d.y, 0)
        H:run(0.5)
        l._furniture = "chair"
        R.env.sendClientCommand(l, NET, "mount", { i = d.id })
        H:run(2)
        H:check(seated(R) and l._furniture == nil, "R en selle, encore assis sur son banc")
        -- l'API d'un autre mod avec un texte ou un nombre au lieu d'un joueur : nil, sans erreur
        local okA, who = pcall(S.env.DragonBloodline.API.dragonOf, "x")
        H:check(okA and who == nil, "API.dragonOf(\"x\") sur un serveur : erreur, ou un dragon")
        d.bond["joueurSL"] = 95
        local P = H:connect("P", { id = 86, user = "passagerSL", x = d.x - 2.5, y = d.y, z = 0, trait = false })
        H:run(3)
        carFirst(P, "board", "p")
        H:teleport(P, d.x - 1.5, d.y, 0)
        H:run(0.5)
        lp(P)._furniture = "bed"
        P.env.sendClientCommand(lp(P), NET, "board", { i = d.id })
        H:run(2)
        H:check(d.p == 86 and seated(P) and lp(P)._furniture == nil, "P derrière, encore couché sur son lit")
        P.env.sendClientCommand(lp(P), NET, "leave", { i = d.id })
        H:run(1.5)
        H:check(d.p == nil and not seated(P), "P pas descendu")
        H:teleport(P, d.x - 1.5, d.y, 0)
        H:run(0.5)
        H:check(d.state == "mounted" and d.r == 85 and seated(R), "passager en voiture : cavalier perdu")
        since = H.now
        lp(P)._aim = true                         -- (0.10.26) il vise en montant : la visée est lâchée
        for _ = 1, 2 do P.env.sendClientCommand(lp(P), NET, "board", { i = d.id }) end
        H:run(1.5)
        H:check(d.p == 86 and seated(P) and lp(P)._aim == false, "P pas assis derrière R")
        -- (0.10.26) « Marcher ici » demandé en selle, devant ou derrière : retiré de la file, sinon rien d'autre ne démarre
        -- une fois la marche du jeu, une fois celle qu'un autre mod en dérive
        for _, C in ipairs({ P, R }) do lp(C)._walkAct = true end
        H:run(1)
        H:check(lp(P)._walkAct == false and lp(R)._walkAct == false, "marche demandée en selle : gardée dans la file")
        for _, C in ipairs({ P, R }) do
            C.env.ISTimedActionQueue.getTimedActionQueue(lp(C)).queue[1] = { Type = "PathfindToMountPoint",
                SuperType = { Type = "ISWalkToTimedActionF", SuperType = { Type = "ISBaseTimedAction" } } }
        end
        H:run(1)
        for _, C in ipairs({ P, R }) do
            H:check(C.env.ISTimedActionQueue.getTimedActionQueue(lp(C)).queue[1] == nil,
                "marche d'un autre mod en selle : gardée dans la file")
        end
        for _, m in ipairs(H.net:find({ dir = "S>C", to = "P", cmd = "res", since = since })) do
            H:check(m.args.k == true or m.args.k == 1, "assis derrière, puis refus affiché pour la même demande : "
                .. tostring(m.args.w))
        end
        H:disconnect(P)
        H:disconnect(R)
        return "monter (devant, derrière) et descendre deux fois : aucun faux refus ; assis trop tard ou déjà en voiture : le dragon attend ; "
            .. "souffle borné"
    end }

    SC[#SC + 1] = { id = "tp", v04 = true, title = "0.10.26 — un administrateur téléporte le passager, puis le cavalier, en vol : ils quittent la selle et restent où on les a mis", fn = function()
        local R = H:connect("R", { id = 87, user = "joueurTP", x = 60.5, y = 240.5, z = 0, trait = true, level = 8 })
        H:run(3)
        callAndMount(R)
        local d = ownDragon("joueurTP")
        d.bond["joueurTP"] = 95
        local P = H:connect("P", { id = 88, user = "passagerTP", x = d.x - 2.5, y = d.y, z = 0, trait = false })
        H:run(3)
        P.env.sendClientCommand(lp(P), NET, "board", { i = d.id })
        H:run(1.5)
        H:check(seated(R) and seated(P), "cas pas atteint : R et P pas en selle")
        -- un autre cavalier à 40 cases : sa copie, tenue par les jeux de R et de P, ne les fait pas descendre
        local Q = H:connect("Q", { id = 89, user = "voisinTP", x = d.x + 40, y = d.y, z = 0, trait = true, level = 8 })
        H:run(3)
        callAndMount(Q)
        H:run(2)
        H:check(seated(Q) and U.dist2(lp(Q)._x, lp(Q)._y, lp(R)._x, lp(R)._y) > 15, "cas pas atteint : Q pas en selle plus loin")
        H:check(seated(R) and seated(P), "descendus parce qu'un autre joueur est en selle plus loin")
        H:disconnect(Q)
        H:keys(R, { KEY.up }, true); H:run(3); H:keys(R, { KEY.up }, false)
        H:check(lp(R)._z > 2 and lp(P)._z > 2, "cas pas atteint : pas en vol")
        local fall0 = #H.fallDamage
        for _, c in ipairs({ P, R }) do
            local p = lp(c)
            local x, y = p._x + 60, p._y + 60
            H:teleport(c, x, y, 0)
            H:run(3)
            H:check(not seated(c) and U.dist2(p._x, p._y, x, y) < 1 and p._z < 0.05, string.format(
                "%s téléporté en %.0f,%.0f : à %.0f,%.0f, étage %.1f, en selle %s", c.name, x, y, p._x, p._y, p._z, tostring(seated(c))))
            H:check(not p._block and not p:isNoClip(), c.name .. " téléporté : commandes ou collisions pas rendues")
            H:check(c == R and d.r == nil or c == P and d.p == nil and d.r == 87 and seated(R), c.name .. " téléporté : siège gardé "
                .. "sur le serveur, ou cavalier perdu avec son passager")
        end
        H:check(d.state ~= "mounted", "dragon monté par personne : " .. tostring(d.state))
        H:check(#H.fallDamage == fall0, "dégâts de chute après une téléportation")
        H:disconnect(P)
        H:disconnect(R)
        return "passager puis cavalier : au sol là où on les a mis, le dragon repart"
    end }

    SC[#SC + 1] = { id = "ab", v04 = true, title = "survol d'un abri interdit (0.10.26) : le renvoi du jeu au coin nord-ouest ne fait pas quitter la selle", fn = function()
        local R = H:connect("R", { id = 87, user = "joueurAB", x = 60.5, y = 240.5, z = 0, trait = true, level = 8 })
        H:run(3)
        callAndMount(R)
        local d = ownDragon("joueurAB")
        d.bond["joueurAB"] = 95
        local P = H:connect("P", { id = 88, user = "passagerAB", x = d.x - 2.5, y = d.y, z = 0, trait = false })
        H:run(3)
        P.env.sendClientCommand(lp(P), NET, "board", { i = d.id })
        H:run(1.5)
        H:keys(R, { KEY.up }, true); H:run(3); H:keys(R, { KEY.up }, false)
        H:run(1)
        H:check(seated(R) and seated(P) and lp(R)._z > 2, "cas pas atteint")
        local p = lp(R)
        -- abri 30 x 34 autour de la place du cavalier : x0, y0 = coin nord-ouest
        local x0, y0 = math.floor(p._x) - 17, math.floor(p._y) - 20
        for _, c in ipairs({ R, P }) do
            local sh = { getX = function() return x0 end, getY = function() return y0 end,
                getX2 = function() return x0 + 30 end, getY2 = function() return y0 + 34 end }
            rawset(c.env, "SafeHouse", { getSafehouseList = function()
                return { size = function() return 1 end, get = function() return sh end } end })
        end
        for k = 1, 3 do
            for _, c in ipairs({ P, R }) do
                local q = lp(c)
                H:teleport(c, x0 - 1, y0 - 1, 0)
                H:run(2)
                H:check(seated(c) and q._z > 2, string.format("renvoi %d de %s : plus en selle", k, c.name))
            end
        end
        -- un administrateur, lui, est toujours obéi
        H:teleport(R, p._x + 60, p._y + 60, 0)
        H:run(3)
        H:check(not seated(R), "téléportation d'administrateur annulée")
        H:disconnect(P); H:disconnect(R)
        return "survol permis, administrateur obéi"
    end }

    SC[#SC + 1] = { id = "vo", v04 = true, title = "le voisin (0.10.26) : souffle reçu sans la copie du dragon, dragons derrière l'écran de mort, fiche d'un dragon mort", fn = function()
        sandbox("DragonCanDie", true)
        local R = H:connect("R", { id = 87, user = "joueurVO", x = 60.5, y = 240.5, z = 0, trait = true, level = 8 })
        H:run(3)
        callAndMount(R)
        local d = ownDragon("joueurVO")
        local id = d.id
        local W = H:connect("W", { id = 88, user = "temoinVO", x = d.x + 6, y = d.y + 12, z = 0, trait = false })
        H:run(3)
        local WD, RD = W.env.DragonBloodline, R.env.DragonBloodline
        -- la copie du dragon oubliée chez W (serveur figé), puis le souffle arrive avant l'état suivant
        local zs, ids = {}, {}
        for k = 1, 3 do
            zs[k] = H.world:addZombie(d.x + 5 + k, d.y, 0, "W")
            ids[k] = zs[k].id
        end
        H:run(0.6)
        local view = WD.view
        WD.view = {}
        WD.NetClient.handle("breathFx", { i = id, x = d.x + 6, y = d.y, z = 0, r = 10, zs = ids })
        WD.view = view
        local lit = 0
        for k = 1, 3 do
            local c = W.zombieById[ids[k]]
            if c and c._onFire then lit = lit + 1 end
        end
        H:check(lit == 3, "souffle reçu sans la copie du dragon : " .. lit .. " zombie(s) en feu sur 3 chez le voisin")
        -- W mort : le dragon qui vole devant lui bat toujours des ailes
        H:keys(R, { KEY.up }, true); H:run(2.5); H:keys(R, { KEY.up }, false)
        rawset(lp(W), "_dead", true)
        local frames, n = {}, 0
        local f = H:onFrame(function(p, fr)
            if p ~= W then return end
            for _, e in ipairs(fr.dragons) do
                if not frames[e.key] then frames[e.key] = true; n = n + 1 end
            end
        end)
        H:pilot(R, { x = lp(R)._x + 25, y = lp(R)._y, z = 5 })
        H:run(2)
        H:removeProbe(f); H:stopPilot(R)
        H:check(n >= 4, "derrière l'écran de mort, le dragon vole les ailes figées (" .. n .. " image(s) en 2 s)")
        -- le dragon meurt ; sa dernière fiche arrive après « gone »
        H:check(RD.NetClient.mine ~= nil and RD.NetClient.mine.id == id, "banc : pas de fiche avant la mort")
        RD.NetClient.handle("st", { q = 1e6, d = { { i = id, s = "gone" } } })
        local mine = RD.NetClient.mine
        RD.NetClient.handle("dst", { i = id, q = 1e6, st = 1, ch = 1 })
        say("fiche du dragon mort : %s, puis %s", mine and "là" or "retirée", RD.NetClient.mine and "revenue" or "toujours absente")
        H:check(mine == nil and RD.NetClient.mine == nil, "la fiche du dragon mort est revenue")
        return "zombies du voisin en feu, ailes qui battent, fiche retirée"
    end }

    -- (0.10.27) le numéro des messages « st » et « snap » grandit tant que le serveur tourne ; au-delà de 10 millions, Net.num
    -- le rendait nil chez les joueurs : tout message jeté, tous les dragons figés jusqu'au redémarrage du serveur
    SC[#SC + 1] = { id = "nq", v04 = true, title = "0.10.27 — serveur allumé depuis des jours : numéros de message au-delà de 10 millions", fn = function()
        sandbox("Progression", true); sandbox("WildDragons", 0); sandbox("AttackChance", 0)
        local R = H:connect("R", { id = 93, user = "joueurNQ", x = 60.5, y = 240.5, z = 0, trait = true, level = 8 })
        H:run(3)
        callAndMount(R)
        local d = ownDragon("joueurNQ")
        local W = H:connect("W", { id = 94, user = "temoinNQ", x = d.x + 6, y = d.y + 12, z = 0, trait = false })
        H:run(3)
        local function up(f, name) for i = 1, 60 do local n, v = debug.getupvalue(f, i); if n == name then return v, i end; if not n then return end end end
        local nextQ = up(S.env.DragonBloodline.Server.sendStates, "nextQ")
        local _, i = up(nextQ, "stQ")
        debug.setupvalue(nextQ, i, 9999990)
        local rt = up(S.env.DragonBloodline.Server.sendStats, "rt")
        rt(d).statsQ = 9999995
        H:run(4)
        H:check(up(nextQ, "stQ") > 1e7 + 5, "cas pas atteint : numéro " .. tostring(up(nextQ, "stQ")))
        landNow(R); H:press(R, KEY.action); H:run(2)
        H:check(not seated(R), "cas pas atteint : R pas descendu")
        d = ownDragon("joueurNQ"); d.restUntil = 0        -- il repart tout de suite, sans cavalier : rien que des « st »
        local worst, n = 0, 0
        for _ = 1, 40 do
            H:run(0.2)
            d = ownDragon("joueurNQ")
            local v = W.env.DragonBloodline.view["d" .. d.id]
            if d.state ~= "away" then
                n = n + 1
                worst = math.max(worst, v and U.dist2(d.x, d.y, v.x, v.y) or 999)
            end
        end
        H:check(n >= 10, "cas pas atteint : dragon jamais en vol (" .. n .. ")")
        H:check(worst < 5, string.format("numéro au-delà de 10 millions : le voisin voit le dragon à %.0f cases de sa place", worst))
        local mine = R.env.DragonBloodline.NetClient.mine
        H:check(mine and mine.q and mine.q > 1e7 or rt(d).statsQ <= 1e7, "fiche du propriétaire jetée au-delà de 10 millions")
        H:disconnect(W); H:disconnect(R)
        return string.format("écart %.1f case(s) au plus, %d mesures", worst, n)
    end }

    -- (0.10.34) un serveur plein : un dragon posé ne relit pas tous les zombies du serveur, et un dragon au nid dont le
    -- propriétaire est absent n'est pas comparé à chaque joueur, à chaque tic
    SC[#SC + 1] = { id = "ct", v04 = true, title = "0.10.34 — serveur plein : dragon posé au milieu des zombies, cent dragons au nid de comptes absents", fn = function()
        sandbox("Progression", true); sandbox("WildDragons", 0); sandbox("AttackChance", 0)
        sandbox("DragonDamage", 1); sandbox("Mood", true)
        local R = H:connect("R", { id = 95, user = "joueurCT", x = 60.5, y = 240.5, z = 0, trait = true, level = 8 })
        H:run(3)
        callAndMount(R); landNow(R); H:press(R, KEY.action); H:run(2)
        H:check(not seated(R), "cas pas atteint : R pas descendu")
        local D = S.env.DragonBloodline
        local d = ownDragon("joueurCT")
        d.restUntil = 1e9
        H:check(d.state == "landed", "cas pas atteint : dragon " .. tostring(d.state))
        local z1 = H.world:addZombie(d.x + 0.4, d.y, 0, "R")
        local z2 = H.world:addZombie(d.x + 4, d.y + 2, 0, "R")
        D.Needs.init(d, "joueurCT", 50)
        local h0, s0 = d.health, d.stress
        local before = S.stats.zombieLists or 0
        H:run(5)
        H:check((S.stats.zombieLists or 0) == before, string.format("la liste de tous les zombies est lue %d fois en 5 s pour un dragon posé",
            (S.stats.zombieLists or 0) - before))
        H:check(d.health < h0 and d.stress > s0, string.format("zombies oubliés : santé %.3f -> %.3f, humeur %.2f -> %.2f", h0, d.health, s0, d.stress))
        H.world.zombies[z1.id], H.world.zombies[z2.id] = nil, nil
        -- cent comptes absents, dragon au nid
        for i = 1, 100 do
            local e = D.newDragon(false)
            e.owner, e.state, e.x, e.y = "absentCT" .. i, "away", 60 + i, 240
            D.Needs.init(e, e.owner, 50); D.Dragon.defaults(e)
        end
        H:run(2)
        local real, n = D.onlinePlayers, 0
        local ticks = D.Server.ticks
        D.onlinePlayers = function() n = n + 1; return real() end
        H:run(3)
        D.onlinePlayers = real
        ticks = D.Server.ticks - ticks
        for id, e in pairs(D.store().dragons) do if tostring(e.owner):find("^absentCT") then D.store().dragons[id] = nil end end
        H:check(n <= ticks * 6, string.format("joueurs en ligne relus %d fois en %d tics", n, ticks))
        sandbox("DragonDamage", 0); sandbox("Mood", false)
        H:disconnect(R)
        return string.format("santé %.3f -> %.3f, joueurs relus %.1f fois par tic", h0, d.health, n / ticks)
    end }

    -- (0.10.35) reconnecté pendant que le serveur rame : le « hello » renvoyé après 3 s était lu après « mount »
    SC[#SC + 1] = { id = "bj", v04 = true, title = "0.10.35 — « hello » en retard : monté juste après une reconnexion, serveur lent ; cavalier et passager gardent leur siège", fn = function()
        sandbox("Progression", true); sandbox("WildDragons", 0); sandbox("AttackChance", 0)
        local spec = { id = 97, user = "joueurBJ", x = 60.5, y = 240.5, z = 0, trait = true, level = 8 }
        local R = H:connect("R", spec)
        H:run(3)
        callAndMount(R); landNow(R); H:press(R, KEY.action); H:run(2)
        local d = ownDragon("joueurBJ")
        H:check(not seated(R) and d.state == "landed", "cas pas atteint : dragon " .. tostring(d.state))
        d.restUntil = 1e9
        d.stamina = 0.5                 -- il vient de voler : le serveur redit son endurance, l'arrivant le voit avant la réponse au « hello »
        H:disconnect(R); H:run(3)
        spec.x, spec.y = d.x + 1.5, d.y + 0.5
        local t0 = H.now
        R = H:connect("R", spec)
        H:runUntil(function() return #H.net:find({ dir = "C>S", cmd = "hello", since = t0 }) > 0 end, 30, 0.01)
        S.nextAt = H.now + 3700
        H:run(1.5)
        H:press(R, KEY.action)
        H:run(5)
        local n = #H.net:find({ dir = "C>S", cmd = "hello", since = t0 })
        H:check(n >= 2 and #H.net:find({ dir = "C>S", cmd = "mount", since = t0 }) == 1, "cas pas atteint : " .. n .. " « hello »")
        H:check(seated(R) and d.state == "mounted" and d.rn == "joueurBJ", "« hello » en retard : dragon " .. d.state .. ", cavalier " .. tostring(d.rn))
        -- le passager, de même
        d.bond["joueurBJ"] = 95
        local P = H:connect("P", { id = 98, user = "passagerBJ", x = d.x - 2.5, y = d.y, z = 0, trait = false })
        H:run(3)
        P.env.sendClientCommand(lp(P), NET, "board", { i = d.id }); H:run(1.5)
        H:check(seated(P), "cas pas atteint : P pas derrière")
        P.env.sendClientCommand(lp(P), NET, "hello", { v = "x" }); H:run(1.5)
        H:check(seated(P) and seated(R) and d.pn == "passagerBJ", "« hello » en retard du passager : descendu")
        -- une vraie reconnexion en selle, elle, rend le siège (nouvel objet du jeu, même numéro, même compte)
        spec.x, spec.y = lp(R)._x, lp(R)._y
        H:disconnect(R); R = H:connect("R", spec); H:run(4)
        H:check(d.rn == nil and d.state ~= "mounted" and not seated(R), "reconnecté en selle : siège gardé, dragon " .. d.state)
        H:disconnect(P); H:disconnect(R)
        return n .. " « hello », toujours en selle"
    end }

    -- (0.10.27) l'horloge d'un ordinateur recule (remise à la main, double démarrage) : DBL.ms ne recule jamais
    SC[#SC + 1] = { id = "hr", v04 = true, title = "0.10.27 — l'horloge du joueur, puis celle du serveur, reculées en plein vol ; l'appel ensuite", fn = function()
        sandbox("Progression", true); sandbox("WildDragons", 0); sandbox("AttackChance", 0)
        local R = H:connect("R", { id = 95, user = "joueurHR", x = 60.5, y = 240.5, z = 0, trait = true, level = 5 })
        H:run(3)
        callAndMount(R)
        for _, e in ipairs({ { R, "du joueur" }, { S, "du serveur" } }) do
            H:pilot(R, { x = lp(R)._x + 60, y = lp(R)._y, z = 4 }); H:run(3)
            H:check(seated(R), "cas pas atteint : pas en vol avant le recul de l'horloge " .. e[2])
            e[1].clockOffset = e[1].clockOffset - 60 * 1000
            local worst = 0
            for _ = 1, 14 do
                H:run(1)
                local d = ownDragon("joueurHR")
                H:check(seated(R) and d.state == "mounted", "horloge " .. e[2] .. " reculée de 60 s : cavalier posé, dragon " .. d.state)
                worst = math.max(worst, U.dist2(d.x, d.y, lp(R)._x, lp(R)._y))
            end
            H:check(worst < 8, string.format("horloge %s reculée de 60 s : le serveur a le dragon à %.0f cases du cavalier", e[2], worst))
            H:stopPilot(R)
        end
        landNow(R); H:press(R, KEY.action); H:run(3)
        H:check(not seated(R), "cas pas atteint : R pas descendu")
        H:teleport(R, 100, 300, 0); H:run(20)
        R.clockOffset = R.clockOffset - 3600 * 1000
        local t0, texts = H.now, #R.halos
        for _ = 1, 3 do H:press(R, KEY.action); H:run(15) end
        local asked = #H.net:find({ dir = "C>S", cmd = "call", since = t0 })
        H:check(asked + #R.halos - texts > 0, "horloge du joueur reculée d'une heure : trois appels sans demande ni texte")
        H:disconnect(R)
        return "en selle après les deux reculs, appel entendu"
    end }

    -- (0.10.26, essai du 2026-12-27, serveur dédié) mort en vol au-dessus de l'eau : une seconde après, le serveur renvoie
    -- à tous l'endroit de la mort, celui de SA copie ; le corps, que le jeu du mort avait posé sur la rive, revenait sur l'eau
    SC[#SC + 1] = { id = "mo", v04 = true, title = "0.10.26 — mort en vol au-dessus de l'eau : le corps sur la rive pour le serveur aussi", fn = function()
        local W = H.world
        local R = H:connect("R", { id = 91, user = "joueurMO", x = 595.5, y = 630.5, z = 0, trait = true, level = 8 })
        H:run(3)
        callAndMount(R)
        local d = ownDragon("joueurMO")
        d.bond["joueurMO"] = 95
        local P = H:connect("P", { id = 92, user = "passagerMO", x = d.x - 2.5, y = d.y, z = 0, trait = false })
        H:run(3)
        P.env.sendClientCommand(lp(P), NET, "board", { i = d.id })
        H:run(1.5)
        H:check(seated(R) and seated(P), "cas pas atteint : R et P pas en selle")
        H:keys(R, { KEY.up }, true); H:run(3); H:keys(R, { KEY.up }, false)
        H:pilot(R, { x = 610, y = 630.5, z = 5 })
        H:runUntil(function() return lp(R)._x > 606 end, 20, 0.1)
        H:stopPilot(R); H:run(0.5)
        for _, c in ipairs({ P, R }) do
            local q, w = sp(c), lp(c)
            H:check(W:isLake(math.floor(q._x), math.floor(q._y)) and q._z > 2, "cas pas atteint : " .. c.name .. " pas au-dessus du lac")
            rawset(q, "_dead", true); rawset(w, "_dead", true)
            c:fire("OnPlayerDeath", w)
            H:run(1)
            for who, b in pairs({ ["son jeu"] = w, ["le serveur"] = q }) do
                H:check(b._z == 0 and not W:isLake(math.floor(b._x), math.floor(b._y)), string.format(
                    "mort au-dessus de l'eau (%s) : pour %s, corps en %.1f,%.1f étage %.1f", c.name, who, b._x, b._y, b._z))
            end
        end
        H:run(5)
        local n = 0
        for _ in pairs(S.env.DragonBloodline.Server.laying) do n = n + 1 end
        H:check(n == 0, n .. " mort(s) encore tenu(s) par le serveur après 5 s")
        H:disconnect(P); H:disconnect(R)
        return "passager puis dragonnier : corps sur la rive, chez eux et sur le serveur"
    end }

    -- ================================================================ déroulement
    local only
    if opts.only then
        only = {}
        for s in opts.only:gmatch("[^,]+") do only[s] = true end
        local changed = true
        while changed do
            changed = false
            for _, sc in ipairs(SC) do
                if only[sc.id] then
                    for _, d in ipairs(sc.deps or {}) do if not only[d] then only[d] = true; changed = true end end
                end
            end
        end
    end
    local status, failed = {}, 0
    for _, sc in ipairs(SC) do
        if only and not only[sc.id] then goto continue end
        if opts.skip04 and sc.v04 then goto continue end       -- mod de référence (autotest) : pas de 0.4
        local skip
        for _, d in ipairs(sc.deps or {}) do if status[d] ~= "ok" then skip = d end end
        print(string.format("== (%s) %s", sc.id, sc.title))
        if skip then
            print(string.format("-> (%s) sauté : dépend de (%s)", sc.id, skip))
            status[sc.id] = "sauté"
        else
            local t0 = H.now
            local ok, res = xpcall(sc.fn, function(e)
                if Harness.isFailure(e) then return e end
                return debug.traceback(tostring(e), 2)
            end)
            if ok then
                status[sc.id] = "ok"
                print(string.format("-> (%s) OK en %.0f s simulées : %s", sc.id, (H.now - t0) / 1000, res or ""))
            else
                status[sc.id] = "échec"
                failed = failed + 1
                if Harness.isFailure(res) then
                    print(string.format("ÉCHEC (%s) à %.1f s : %s", sc.id, H.now / 1000, res.msg))
                else
                    print(string.format("ÉCHEC (%s) : erreur du banc : %s", sc.id, tostring(res)))
                end
                print(H:context())
                if not opts.keepGoing then return false end
            end
        end
        ::continue::
    end
    -- vérifications de toute la partie
    print("== bilan")
    local fin = {}
    for _, v in ipairs(H.violations) do table.insert(fin, string.format("appel interdit chez %s : %s", v.proc, v.msg)) end
    for _, v in ipairs(H.speedViolations) do table.insert(fin, string.format("anti-triche de vitesse : %s à %.1f cases/s", v.user, v.v)) end
    if H.net.rateDropped > 0 then table.insert(fin, H.net.rateDropped .. " commande(s) jetée(s) : plus de 300 par seconde") end
    -- chaque arrivée (reconnexions comprises) : « hello » reçu par le serveur et « snap » en retour (essai réel du
    -- 05/12/2026 : un « hello » pas envoyé parce que l'état des dragons arrivait pendant « Cliquez pour commencer »)
    for _, c in ipairs(H.clients) do
        local from, to = c.startAt or 0, c.disconnectedAt or H.now
        if to - from >= 1500 then
            local function inside(e) return e.t >= from and e.t <= to end
            local hello = H.net:find({ dir = "C>S", from = c.name, cmd = "hello", module = NET, delivered = true, where = inside })
            local snap = H.net:find({ dir = "S>C", to = c.name, cmd = "snap", delivered = true, where = inside })
            if #hello == 0 or #snap == 0 then
                table.insert(fin, string.format("%s, arrivé à %.1f s : « hello » reçu par le serveur %d fois, « snap » reçu %d fois",
                    c.name, from / 1000, #hello, #snap))
            end
        end
    end
    for _, f in ipairs(fin) do print("ÉCHEC : " .. f) end
    local unknown = {}
    for _, p in ipairs(H.procs) do
        for k in pairs(p.unknownGlobals) do
            if rawget(p.env, k) == nil then unknown[k .. " (" .. p.name .. ")"] = true end
        end
    end
    local ul = {}
    for k in pairs(unknown) do table.insert(ul, k) end
    table.sort(ul)
    if #ul > 0 then say("globales lues mais absentes : %s", table.concat(ul, ", ")) end
    say("commandes : %s", #H.net.log > 0 and H.net:summary() or "aucune")
    say("%.0f s simulées", H.now / 1000)
    if failed > 0 or #fin > 0 then
        local l = {}
        for _, sc in ipairs(SC) do if status[sc.id] then table.insert(l, sc.id .. " " .. status[sc.id]) end end
        print("ÉCHEC : " .. table.concat(l, ", "))
        return false
    end
    print("OK")
    return true
end
