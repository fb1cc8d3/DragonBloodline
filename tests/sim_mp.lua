-- Banc d'essai MULTIJOUEUR hors jeu du mod Dragon Bloodline (plan : docs/multijoueur.md, § 8).
--
-- Un serveur et trois clients (A dragonnier, B sans le trait, C témoin), chacun dans son propre environnement
-- Lua, reliés par un faux réseau qui suit les règles du jeu (docs/recherche/05, 06, 07 ; voir tests/mp/LISEZMOI.md).
--
-- Usage :
--   lua tests/sim_mp.lua mod/Contents/mods/DragonBloodline/42/media/lua [options]
--   lua tests/sim_mp.lua --selftest            autotest du banc avec son petit mod (tests/mp/selftest_mod)
-- Options :
--   --real            données 3D / 2D générées du mod au lieu de tests/fixtures/
--   --seed N          graine du hasard (défaut 1) ; --latency MS (défaut 40) ; --jitter MS (défaut 40)
--   --no-shuffle      paquets d'un même tic dans l'ordre d'arrivée
--   --keep-going      continue après un scénario raté (les scénarios qui en dépendent sont sautés)
--   --only a,b,c      seulement ces scénarios (et ceux dont ils dépendent)
--   --verbose         affiche le journal de chaque processus
--   --game 42.22      version du jeu simulée (défaut 42.23 : setNoClip à un argument, refusé sans le rôle ; 42.22 :
--                     la forme forcée setNoClip(v, true) existe encore) ; le mod de référence de l'autotest est en 42.22
local HERE = (arg[0] or ""):match("^(.*)[/\\]") or "."
package.path = HERE .. "/mp/?.lua;" .. package.path

local opts = { seed = 1, here = HERE }
local i = 1
while i <= #arg do
    local a = arg[i]
    if a == "--selftest" then opts.selftest = true
    elseif a == "--real" then opts.real = true
    elseif a == "--verbose" then opts.verbose = true
    elseif a == "--keep-going" then opts.keepGoing = true
    elseif a == "--no-shuffle" then opts.shuffle = false
    elseif a == "--seed" then i = i + 1; opts.seed = tonumber(arg[i])
    elseif a == "--latency" then i = i + 1; opts.latency = tonumber(arg[i])
    elseif a == "--jitter" then i = i + 1; opts.jitter = tonumber(arg[i])
    elseif a == "--only" then i = i + 1; opts.only = arg[i]
    elseif a == "--game" then
        i = i + 1; opts.game = tonumber(tostring(arg[i]):match("^42%.(%d+)$"))
        if not opts.game then io.stderr:write("--game : 42.22 ou 42.23\n"); os.exit(2) end
    elseif a:sub(1, 2) == "--" then io.stderr:write("option inconnue : " .. a .. "\n"); os.exit(2)
    else opts.root = a end
    i = i + 1
end

local Harness = require("harness")

local function report(err)
    if Harness.isFailure(err) then
        print("ÉCHEC : " .. err.msg)
        if err.ctx then print(err.ctx) end
    else
        print("ERREUR DU BANC : " .. tostring(err))
    end
end

local function trap(e)
    if Harness.isFailure(e) then return e end
    return debug.traceback(tostring(e), 2)
end

-- Autotest en trois parties : 1) le faux réseau et les règles simulées (petit mod tests/mp/selftest_mod) ;
-- 2) tous les scénarios sur le mod de référence (tests/mp/reference_mod) : ils doivent passer ;
-- 3) les mutations de ce mod (tests/mp/mutations.lua) : chacune doit faire échouer son scénario.
if opts.selftest then
    print("== autotest 1/3 : faux réseau et règles du jeu simulées (tests/mp/selftest_mod)")
    local ok, err = xpcall(require("selftest"), trap, opts)
    if not ok then report(err); os.exit(1) end
    print("== autotest 2/3 : scénarios sur le mod de référence (tests/mp/reference_mod)")
    local ref = HERE .. "/mp/reference_mod/media/lua"
    local o2 = { root = ref, here = HERE, seed = opts.seed, latency = opts.latency, jitter = opts.jitter, shuffle = opts.shuffle,
                 skip04 = true, game = 22 }
    local ok2, res2 = xpcall(require("scenarios"), trap, o2)
    if not ok2 then report(res2); os.exit(1) end
    if not res2 then print("ÉCHEC : le mod de référence ne passe pas les scénarios (banc ou mod de référence à corriger)"); os.exit(1) end
    print("== autotest 3/3 : mutations du mod de référence (chacune doit être attrapée)")
    local realPrint = print
    local missed = 0
    for _, m in ipairs(require("mutations")) do
        local name, only, seed, files = m[1], m[2], m[3], m[4]
        local lines = {}
        print = function(...) local t = {}; for i = 1, select("#", ...) do t[i] = tostring((select(i, ...))) end; table.insert(lines, table.concat(t, " ")) end
        local o3 = { root = ref, here = HERE, seed = seed, only = only, patches = files, skip04 = true, game = 22 }
        local ok3, res3 = xpcall(require("scenarios"), trap, o3)
        print = realPrint
        local why
        for _, l in ipairs(lines) do if l:match("^ÉCHEC %(") then why = l; break end end
        local failedId = why and why:match("^ÉCHEC %(([%w]+)%)")
        if ok3 and res3 then
            missed = missed + 1
            print(string.format("   PAS ATTRAPÉE : %s (scénario %s)", name, only))
        elseif ok3 and failedId ~= only then
            missed = missed + 1
            print(string.format("   ATTRAPÉE PAR UN AUTRE SCÉNARIO (%s au lieu de %s) : %s", tostring(failedId), only, name))
        elseif not ok3 then
            print(string.format("   ERREUR : %s : %s", name, Harness.isFailure(res3) and res3.msg or tostring(res3)))
            missed = missed + 1
        else
            print(string.format("   attrapée : %-52s → %s", name, (why or "?"):gsub("^ÉCHEC ", ""):sub(1, 110)))
        end
    end
    if missed > 0 then print("ÉCHEC : " .. missed .. " mutation(s) pas attrapée(s)"); os.exit(1) end
    print("OK")
    os.exit(0)
end

if not opts.root then
    io.stderr:write("usage : lua tests/sim_mp.lua <dossier media/lua du mod> [options] | --selftest\n")
    os.exit(2)
end
opts.root = opts.root:gsub("/+$", "")
local ok, res = xpcall(require("scenarios"), function(e)
    if Harness.isFailure(e) then return e end
    return debug.traceback(tostring(e), 2)
end, opts)
if not ok then report(res); os.exit(1) end
os.exit(res and 0 or 1)
