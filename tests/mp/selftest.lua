-- Autotest du banc multijoueur : vérifie le faux réseau et les règles du jeu simulées avec un petit mod à
-- nous (tests/mp/selftest_mod), sans le mod Dragon Bloodline. Lancé par « lua tests/sim_mp.lua --selftest ».
local Strict = require("strict")
local U = require("util")
local Harness = require("harness")
local Stubs = require("pz_stubs")

local T = {}

return function(opts)
    local H = Harness.new({ seed = opts.seed, verbose = opts.verbose, modRoot = opts.here .. "/mp/selftest_mod/media/lua",
                            sandbox = {}, game = 22 })
    local n = 0
    local function ok(cond, msg, extra)
        if not cond then
            H:fail("autotest : " .. msg .. (extra and (" (" .. extra .. ")") or ""))
        end
        n = n + 1
        print("   ok  " .. msg)
    end
    local function section(s) print("-- " .. s) end

    section("chargement et serveur vide")
    local S = H:startServer()
    H:run(1)
    ok(S.env.ST.ticks == 0, "serveur vide en pause : pas d'OnTick (PauseEmpty, R1 §1.4)")
    local A = H:connect("A", { id = 3, user = "joueurA", x = 100.5, y = 100.5, z = 0, trait = true, coopHost = true })
    local B = H:connect("B", { id = 7, user = "joueurB", x = 104.5, y = 100.5, z = 0 })
    local C = H:connect("C", { id = 12, user = "joueurC", x = 100.5, y = 106.5, z = 0 })
    ok(#S.env.ST.got == 0, "hello pas encore reçu au moment de l'envoi")
    ok(S.env.ST.sharedLoaded == 1 and S.env.ST.serverLoaded == true and S.env.ST.clientLoaded == nil,
        "serveur : shared/ et server/ exécutés, pas client/")
    for _, c in ipairs({ A, B, C }) do
        ok(c.env.ST.sharedLoaded == 1 and c.env.ST.clientLoaded == true and c.env.ST.serverLoaded == nil,
            c.name .. " : shared/ et client/ exécutés, server/ sorti tout de suite")
        ok(c.env.ST.hasNext == false and c.env.ST.hasRandom == false, c.name .. " : ni next ni math.random (Kahlua)")
    end
    ok(S.env.ST ~= A.env.ST and A.env.ST ~= B.env.ST, "une table de globales par processus")
    ok(A.env.isCoopHost() and not B.env.isCoopHost() and not S.env.isCoopHost() and not A.env.isServer()
        and A.env.isClient() and S.env.isServer() and not S.env.isClient(), "isClient / isServer / isCoopHost")
    ok(S.env.getSpecificPlayer(0) == nil and A.env.getSpecificPlayer(0) == A.localPlayer, "getSpecificPlayer(0)")

    section("« Cliquez pour commencer »")
    H:run(0.4)
    for _, c in ipairs({ A, B, C }) do ok(c.env.ST.cticks == 0, c.name .. " : pas d'OnTick avant le clic (0,5 s)") end
    H:run(0.15)
    for _, c in ipairs({ A, B, C }) do ok(c.env.ST.cticks > 0, c.name .. " : OnTick après le clic") end

    section("commandes client → serveur")
    H:run(0.35)
    ok(S.env.ST.count("hello") == 3 and S.env.ST.count("empty") == 3, "hello et empty reçus des trois clients")
    ok(S.env.ST.count("early") == 0 and #H.net:find({ cmd = "early", where = function(e)
        return e.status == H.net.LOST_AT_CREATE end }) == 3, "commande envoyée pendant OnCreatePlayer : perdue (vrai jeu)")
    for _, g in ipairs(S.env.ST.got) do
        if g.cmd == "empty" then ok(g.args == nil, "table vide → nil (" .. g.who .. ")") end
        if g.cmd == "hello" and g.who == "joueurA" then
            ok(g.args.f == nil and g.args[true] == nil, "fonction et clé booléenne retirées")
            ok(type(g.args.nested.e) == "table" and g.args.nested.a == 1 and g.args.list[2] == 20 and g.args.v == "1",
                "tables imbriquées, listes et valeurs copiées")
        end
    end
    for _, e in ipairs(H.net:find({ cmd = "hello" })) do
        ok(e.status == "livré" and e.at > e.t and e.at % 100 == 0, "hello de " .. e.from .. " livré au tic serveur suivant",
            string.format("envoyé %.1f, livré %s", e.t, tostring(e.at)))
    end
    H:run(0.35)
    for _, c in ipairs({ A, B, C }) do
        local w
        for _, g in ipairs(c.env.ST.got) do if g.cmd == "welcome" then w = g end end
        ok(c.env.ST.count("welcome") == 1 and w.args.id == c.spec.id and w.args.echo.list[3] == 30,
            c.name .. " : réponse au seul expéditeur (sendServerCommand(joueur, …))")
        ok(c.env.ST.count("joined") == 3, c.name .. " : diffusion à tous, expéditeur compris")
    end
    local mine = { x = 1 }
    A.env.sendClientCommand(A.localPlayer, "SelfTest", "mutate", mine)
    H:run(0.3)
    local srvCopy
    for _, g in ipairs(S.env.ST.got) do if g.cmd == "mutate" then srvCopy = g.args end end
    ok(srvCopy and srvCopy.mutated == true and mine.mutated == nil, "aucune table partagée entre processus")
    local logN = #H.net.log
    A.env.sendServerCommand("SelfTest", "nope", { a = 1 })
    ok(#H.net.log == logN and A.stats.scOnClient == 1, "sendServerCommand sur un client : sans effet")
    local okc, errc = pcall(S.env.sendClientCommand, "SelfTest", "x", { a = 1 })
    ok(not okc and tostring(errc):find("can't call", 1, true), "sendClientCommand à 3 arguments sur le serveur : erreur")
    local before = #S.env.ST.got
    S.env.sendClientCommand(S.players[3], "SelfTest", "direct", { a = 1 })
    ok(#S.env.ST.got == before + 1, "sendClientCommand à 4 arguments sur le serveur : OnClientCommand tout de suite")
    A.env.sendClientCommand(A.players[7], "SelfTest", "x", { a = 1 })
    ok(A.stats.ccNotLocal == 1, "sendClientCommand avec un joueur non local : rien")
    for i = 1, 30 do A.env.sendClientCommand(A.localPlayer, "SelfTest", "seq", { n = i }) end
    H:run(0.5)
    local order = {}
    for _, g in ipairs(S.env.ST.got) do if g.cmd == "seq" then table.insert(order, g.args.n) end end
    local sorted = true
    for i = 2, #order do if order[i] < order[i - 1] then sorted = false end end
    ok(#order == 30 and not sorted, "30 messages arrivés, dans le désordre (fiable non ordonné)")
    H:run(1.1)
    for i = 1, 350 do A.env.sendClientCommand(A.localPlayer, "SelfTest", "burst", { n = i }) end
    H:run(0.5)
    ok(S.env.ST.count("burst") == 300 and A.rateDropped == 50, "350 commandes en une seconde : 300 passent, 50 jetées")
    H:run(1.1)                         -- fin de la fenêtre d'une seconde

    section("feux, objets, blessures")
    local sqA = A.cell:getGridSquare(110, 100, 0)
    A.env.IsoFireManager.StartFire(A.cell, sqA, true, 100)
    A.env.IsoFireManager.StartFire(A.cell, sqA, true, 100, 500)
    local warned = false
    for _, l in ipairs(A.logLines) do if l:find("called on Client", 1, true) then warned = true end end
    ok(#sqA._objs == 0 and A.stats.clientStartFire == 2 and warned, "StartFire sur un client : rien (avertissement à 5 arguments)")
    A.env.sendClientCommand(A.localPlayer, "SelfTest", "fire", { x = 110, y = 100 })
    H:run(0.5)
    local function fireOn(p, x, y)
        local sq = p.cell:getGridSquare(x, y, 0)
        for _, o in ipairs(sq._objs) do if Strict.instanceof(o, "IsoFire") then return o end end
        return nil
    end
    ok(fireOn(S, 110, 100) and S.cell:getGridSquare(110, 100, 0):has("burning"), "feu allumé par le serveur")
    for _, c in ipairs({ A, B, C }) do
        local f = fireOn(c, 110, 100)
        ok(f and f._replicated and c.cell:getGridSquare(110, 100, 0):has("burning"), "feu du serveur visible chez " .. c.name)
    end
    local sqB = B.cell:getGridSquare(112, 100, 0)
    local fB = B.env.IsoFire.new(B.cell, sqB)
    sqB:AddTileObject(fB)
    ok(fireOn(B, 112, 100) and not fireOn(A, 112, 100) and not fireOn(S, 112, 100) and B.stats.localFires == 1,
        "AddTileObject sur un client : l'objet n'existe que chez lui")
    B.localPlayer:getBodyDamage():getBodyPart(B.env.BodyPartType.Head):AddDamage(20)
    ok(#Stubs.wounds(B.localPlayer) == 1, "blessure posée sur le client B")
    H:run(2.2)
    ok(#Stubs.wounds(B.localPlayer) == 0, "blessure du client effacée par la synchro du serveur (2 s)")
    B.env.sendClientCommand(B.localPlayer, "SelfTest", "hurt", {})
    H:run(0.5)
    ok(table.concat(Stubs.wounds(B.localPlayer), ",") == "Hand_L:cut", "blessure du serveur + sendDamage reçue",
        table.concat(Stubs.wounds(B.localPlayer), ","))
    H:run(3)
    ok(table.concat(Stubs.wounds(B.localPlayer), ",") == "Hand_L:cut", "blessure du serveur toujours là après 3 s")

    section("zombies")
    local zt = H.world:addZombie(105.5, 105.5, 0, "C")
    local zA, zB, zC, zS = A.zombieById[zt.id], B.zombieById[zt.id], C.zombieById[zt.id], S.zombieById[zt.id]
    ok(zB:isRemoteZombie() and zA:isRemoteZombie() and not zC:isRemoteZombie(), "isRemoteZombie : vrai sauf chez le propriétaire")
    zB:SetOnFire()
    ok(zB:isOnFire(), "SetOnFire chez un non-propriétaire : en feu tout de suite")
    H:run(0.7)
    ok(not zB:isOnFire(), "… puis éteint par le paquet suivant du propriétaire")
    zC:SetOnFire()
    H:run(0.7)
    ok(zC:isOnFire() and zS:isOnFire() and zA:isOnFire() and zB:isOnFire(), "SetOnFire chez le propriétaire : diffusé")
    H:run(3)
    ok(zC:isOnFire() and zB:isOnFire(), "… et reste en feu")

    section("sons")
    local function count(p, name, how)
        local k = 0
        for _, s in ipairs(p.sounds) do if s.name == name and (not how or s.how == how) then k = k + 1 end end
        return k
    end
    local em = A.env.getWorld():getFreeEmitter(100, 100, 0)
    em:playSound("ST_Snd")
    ok(count(A, "ST_Snd", "local") == 1, "playSound joué chez l'émetteur")
    H:run(0.5)
    ok(count(B, "ST_Snd", "relayé") == 1 and count(C, "ST_Snd", "relayé") == 1, "playSound relayé aux clients proches")
    em:playSoundImpl("ST_Snd2", false, nil)
    H:run(0.5)
    ok(count(A, "ST_Snd2") == 1 and count(B, "ST_Snd2") == 0 and count(C, "ST_Snd2") == 0, "playSoundImpl : local seulement")
    ok(S.env.getWorld():getFreeEmitter(100, 100, 0):playSound("ST_Snd4") == 0 and S.stats.serverSounds == 1,
        "playSound sur le serveur : 0, sans son")
    H:teleport(C, 400.5, 400.5, 0)
    em:playSound("ST_Snd3")
    H:run(0.5)
    ok(count(B, "ST_Snd3") == 1 and count(C, "ST_Snd3") == 0, "pas de relais à plus de 70 cases")
    H:teleport(C, 100.5, 106.5, 0)
    H:run(0.6)

    section("joueur en l'air vu par les autres")
    A.env.ST.fly = { x = 100.5, y = 100.5, z = 5.5 }
    C.env.ST.watch = { id = 3, x = 100.5, y = 100.5, z = 5.5 }
    C.env.ST.makeSquares, C.env.ST.pinRemote = true, true
    H:run(1.5)
    ok(A.localPlayer._z == 5.5, "A tenu à z = 5,5 chez lui")
    ok(S.players[3]._realz == 5 and S.players[3]._z == 5, "serveur : z arrondi à l'étage (5)")
    ok(B.players[3]._inWorld == false and B.players[3]._removals >= 1, "B (sans case à l'étage 5) : A retiré du monde")
    ok(C.players[3]._inWorld == true and C.players[3]._z == 5.5, "C (cases créées, copie épinglée) : A visible à 5,5",
        string.format("dans le monde %s, z %.2f", tostring(C.players[3]._inWorld), C.players[3]._z))
    ok(C.cell:getGridSquare(100, 100, 5) and not B.cell:getGridSquare(100, 100, 5) and not S.cell:getGridSquare(100, 100, 5),
        "case créée chez C seulement")
    A.env.ST.fly = { x = 100.5, y = 100.5, z = 0 }
    C.env.ST.watch = nil
    H:run(1.0)
    ok(B.players[3]._inWorld == true and B.players[3]._readds >= 1 and S.players[3]._z == 0, "A revenu au sol : de nouveau visible chez B")
    A.localPlayer:reportEvent("EventSitOnGround")
    H:run(0.5)
    ok(B.players[3]._sit and C.players[3]._sit, "état assis synchronisé")
    A.env.ST.fly = { x = 103.5, y = 100.5, z = 0 }
    H:run(1.0)
    ok(math.abs(B.players[3]._x - 100.5) < 0.01 and S.players[3]._x == 103.5, "joueur assis : pas déplacé chez les autres",
        string.format("x chez B %.2f", B.players[3]._x))
    A.localPlayer:setVariable("forceGetUp", true)
    H:run(1.0)
    ok(not B.players[3]._sit and math.abs(B.players[3]._x - 103.5) < 0.01, "relevé : la copie rejoint la position")
    A.env.ST.fly = nil
    A.localPlayer:setVariable("ST_Var", true)
    A.env.addVariableToSyncList("ST_Sync")
    A.localPlayer:setVariable("ST_Sync", true)
    H:run(0.6)
    ok(B.players[3]._vars.ST_Var == nil, "variable d'animation ordinaire : pas synchronisée")
    local v = B.players[3]._vars.ST_Sync
    ok((v == true or v == "true") and S.players[3]._vars.ST_Sync == true, "variable de addVariableToSyncList : synchronisée",
        tostring(v))
    A.localPlayer:clearVariable("ST_Sync")
    H:run(0.5)
    ok(B.players[3]._vars.ST_Sync ~= nil, "clearVariable : pas synchronisé")

    section("noclip, stubs, anti-triche, chute sur le serveur")
    A.localPlayer:setNoClip(true)
    ok(A.localPlayer._noclip == false, "setNoClip non forcé sans le rôle : refusé")
    A.localPlayer:setNoClip(true, true)
    ok(A.localPlayer._noclip == true, "setNoClip(true, true) : accepté")
    H:serverResetsNoclip(A)
    H:run(0.3)
    ok(A.localPlayer._noclip == false, "le serveur peut couper le noclip")
    Strict.quiet = true
    local okm, errm = pcall(function() return A.localPlayer:thisMethodDoesNotExist() end)
    ok(not okm and tostring(errm):find("IsoPlayer:thisMethodDoesNotExist", 1, true), "méthode absente : erreur avec son nom", tostring(errm))
    local okw, errw = pcall(function() A.localPlayer.foo = 1 end)
    ok(not okw and tostring(errw):find("IsoPlayer.foo", 1, true), "écriture d'un champ sur un objet du jeu : erreur")
    local oke, erre = pcall(function() return A.env.Events.OnFooBar end)
    ok(not oke and tostring(erre):find("OnFooBar", 1, true), "événement inconnu : erreur")
    Strict.quiet = false
    H.missSeen, H.writeSeen = #Strict.missing, #Strict.writes
    S.players[7]._speedGraceUntil = 0
    B.env.ST.fly = { x = 164.5, y = 100.5, z = 0 }
    H:run(1.6)
    local sv = false
    for _, e in ipairs(H.speedViolations) do if e.user == "joueurB" then sv = true end end
    ok(sv, "saut de 60 cases : anti-triche de vitesse déclenché (20 cases/s)")
    H:teleport(B, 104.5, 100.5, 0)
    B.env.ST.fly = nil
    H.speedViolations = {}
    H:teleport(A, 122.5, 108.5, 0)
    A.env.ST.fly = { x = 122.5, y = 108.5, z = 2.5 }
    S.env.ST.resetFall = false
    H:run(7)
    local fd = false
    for _, e in ipairs(H.fallDamage) do if e.user == "joueurA" then fd = true end end
    ok(fd and S.players[3]._maxFallSpeed > 3, "case d'air à côté d'un bâtiment : la copie du serveur tombe et se blesse (R2 §3)")
    S.env.ST.resetFall = true
    H:run(0.15)                        -- le premier OnTick remet la vitesse accumulée à zéro
    H.fallDamage = {}
    S.players[3]._maxFallSpeed = 0
    H:run(7)
    ok(#H.fallDamage == 0 and S.players[3]._maxFallSpeed < 1, "chute remise à zéro à chaque OnTick du serveur : pas de dégâts",
        string.format("%d chutes, vitesse max %.2f", #H.fallDamage, S.players[3]._maxFallSpeed))
    A.env.ST.fly = nil
    H:teleport(A, 100.5, 100.5, 0)
    H:run(0.5)

    section("compétence du mod et XP (0.4, recherche 09 § A)")
    local pk = S.env.Perks.FromString("DBL_DragonHandling")
    ok(pk ~= S.env.Perks.MAX and A.env.Perks.FromString("Inconnue") == A.env.Perks.MAX, "Perks.FromString : compétence du mod, sinon Perks.MAX")
    local spA = S.players[3]
    local xp0 = spA._xp
    S.env.addXp(spA, pk, 3)
    ok(math.abs(spA._xp - xp0 - 3 * 1.33) < 1e-9, "addXp sur le serveur : × 1,33 avec un bonus de départ de 2")
    local xpB = S.players[7]._xp
    S.env.addXp(S.players[7], pk, 4)
    ok(math.abs(S.players[7]._xp - xpB - 1) < 1e-9, "sans bonus de départ : × 0,25")
    local lpA = A.localPlayer
    local before = lpA._xp
    A.env.addXp(lpA, A.env.Perks.FromString("DBL_DragonHandling"), 100)
    ok(lpA._xp == before and A.stats.clientAddXp == 1, "addXp chez un joueur en multijoueur : rien")
    H:run(1.2)
    ok(math.abs(lpA._xp - spA._xp) < 1e-9, "l'XP du serveur arrive chez le joueur en moins de 1,2 s (PlayerXpPacket)")
    lpA:getXp():AddXP(A.env.Perks.FromString("DBL_DragonHandling"), 500)
    ok(lpA._xp > spA._xp, "AddXP sur le joueur local : posée chez lui…")
    H:run(1.2)
    ok(math.abs(lpA._xp - spA._xp) < 1e-9, "… puis effacée par la synchro du serveur")
    spA._xp = Stubs.PERK_TOTAL[4]
    H:run(1.2)
    ok(lpA:getPerkLevel(A.env.Perks.FromString("DBL_DragonHandling")) == 4 and lpA:getXp():getPerkBoost(A.env.Perks.FromString("DBL_DragonHandling")) == 2,
        "getPerkLevel (paliers × 1,5) et getPerkBoost chez le joueur")

    section("ModData, déconnexion, outils")
    A.env.ModData.getOrCreate("STmd").v = 5
    A.env.ModData.transmit("STmd")
    S.modData.STsrv = { w = 1 }
    B.env.ModData.request("STsrv")
    H:run(0.5)
    ok(S.env.ST.mdGot and S.env.ST.mdGot.v == 5 and S.modData.STmd == nil, "ModData.transmit : reçu, rien rangé sans ModData.add")
    ok(B.env.ST.mdGot and B.env.ST.mdGot.w == 1, "ModData.request : réponse au demandeur")
    H:disconnect(C)
    H:run(0.5)
    ok(S.env.getOnlinePlayers():size() == 2 and A.env.getPlayerByOnlineID(12) == nil and S.env.getPlayerByOnlineID(12) == nil,
        "déconnexion : plus en ligne, plus de copie")
    ok(#U.kahluaSyntax("local a = 1 // 2\nlocal b = a & 1") == 2, "contrôle de syntaxe Kahlua : // et & repérés")
    ok(#U.kahluaSyntax('local s = "a // b" -- x // y\nlocal t = (1 ~= 2) and #s >= 1') == 0, "… mais pas dans les chaînes et commentaires")
    local cyc = {}
    cyc.self = cyc
    ok(not pcall(U.netCopy, cyc), "table cyclique dans un message : erreur")
    H:health()
    print(string.format("autotest : %d vérifications ; commandes : %s", n, H.net:summary()))
    return true
end
