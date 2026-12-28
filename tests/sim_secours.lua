-- Banc d'essai hors jeu de la copie de secours du dragon (0.10.25, DBL_Backup.lua) : ce qui revient après un serveur
-- tué. Deux parties de suite sur le faux serveur du banc multijoueur (tests/mp) : la première est coupée sans arrêt
-- normal ; la seconde reprend les données du personnage (players.db, écrit toutes les 3 minutes par le jeu) et des
-- données de la partie perdues, plus vieilles, ou à jour (global_mod_data.bin, écrit à l'arrêt normal seulement ;
-- mesuré le 2026-12-27 avec un vrai serveur tué).
--
-- Usage : lua tests/sim_secours.lua mod/Contents/mods/DragonBloodline/42/media/lua [--mutations] [--verbose]
local HERE = (arg[0] or ""):match("^(.*)[/\\]") or "."
package.path = HERE .. "/mp/?.lua;" .. package.path
local Harness = require("harness")
local U = require("util")

local ROOT, MUT, VERB
for _, a in ipairs(arg) do
    if a == "--mutations" then MUT = true elseif a == "--verbose" then VERB = true else ROOT = a:gsub("/+$", "") end
end
if not ROOT then io.stderr:write("usage : lua tests/sim_secours.lua <dossier media/lua du mod> [--mutations]\n"); os.exit(2) end

local overrides = {}
for _, f in ipairs({ "DBL_ModelData", "DBL_SpriteData" }) do
    overrides["shared/DragonBloodline/" .. f .. ".lua"] = HERE .. "/fixtures/" .. f .. ".lua"
    for _, s in ipairs({ "massif", "elance", "belier" }) do
        overrides["shared/DragonBloodline/" .. f .. "_" .. s .. ".lua"] = HERE .. "/fixtures/sans_forme.lua"
    end
end

-- Une partie : world = données de la partie retrouvées (nil : perdues), md = données du personnage de A, hours = heure
-- du monde au démarrage, die = option « Le dragon peut mourir ».
local function game(patches, o)
    local H = Harness.new({ seed = o.seed or 1, verbose = VERB, modRoot = ROOT, overrides = overrides, patches = patches,
        sandbox = { DragonBloodline = { WildDragons = 0, PassHours = 4, AttackChance = 0, AttackDamage = 1.0, RidersAreSafe = true,
            FlightSpeed = 1.0, BreathBurns = true, GroundFires = true, Progression = true, SkillXP = 1.0, BreathCharges = 3,
            BreathRechargeMinutes = 20, BreathMaxZombies = 6, Robes = true, HungerRate = 1, DragonDamage = 1, BondRate = 1.0,
            Mood = true, DragonCanDie = o.die == true, FeedOthers = false } } })
    H.worldHours0 = o.hours or 100
    local S = H:startServer()
    if o.world then S.modData.DragonBloodline = U.deepcopy(o.world) end
    local G = { H = H, S = S }
    function G.join(md)
        G.A = H:connect("A", { id = o.id or 3, user = "bob", x = 100.5, y = 100.5, z = 0, trait = true, md = md })
        return G.A
    end
    function G.dragon(who)
        for _, d in pairs((S.modData.DragonBloodline or {}).dragons or {}) do if d.owner == (who or "bob") then return d end end
    end
    function G.md() return H:serverPlayerModData(o.id or 3) end
    function G.count() local n = 0 for _ in pairs((S.modData.DragonBloodline or {}).dragons or {}) do n = n + 1 end return n end
    -- ce que le disque garde : le personnage maintenant ; la partie, seulement si elle s'arrête normalement
    function G.saved() return U.deepcopy(G.md()), U.deepcopy(S.modData.DragonBloodline) end
    if o.md ~= nil or o.join ~= false then G.join(o.md) end
    return G
end

local function near(a, b, e) return a and b and math.abs(a - b) <= (e or 1e-6) end

-- Une première partie où le dragon de bob a vécu : nommé, attaché, blessé, une robe rare.
local function lived(patches, o)
    local G = game(patches, o or {})
    G.H:run(3)
    local d = G.dragon()
    G.H:check(d ~= nil, "bob n'a pas de dragon")
    d.name, d.robe, d.homeX, d.homeY = "Braise", "N", 40.5, 60.5
    d.bond.bob, d.bond.alice = 71, 22
    d.hunger, d.health, d.stress = 0.2, 0.8, 12
    return G, d
end

local CASES = {
    { "partie jamais écrite : le dragon revient tel qu'il était", function(p)
        local G, d = lived(p)
        G.H:run(12)
        d.petAt = G.H:worldHours() - 0.25
        G.H:run(12)
        local md = G.saved()
        G.H:check(type(md.DBL_backup) == "table", "pas de copie dans le personnage")
        local h1, bond1, hunger1 = G.H:worldHours(), d.bond.bob, d.hunger
        local G2 = game(p, { md = md, hours = 100, id = 5 })      -- l'heure du monde a reculé, autre numéro en ligne
        G2.H:run(3)
        local e = G2.dragon()
        G2.H:check(e ~= nil and G2.count() == 1, "un seul dragon attendu, vu " .. G2.count())
        G2.H:check(e.name == "Braise" and e.robe == "N", "nom ou robe perdus : " .. tostring(e.name) .. ", " .. tostring(e.robe))
        G2.H:check(near(e.bond.bob, bond1, 1) and near(e.bond.alice, 22, 1e-6), "liens perdus : " .. tostring(e.bond.bob) .. ", " .. tostring(e.bond.alice))
        G2.H:check(near(e.hunger, hunger1, 0.05) and e.health >= 0.79 and e.health < 1, "faim ou santé perdues")
        G2.H:check(near(e.homeX, 40.5) and near(e.homeY, 60.5) and near(e.x, 40.5) and e.state == "away", "pas à son nid")
        local ago = G2.H:worldHours() - e.petAt
        G2.H:check(ago > 0.2 and ago < 0.45, "caresse comptée à " .. ago .. " h (attendu 0,25 à 0,4)")
        G2.H:check(e.seenAt <= G2.H:worldHours() and e.needsAt <= G2.H:worldHours() + 1e-6, "horloges dans le futur")
        G2.H:check(h1 > 100, "l'heure n'avance pas")
    end },
    { "partie plus vieille : le dragon rattrape la copie, sans double", function(p)
        local G, d = lived(p)
        G.H:run(12)
        local md0, world0 = G.saved()                    -- arrêt normal
        G.H:run(20)
        d.bond.bob, d.name = 88, "Tison"
        G.H:run(12)
        local md = G.saved()                             -- tué : la partie en reste à world0
        G.H:check(md.DBL_backup.n > md0.DBL_backup.n, "le numéro des copies n'avance pas")
        world0.dragons["d" .. d.id].state = "landed"
        local G2 = game(p, { md = md, world = world0 })
        G2.H:run(3)
        local e = G2.dragon()
        G2.H:check(G2.count() == 1 and e.id == d.id, "un seul dragon attendu, vu " .. G2.count())
        G2.H:check(e.name == "Tison" and near(e.bond.bob, 88, 1), "copie plus récente pas reprise : " .. tostring(e.name) .. ", " .. tostring(e.bond.bob))
        G2.H:check(e.robe == "N" and e.state == "away", "robe ou place : " .. tostring(e.robe) .. ", " .. tostring(e.state))
        -- et la suite : les copies repartent au-dessus de celle reprise
        G2.H:run(12)
        G2.H:check(G2.md().DBL_backup.n > md.DBL_backup.n, "numéro des copies reparti en arrière")
    end },
    { "arrêt normal : la partie garde le dernier mot", function(p)
        local G, d = lived(p)
        G.H:run(12)
        d.name, d.bond.bob = "Cendre", 55                -- changé après la dernière copie, juste avant l'arrêt
        local md, world = G.saved()
        G.H:check(md.DBL_backup.d.name ~= "Cendre", "cas pas atteint : la copie a déjà le nouveau nom")
        world.dragons["d" .. d.id].state = "landed"
        local G2 = game(p, { md = md, world = world })
        G2.H:run(3)
        local e = G2.dragon()
        G2.H:check(e.name == "Cendre" and near(e.bond.bob, 55, 1), "la copie a écrasé la partie : " .. tostring(e.name))
        G2.H:check(e.state ~= "away", "dragon posé renvoyé au nid sans raison")
    end },
    { "copie vieille renvoyée par le jeu du joueur (transmitModData)", function(p)
        local G, d = lived(p)
        G.H:run(12)
        local md, world = G.saved()
        local G2 = game(p, { md = md, world = world })
        G2.H:run(3)
        local e = G2.dragon()
        e.name = "Suie"
        G2.H:run(12)
        G2.H:check(G2.md().DBL_backup.d.name == "Suie", "copie pas tenue à jour")
        G2.A.localPlayer:transmitModData()
        G2.H:run(1)
        G2.H:check(G2.md().DBL_backup.d.name ~= "Suie", "cas pas atteint : la copie du serveur n'a pas été remplacée")
        G2.H:check(G2.dragon().name == "Suie", "le dragon a repris une vieille copie en cours de partie")
        G2.H:run(12)
        G2.H:check(G2.md().DBL_backup.d.name == "Suie", "copie pas refaite après l'envoi du joueur")
    end },
    { "copie trafiquée par un jeu modifié : lue au démarrage seulement, valeurs bornées", function(p)
        local G = lived(p)
        G.H:run(12)
        local md, world = G.saved()
        local bad = U.deepcopy(md)
        bad.DBL_backup = { n = 1e6, at = 0 / 0, d = { robe = "ZZZ", name = "<b>" .. string.rep("x", 500), nameId = 900.5, stamina = 50,
            charges = 1e9, hunger = -4, health = 0 / 0, stress = "a", homeX = "b", petAt = {}, fled = "oui",
            bond = { bob = 1e9, [3] = 5, alice = "x" } } }
        G.A.localPlayer._md = bad
        G.A.localPlayer:transmitModData()
        G.H:run(1)
        G.H:press(G.A, 203)                               -- un appel : le dragon ne lit pas la copie en cours de partie
        G.H:run(1)
        G.H:check(G.dragon().name == "Braise", "copie trafiquée reprise en cours de partie")
        local G2 = game(p, { md = bad })
        G2.H:run(3)
        local e = G2.dragon()
        G2.H:check(e and G2.count() == 1, "pas de dragon")
        G2.H:check(e.name == nil and e.nameId >= 1 and e.nameId <= 30 and e.nameId == math.floor(e.nameId), "nom trafiqué")
        G2.H:check(#tostring(e.robe) == 1 and e.robe ~= "Z", "robe inconnue : " .. tostring(e.robe))
        G2.H:check(e.stamina <= 1 and e.charges <= 9 and e.hunger >= 0 and e.health >= 0 and e.health <= 1 and e.stress >= 0, "valeurs hors bornes")
        G2.H:check(e.bond.bob <= 100 and e.bond.alice == nil and e.bond[3] == nil, "liens trafiqués")
        G2.H:check(type(e.homeX) == "number" and U.dist2(e.homeX, e.homeY, 100.5, 100.5) < 110, "nid absent")
        G2.H:run(12)
    end },
    { "dragon mort : sa copie ne le fait pas revenir", function(p)
        local G, d = lived(p, { die = true })
        G.H:run(12)
        local old = G.saved()                            -- la copie d'avant sa mort
        d.health = 0
        G.H:run(4)
        G.H:check(G.dragon() == nil, "cas pas atteint : le dragon n'est pas mort")
        G.H:check(G.md().DBL_backup.d == nil, "la copie d'un dragon mort reste dans le personnage")
        local _, world = G.saved()
        G.H:disconnect(G.A)
        local G2 = game(p, { md = old, world = world, die = true })     -- personnage pas réécrit depuis
        G2.H:run(3)
        local e = G2.dragon()
        G2.H:check(e ~= nil and e.name ~= "Braise", "le dragon mort est revenu")
    end },
    { "dragon mort, puis serveur tué : la partie d'avant ne le rend pas", function(p)
        local G, d = lived(p, { die = true })
        G.H:run(12)
        local md, world = G.saved()                      -- arrêt normal, Braise est vivant
        local G1 = game(p, { md = md, world = world, die = true })
        G1.H:run(3)
        G1.dragon().health = 0
        G1.H:run(1)
        local died = G1.saved()                          -- personnage écrit juste après la mort ; serveur tué
        G1.H:check(died.DBL_backup.dead == true, "cas pas atteint : la copie ne dit pas la mort")
        local G2 = game(p, { md = died, world = world, die = true })
        G2.H:run(3)
        local e = G2.dragon()
        G2.H:check(e ~= nil and G2.count() == 1, "un seul dragon attendu, vu " .. G2.count())
        G2.H:check(e.name ~= "Braise" and e.bond.bob < 40, "le dragon mort est revenu")
        G2.H:check(e.replaced == true, "le joueur ne saura pas que c'est un autre dragon")
        -- la même mort, sans aucune donnée de la partie
        local G3 = game(p, { md = died, die = true })
        G3.H:run(3)
        G3.H:check(G3.count() == 1 and G3.dragon().replaced == true, "données perdues : pas un autre dragon du Creux")
    end },
    { "dragon mort, un vêtement changé, puis serveur tué : il reste mort", function(p)
        local G, d = lived(p, { die = true })
        G.H:run(12)
        local md, world = G.saved()                      -- arrêt normal, Braise est vivant
        local G1 = game(p, { md = md, world = world, die = true })
        G1.H:run(3)
        G1.dragon().health = 0
        G1.H:run(1)
        G1.A.localPlayer:transmitModData()               -- la barre d'accès rapide du jeu : la vieille copie revient
        G1.H:run(1)
        G1.H:check(G1.md().DBL_backup.dead ~= true, "cas pas atteint : la marque de mort n'a pas été remplacée")
        G1.H:run(12)
        local died = G1.saved()
        G1.H:check(died.DBL_backup.dead == true, "la marque de mort n'est pas réécrite")
        local G2 = game(p, { md = died, world = world, die = true })
        G2.H:run(3)
        G2.H:check(G2.count() == 1 and G2.dragon().name ~= "Braise", "le dragon mort est revenu")
    end },
    { "un autre dragon après la mort, puis deux plantages : il garde sa robe", function(p)
        local G, d = lived(p, { die = true })
        G.H:run(12)
        local md, world = G.saved()                      -- arrêt normal, Braise (robe N) est vivant
        local G1 = game(p, { md = md, world = world, die = true })
        G1.H:run(3)
        G1.dragon().health = 0
        G1.H:run(4)
        G1.H:press(G1.A, 203)                            -- un appel : le dragon suivant
        G1.H:run(2)
        local e = G1.dragon()
        G1.H:check(e ~= nil and e.name ~= "Braise", "cas pas atteint : pas d'autre dragon")
        e.robe, e.name = "P", "Suie"
        G1.H:run(12)
        for crash = 1, 2 do                              -- le serveur est tué : la partie en reste à Braise
            local md1 = crash == 1 and G1.saved() or md
            local G2 = game(p, { md = md1, world = world, die = true })
            G2.H:run(3)
            local f = G2.dragon()
            G2.H:check(G2.count() == 1 and f.name == "Suie", "plantage " .. crash .. " : pas le bon dragon, " .. tostring(f.name))
            G2.H:check(f.robe == "P", "plantage " .. crash .. " : robe du dragon mort, " .. tostring(f.robe))
            G2.H:run(12)
            md = G2.saved()
        end
    end },
    { "tué pendant une fuite : elle garde sa durée", function(p)
        local G, d = lived(p)
        d.health = 0
        G.H:run(16)
        G.H:check(d.fled == true and d.fledUntil ~= nil, "cas pas atteint : pas de fuite")
        local left = d.fledUntil - G.H:worldHours()
        local md = G.saved()
        local G2 = game(p, { md = md, hours = 40 })
        G2.H:run(3)
        local e = G2.dragon()
        G2.H:check(e.fled == true and near(e.fledUntil - G2.H:worldHours(), left, 0.2), string.format("fuite de %.1f h au lieu de %.1f",
            (e.fledUntil or 0) - G2.H:worldHours(), left))
    end },
    { "à bout de forces, puis serveur vide sans pause 200 heures : 12 heures au nid, pas 212", function(p)
        for _, wait in ipairs({ 0.1, 0.5, 5 }) do
            local G, d = lived(p)
            G.H.serverOptions.PauseEmpty = false
            d.health = 0                                  -- tombé à 0 en vol : la fuite attendait qu'il soit posé
            G.H:disconnect(G.A)
            G.H.worldHours0 = G.H.worldHours0 + 200
            G.H:run(wait)
            G.H:connect("A2", { id = 4, user = "bob", x = 100.5, y = 100.5, z = 0, trait = true })
            G.H:run(3)
            local left = (d.fledUntil or 0) - G.H:worldHours()
            G.H:check(d.fled and near(left, 12, 0.1), string.format("fuite de %.1f h au lieu de 12", left))
        end
    end },
    { "parties d'avant la 0.10.25 et nouveau personnage : rien ne change", function(p)
        local G, d = lived(p)
        G.H:run(3)
        local _, world = G.saved()
        world.backups = nil
        local G2 = game(p, { world = world })            -- un personnage neuf, sans copie
        G2.H:run(3)
        G2.H:check(G2.count() == 1 and G2.dragon().name == "Braise", "dragon d'une vieille partie perdu")
        G2.H:run(12)
        G2.H:check(type(G2.md().DBL_backup) == "table" and G2.md().DBL_backup.d.name == "Braise", "pas de copie pour lui")
    end },
}

local function run(patches, quiet)
    for i, c in ipairs(CASES) do
        local ok, err = xpcall(c[2], function(e) return Harness.isFailure(e) and e.msg or debug.traceback(tostring(e), 2) end, patches)
        if not ok then
            if not quiet then print(string.format("ÉCHEC (%d) %s : %s", i, c[1], err)) end
            return false, i, err
        end
        if not quiet then print(string.format("-> (%d) OK : %s", i, c[1])) end
    end
    return true
end

local B, S = "server/DragonBloodline/DBL_Backup.lua", "server/DragonBloodline/DBL_Server.lua"
local MUTATIONS = {
    { "pas de reprise au bonjour", S, "    Backup.restore(player, account)\n", "" },
    { "pas de copie régulière", S, "    Backup.step(getTimestampMs(), players)\n", "" },
    { "reprise même si la partie est à jour", B, "if rec.n <= (n[account] or 0) then", "if rec.n < 0 then" },
    { "numéro de la partie pas avancé à la reprise", B, "    n[account] = math.floor(rec.n)\n", "" },
    { "copie relue à chaque demande", B, "if account == nil or seen[account] then", "if account == nil then" },
    { "copie écrite avant d'avoir lu celle du personnage", B, "if not seen[account] or not d", "if not d" },
    { "horloges pas décalées", B, "c[k] + dt or nil", "c[k] or nil" },
    { "robe pas reprise", B, "d.robe = c.robe end", "end" },
    { "nom pas reprise", B, "Dragon.cleanName(c.name) or nil", "nil" },
    { "nom pas vérifié", B, "Dragon.cleanName(c.name) or nil", "c.name or nil" },
    { "nombres pas bornés", B, "math.max(b[1], math.min(b[2], c[k]))", "c[k]" },
    { "liens pas bornés", B, "math.max(0, math.min(100, v))", "v" },
    { "dragon repris laissé où il était", B, "then Sim.sendHome(d) end", "then end" },
    { "copie d'un dragon mort gardée", S, "            Backup.forget(d.owner)\n", "" },
    { "mort sans numéro de plus", B, "    n[account] = (n[account] or 0) + 1\n    local player", "    local player" },
    { "mort pas reprise", B, "if old then Sim.removeDragon(old) end", "" },
    { "dragon suivant pas annoncé", B, "        st.lost[account] = true\n", "" },
    { "robe laissée si le numéro est le même", B, 'if type(c.robe) == "string" and', 'if c.id ~= d.id and type(c.robe) == "string" and' },
    { "marque de mort pas réécrite", B, "                markDead(p, account)\n", "" },
    { "fuite repoussée des heures où le serveur était vide", S, " and nowH - (d.needsAt or nowH) <= 2 / 60 then", " then" },
    { "copie au même numéro reprise", B, "if rec.n <= (n[account] or 0) then", "if rec.n < (n[account] or 0) then" },
}
if MUT then
    local missed = 0
    for _, m in ipairs(MUTATIONS) do
        local ok, i, err = run({ [m[2]] = { { m[3], m[4] } } }, true)
        if ok then missed = missed + 1 end
        print(ok and ("   PAS ATTRAPÉE : " .. m[1]) or string.format("   attrapée (%d) : %s → %s", i, m[1], tostring(err):gsub("\n.*", ""):sub(1, 120)))
    end
    print(missed == 0 and "OK" or ("ÉCHEC : " .. missed .. " mutation(s) pas attrapée(s)"))
    os.exit(missed == 0 and 0 or 1)
end
local ok = run({})
print(ok and "OK" or "ÉCHEC")
os.exit(ok and 0 or 1)
