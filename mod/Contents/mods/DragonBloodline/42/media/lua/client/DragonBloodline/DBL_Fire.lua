-- Dragon Bloodline : le souffle de feu (v0.2).
--
-- DBL.Fire.breath(d, tx, ty, tz, dur, opts) lance un souffle : il part de la gueule du dragon d, qu'il
-- suit à chaque image (DBL.Render.mouthWorld), vers un point au sol (tx, ty en cases, tz en étages).
-- Tout est simulé ici, dans Events.OnTick, en mètres dans le monde (x, y en cases, z en mètres ; un
-- étage = DBL.metersPerLevel mètres), avec le temps réel (getTimestampMs), arrêté pendant la pause.
-- DBL_Render.lua appelle DBL.Fire.draw() à la fin de son dessin (Events.OnPreUIDraw).
--
-- L'effet (rapport docs/recherche/04_feu.md, § 6), du dessous vers le dessus :
--   trace brûlée au sol, lueur au sol, fumée, lueur le long du jet, flammes du jeu (Fire_02 / Fire_03)
--   à l'impact, flammes (atlas DBL_FlameAtlas, étirées et tournées selon leur vitesse), traits de feu
--   au cœur du jet, braises (gravité, un rebond), éclair à la gueule, anneau de souffle à l'impact ;
--   des lumières du jeu le long du jet, et, en option, quelques feux au sol qui ne se propagent pas.
--
-- Points vérifiés dans le code du jeu 42.22 (projectzomboid.jar, media/) :
--   - getRenderer():setDoAdditive(true) passe au mélange (GL_ONE, GL_ONE_MINUS_SRC_ALPHA)
--     (SpriteRenderer.setDoAdditive -> AdditiveStyle), et le calque de l'interface est posé sur le monde
--     dans ce même mode (Core.EndFrameUI) : avec les textures prémultipliées de make_fire.py et une
--     opacité de sommet d'environ 0,01, la lumière des flammes S'AJOUTE à l'image du monde ; la fumée
--     (rvb sombre, alpha fort) l'assombrit. setDoAdditive(false) remet le style transparent ordinaire ;
--   - la surcharge render à 20 nombres (4 coins, 4 coordonnées de texture, couleur) prend ce style ;
--     coins dans l'ordre haut-gauche, haut-droite, bas-droite, bas-gauche, comme le dessin ordinaire
--     (TextureDraw.Create), coordonnées de texture brutes (getXStart, getXEnd, getYStart, getYEnd) ;
--     les couleurs sont ramenées entre 0 et 1 (Color.colorToABGR) ; default.frag jette l'alpha 0 ;
--   - lumières : IsoLightSource.new(x, y, z, r, v, b, rayon, vie) ajoutée à
--     getCell():getLamppostPositions() devient une lumière temporaire (LightingJNI.checkLights ->
--     addTempLight, vie en tics de 30 images/s) que le jeu éteint tout seul : la recette de l'éclair
--     d'un tir (EffectsManager.startMuzzleFlash), qui l'atténue aussi le jour ;
--   - feux au sol : un IsoFire « permanent » (IsoFire.new(cellule, case), comme le feu de camp,
--     SCampfireGlobalObject.lua) ne se propage pas et ne brûle pas la case (IsoFire.update s'arrête
--     avant updateFromTimer) ; il ne s'éteint jamais seul : on le retire après quelques secondes
--     (transmitRemoveItemFromSquare + unset(IsoFlagType.burning)), et à chaque sauvegarde
--     (Events.OnSave, déclenché avant l'écriture du monde : GameWindow.save) ;
--   - un personnage en feu peut allumer un vrai feu sous lui (IsoGameCharacter.SpreadFire, si l'option
--     « le feu se propage » est active) : setFireSpreadProbability(0) l'en empêche ;
--   - un zombie qui marche dans un de ces feux prend feu (IsoGameCharacter.FireCheck : case marquée « burning »,
--     marque que IsoFire.update remet à chaque tic : on ne peut pas l'empêcher). 0.4 : ces zombies comptent dans la
--     limite du souffle (option « Zombies enflammés par souffle ») : ce qui reste après les zombies choisis par le
--     serveur (b.zombieBudget, posé par DBL_Ride.lua) ; la limite atteinte, les petites flammes de ce souffle
--     s'éteignent, et un zombie de trop qui vient d'y prendre feu est éteint (Fire.capGroundFires).
--
-- Multijoueur : chaque joueur dessine les souffles qu'il voit (le sien tout de suite, ceux des autres à la
-- réception de « breathFx », DBL_NetClient.lua) ; les lumières sont locales, comme celles des feux du jeu.
-- Les feux au sol, eux, n'existent qu'en solo : un IsoFire posé par un joueur n'existe que chez lui
-- (invisible pour les autres, inconnu du serveur), décale la liste des objets de la case que le serveur
-- désigne par leur rang, et met le drapeau « en feu » sur la case (recherche 07 § 5.1).

require "DragonBloodline/DBL_Core"

local DBL = DragonBloodline
DBL.Fire = DBL.Fire or {}
local Fire = DBL.Fire

local sqrt, sin, cos, floor, exp = math.sqrt, math.sin, math.cos, math.floor, math.exp
local min, max, abs = math.min, math.max, math.abs

local TEXDIR = "media/textures/DragonBloodline/"
local SQ2 = math.sqrt(0.5)
local TWO_PI = 2 * math.pi

-- ---------------------------------------------------------------- réglages (rapport, § 6)
local T_HIT = 0.42          -- le front de flamme touche le sol en 0,42 s, quelle que soit l'altitude
local DRAG = 1.3            -- freinage de l'air des flammes (par seconde)
local INHERIT = 0.5         -- part de la vitesse du dragon que gardent les flammes
-- jets : nombre par seconde, demi-angle du cône (degrés), vitesse (x v0), durée de vie (s)
local JET = {
    flame = { rate = 110, cone = 7, s0 = 0.92, s1 = 1.08, l0 = 0.6, l1 = 0.9 },
    core = { rate = 60, cone = 2.5, s0 = 1.0, s1 = 1.1, l0 = 0.16, l1 = 0.26 },
    ember = { rate = 40, cone = 12, s0 = 0.7, s1 = 1.0, l0 = 0.6, l1 = 1.3 },
}
for _, j in pairs(JET) do j.tan = math.tan(math.rad(j.cone)) end
-- plafonds (budget d'environ 300 quads par image)
local MAXP = { flame = 150, core = 24, ember = 45, smoke = 80, gfire = 12 }
local SMOKE_RATE = 14       -- bouffées par seconde à l'impact (plus 25 % des flammes qui meurent)
local GFIRE_RATE = 10       -- flammes du jeu par seconde à l'impact
local SCORCH_MAX = 10
local LIGHT_MAX = 6         -- lumières temporaires vivantes au plus
local LIGHT_EVERY = 0.12    -- une lumière à l'impact toutes les 0,12 s
local MID_EVERY = 0.25      -- une lumière sous le milieu du jet toutes les 0,25 s
local GROUND_FIRES_MAX = 6

-- ---------------------------------------------------------------- état
Fire.breaths = {}           -- souffles en cours
Fire.parts = { flame = {}, core = {}, ember = {}, smoke = {}, gfire = {} }
Fire.scorches = {}          -- traces brûlées (20 s)
Fire.rings = {}             -- anneaux de souffle (0,35 s)
Fire.lightEnds = {}         -- fin estimée des lumières allumées (horloge du feu)
Fire.groundFires = {}       -- feux au sol en cours
Fire.clock = 0              -- temps du feu (secondes réelles, sans les pauses)
Fire.stats = { lights = 0, lightsAlive = 0, maxLights = 0, quads = 0, maxQuads = 0, fires = 0 }

local P = Fire.parts

-- Nombres au hasard : une table remplie une fois avec ZombRandFloat (Kahlua n'a pas math.random).
local RN = 2048
local RND = {}
local ri = 0
local function rnd()
    ri = ri + 1
    if ri > RN then ri = 1 end
    return RND[ri]
end
local function rr(a, b)
    return a + (b - a) * rnd()
end
local function seedRandom()
    if #RND < RN then
        for i = 1, RN do RND[i] = ZombRandFloat(0, 1) end
    end
    ri = ZombRand(RN)
end

-- Particules recyclées (moins de travail pour le ramasse-miettes).
local spare = {}
local function take()
    local n = #spare
    if n > 0 then
        local p = spare[n]
        spare[n] = nil
        return p
    end
    return {}
end
-- Retire la particule i (la dernière prend sa place : l'ordre ne compte pas).
local function drop(list, i)
    local n = #list
    local p = list[i]
    list[i] = list[n]
    list[n] = nil
    p.b = nil
    if #spare < 400 then spare[#spare + 1] = p end
end

local errorsLogged = 0
local function logError(where, err)
    if errorsLogged < 5 then
        errorsLogged = errorsLogged + 1
        print("[DragonBloodline] fire " .. where .. " error: " .. tostring(err))
    end
end

-- ---------------------------------------------------------------- jour et nuit, vent
-- Comme weather() de DBL_Render : getClimateManager():getDayLightStrength() (0 la nuit, 1 en plein jour).
-- Le jour, le mélange additif délave les flammes : on baisse le gain et on les rend un peu plus opaques.
local env = { at = -10, day = 0.5, gain = 0.8, occl = 0.2, smokeLit = 0.67, night = 0.5, wx = 0, wy = 0 }
local function updateEnv(force)
    if not force and Fire.clock - env.at < 1 then return end
    env.at = Fire.clock
    local day, wa, wi = 0.5, 0, 0
    local cm = getClimateManager and getClimateManager()
    if cm then
        day = cm:getDayLightStrength() or 0.5
        wa = cm:getWindAngleRadians() or 0
        wi = cm:getWindIntensity() or 0
    end
    day = max(0, min(1, day))
    env.day = day
    env.gain = 1 - 0.4 * day                 -- gain des couleurs additives : 1 la nuit, 0,6 le jour
    env.occl = 0.10 + 0.20 * day             -- opacité des flammes : 0,10 la nuit, 0,30 le jour
    env.smokeLit = 0.35 + 0.65 * day         -- la fumée est sombre la nuit
    env.night = max(0.25, 1 - day)           -- force des lumières (comme l'éclair d'un tir, plus faible le jour)
    local w = max(0, min(1, wi)) * 1.6       -- dérive de la fumée (m/s), sens du vent comme WorldFlares
    env.wx, env.wy = sin(wa) * w, cos(wa) * w
end

-- ---------------------------------------------------------------- lumières du jeu
local function lightsAlive()
    local ends = Fire.lightEnds
    local now = Fire.clock
    for i = #ends, 1, -1 do
        if ends[i] <= now then table.remove(ends, i) end
    end
    return #ends
end

local function newLight(cell, x, y, z, r, g, b, radius, life)
    local l = IsoLightSource.new(x, y, z, r, g, b, radius, life)
    cell:getLamppostPositions():add(l)
end

-- Lumière temporaire au sol (le jeu l'éteint seul après « vie » tics de 30 images/s).
local function addLight(x, y, z, r, g, b, radius, life)
    if Fire.noLights or lightsAlive() >= LIGHT_MAX then return false end
    local cell = getCell()
    if not cell then return false end
    local k = env.night
    local ok, err = pcall(newLight, cell, floor(x), floor(y), floor(z), min(1, r * k), min(1, g * k), min(1, b * k),
        floor(radius), floor(life))
    if not ok then
        Fire.noLights = true          -- plus de lumières pour cette partie, le reste de l'effet continue
        logError("light", err)
        return false
    end
    -- durée estimée large (x2) : à moins de 30 images/s, la lumière vit plus longtemps
    table.insert(Fire.lightEnds, Fire.clock + life / 30 * 2 + 0.05)
    local st = Fire.stats
    st.lights = st.lights + 1
    st.lightsAlive = #Fire.lightEnds
    if st.lightsAlive > st.maxLights then st.maxLights = st.lightsAlive end
    return true
end

-- ---------------------------------------------------------------- feux au sol (option)
local function fireStore()
    local md = DBL.store()
    if not md.groundFires then md.groundFires = {} end
    return md.groundFires
end

local function forget(x, y, z)
    local list = fireStore()
    for i = #list, 1, -1 do
        local e = list[i]
        if e.x == x and e.y == y and e.z == z then table.remove(list, i) end
    end
end

local function isOurFire(o, obj)
    if not instanceof(o, "IsoFire") then return false end
    if obj ~= nil and o == obj then return true end
    return o:hasModData() and o:getModData().DBL_fire == true
end

-- Retire nos feux de la case (x, y, z). Renvoie false si la case n'est pas chargée.
local function clearSquare(x, y, z, obj)
    local cell = getCell()
    local sq = cell and cell:getGridSquare(x, y, z)
    if not sq then return false end
    local objs = sq:getObjects()
    local others = false
    for i = objs:size() - 1, 0, -1 do
        local o = objs:get(i)
        if isOurFire(o, obj) then
            -- pz-modkit: ignore obj-client-change -- feux au sol : solo seulement (Fire.breath : b.fires = false hors de « sp »)
            sq:transmitRemoveItemFromSquare(o)
            Fire.stats.removed = (Fire.stats.removed or 0) + 1
        elseif instanceof(o, "IsoFire") then
            others = true
        end
    end
    if not others then sq:getProperties():unset(IsoFlagType.burning) end
    return true
end

local function isLive(x, y, z)
    for _, g in ipairs(Fire.groundFires) do
        if g.x == x and g.y == y and g.z == z then return true end
    end
    return false
end

-- Allume un feu « permanent » (qui ne se propage pas) sur la case, si elle s'y prête. b : le souffle.
local function startGroundFire(fx, fy, z, b)
    if #Fire.groundFires >= GROUND_FIRES_MAX or isLive(fx, fy, z) then return false end
    local cell = getCell()
    local sq = cell and cell:getGridSquare(fx, fy, z)
    if not sq or not sq:isOutside() or not sq:TreatAsSolidFloor() then return false end
    if sq:has(IsoFlagType.burning) or sq:has(IsoFlagType.water) then return false end
    local objs = sq:getObjects()
    for i = 0, objs:size() - 1 do
        if instanceof(objs:get(i), "IsoFire") then return false end
    end
    local pl = getSpecificPlayer(0)
    if pl and floor(pl:getZ()) == z and abs(pl:getX() - fx - 0.5) < 2 and abs(pl:getY() - fy - 0.5) < 2 then
        return false     -- jamais sous les pieds du joueur
    end
    local f = IsoFire.new(cell, sq)
    f:getModData().DBL_fire = true          -- marque : retrouvé et retiré même après un rechargement
    f:setLifeStage(2)                       -- grand feu (Fire_03 + Smoke_03)
    f:setLightRadius(6)
    -- pz-modkit: ignore client-create -- feux au sol : solo seulement (Fire.breath : b.fires = false hors de « sp »)
    sq:AddTileObject(f)
    table.insert(Fire.groundFires, { x = fx, y = fy, z = z, obj = f, t = 0, life = rr(4, 8), stage = 2, breath = b })
    table.insert(fireStore(), { x = fx, y = fy, z = z })
    Fire.stats.fires = Fire.stats.fires + 1
    return true
end

-- Le feu est-il encore sur sa case (et la case chargée) ?
local function fireStillThere(g)
    local cell = getCell()
    local sq = cell and cell:getGridSquare(g.x, g.y, g.z)
    if not sq then return false end
    local objs = sq:getObjects()
    for i = 0, objs:size() - 1 do
        if objs:get(i) == g.obj then return true end
    end
    return false
end

-- 0.10.24 : éteints avant que leur case ne se décharge (le jeu garde la carte sur 46 cases environ autour du joueur).
-- Déchargée avec son feu, la case était écrite sur le disque, le feu noté seulement dans les données de la partie : un
-- plantage avant la sauvegarde suivante perdait la note, et ce feu brûlait pour toujours (relecture du 2026-12-26).
local FAR_FIRE = 35             -- cases

local function updateGroundFires(dt)
    local list = Fire.groundFires
    local me = #list > 0 and getSpecificPlayer(0) or nil
    for i = #list, 1, -1 do
        local g = list[i]
        g.t = g.t + dt
        local k = g.t / g.life
        if k >= 1 or (me ~= nil and DBL.dist2(me:getX(), me:getY(), g.x, g.y) > FAR_FIRE) then
            -- case déchargée : le feu reste noté dans les données de la partie, retiré plus tard
            if clearSquare(g.x, g.y, g.z, g.obj) then forget(g.x, g.y, g.z) end
            table.remove(list, i)
        else
            local want = (k < 0.5 and 2) or (k < 0.8 and 1) or 0
            if want ~= g.stage then
                g.stage = want
                if fireStillThere(g) then g.obj:setLifeStage(want) end
            end
        end
    end
end

-- Feux notés dans les données de la partie mais plus suivis (sauvegarde pendant un feu, case
-- déchargée, plantage) : retirés dès que leur case est chargée.
local function cleanPending()
    if DBL.mode() ~= "sp" then return end        -- multijoueur : pas de feux au sol (ni de données de partie ici)
    local list = fireStore()
    if #list <= #Fire.groundFires then return end
    for i = #list, 1, -1 do
        local e = list[i]
        if not isLive(e.x, e.y, e.z) and clearSquare(e.x, e.y, e.z, nil) then
            table.remove(list, i)
            DBL.log(string.format("ground fire left from a save removed at %d,%d,%d", e.x, e.y, e.z))
        end
    end
end

-- ---------------------------------------------------------------- limite de zombies (0.4)
-- Zombies en feu près de l'impact au moment où le souffle pose ses petites flammes.
function Fire.snapshotBurning(b)
    b.preBurning = {}
    local cell = getCell()
    if not cell then return end
    local zl = cell:getZombieList()
    for i = 0, zl:size() - 1 do
        local z = zl:get(i)
        if z and z:isOnFire() and abs(z:getX() - b.ix) < 12 and abs(z:getY() - b.iy) < 12 then b.preBurning[z] = true end
    end
end

-- Éteint (et oublie) toutes les petites flammes de ce souffle.
local function putOut(b)
    local list = Fire.groundFires
    for i = #list, 1, -1 do
        local g = list[i]
        if g.breath == b then
            if clearSquare(g.x, g.y, g.z, g.obj) then forget(g.x, g.y, g.z) end
            table.remove(list, i)
        end
    end
end

-- Un zombie qui vient de prendre feu sur une de nos petites flammes compte dans la limite de son souffle ; au-delà,
-- il est éteint, et les flammes de ce souffle aussi. Renvoie le nombre de zombies éteints.
function Fire.capGroundFires()
    local list = Fire.groundFires
    if #list == 0 then return 0 end
    local at, n = {}, 0
    for _, g in ipairs(list) do
        if g.breath and g.breath.zombieBudget ~= nil then
            at[g.x .. "," .. g.y .. "," .. g.z] = g
            n = n + 1
        end
    end
    local cell = getCell()
    if not cell or n == 0 then return 0 end
    -- zombies enflammés par le choix du serveur (Dragon.ignite) : jamais comptés ni éteints ici (un zombie choisi
    -- pour ce souffle qui foule une petite flamme du souffle d'avant, déjà à sa limite, garderait sinon son feu
    -- éteint) ; les notes trop vieilles sont oubliées
    local chosen = (DBL.Dragon and DBL.Dragon.ignited) or {}
    if DBL.Dragon and DBL.Dragon.forgetIgnited then DBL.Dragon.forgetIgnited(getTimestampMs()) end
    local zl = cell:getZombieList()
    local stopped, full = 0, {}
    for i = 0, zl:size() - 1 do
        local z = zl:get(i)
        if z and z:isOnFire() then
            local g = at[floor(z:getX()) .. "," .. floor(z:getY()) .. "," .. floor(z:getZ())]
            local b = g and g.breath
            if b and not (b.preBurning and b.preBurning[z]) and not chosen[z] then
                b.counted = b.counted or {}
                if not b.counted[z] then
                    b.counted[z] = true
                    if b.zombieBudget > 0 then
                        b.zombieBudget = b.zombieBudget - 1
                        if b.zombieBudget == 0 then full[b] = true end
                    else
                        z:StopBurning()
                        stopped = stopped + 1
                        full[b] = true
                    end
                end
            end
        end
    end
    for b in pairs(full) do putOut(b) end
    if stopped > 0 then
        DBL.log(string.format("ground fires: %d zombie(s) put out (over the limit per breath)", stopped))
    end
    return stopped
end

-- Les zombies, les animaux (0.10.26) et le joueur qui prennent feu dans nos feux ne doivent pas allumer de vrais feux.
local function nearFires(x, y)
    for _, g in ipairs(Fire.groundFires) do
        if abs(x - g.x - 0.5) < 5 and abs(y - g.y - 0.5) < 5 then return true end
    end
    return false
end

local function guardSpread()
    local cell = getCell()
    if cell and #Fire.groundFires > 0 then
        for _, list in ipairs({ cell:getZombieList(), cell:getAnimals() }) do
            for i = 0, list:size() - 1 do
                local z = list:get(i)
                if z and nearFires(z:getX(), z:getY()) and z:isOnFire() and z:getFireSpreadProbability() > 0 then
                    DBL.Dragon.hush(z)
                end
            end
        end
    end
    local pl = getSpecificPlayer(0)
    if pl then
        if pl:isOnFire() then
            if Fire.playerSpread == nil and nearFires(pl:getX(), pl:getY()) then
                Fire.playerSpread = pl:getFireSpreadProbability()
                pl:setFireSpreadProbability(0)
            end
        elseif Fire.playerSpread ~= nil then
            pl:setFireSpreadProbability(Fire.playerSpread)     -- éteint : on rend la valeur du jeu
            Fire.playerSpread = nil
        end
    end
end

-- Sauvegarde : aucun de nos feux ne doit être écrit avec le monde (il brûlerait pour toujours).
function Fire.onSave()
    local n = 0
    for i = #Fire.groundFires, 1, -1 do
        local g = Fire.groundFires[i]
        local ok, loaded = pcall(clearSquare, g.x, g.y, g.z, g.obj)
        if ok and loaded then forget(g.x, g.y, g.z) end
        table.remove(Fire.groundFires, i)
        n = n + 1
    end
    local ok, err = pcall(cleanPending)
    if not ok then logError("save", err) end
    if n > 0 then DBL.log("save: " .. n .. " ground fire(s) put out") end
end

-- ---------------------------------------------------------------- le souffle
local function mouthOf(d, mpl)
    local R = DBL.Render
    if R and R.mouthWorld then
        local ok, m = pcall(R.mouthWorld, d)
        if ok and m and m.x then return m.x, m.y, m.z * mpl end
    end
    return d.x, d.y, d.z * mpl
end

-- Point visé, vitesse de départ et repère du cône, d'après la gueule et la cible de cette image.
local function aim(b, mpl)
    local d = b.d
    if b.target then
        b.tx, b.ty = b.target:getX(), b.target:getY()
    elseif b.follow then
        b.tx = d.x + d.hx * b.fwd - d.hy * b.side
        b.ty = d.y + d.hy * b.fwd + d.hx * b.side
    end
    local ax, ay = b.tx, b.ty
    if b.sweep ~= 0 then                     -- balayage du cône devant le dragon
        local a = b.sweep * sin(TWO_PI * b.t / 1.6)
        local c, s = cos(a), sin(a)
        local rx, ry = ax - b.mx, ay - b.my
        ax, ay = b.mx + rx * c - ry * s, b.my + rx * s + ry * c
    end
    b.gz = min(b.tz * mpl, b.mz - 0.5)       -- le sol (jamais au-dessus de la gueule)
    b.ax, b.ay, b.az = ax, ay, b.gz + b.aimH
    local dx, dy, dz = ax - b.mx, ay - b.my, b.az - b.mz
    local dist = sqrt(dx * dx + dy * dy + dz * dz)
    if dist < 0.5 then
        dx, dy, dz, dist = d.hx * 0.5, d.hy * 0.5, -0.1, 0.51
    end
    b.Dx, b.Dy, b.Dz = dx / dist, dy / dist, dz / dist
    b.dist = dist
    -- avec le freinage k, la distance parcourue vaut v0/k (1 - e^(-kt)) : le front arrive en T_HIT
    b.v0 = dist * DRAG / (1 - exp(-DRAG * T_HIT))
    -- jet long (dragon haut dans le ciel) : un peu plus de flammes, et plus grosses, pour qu'il reste plein
    b.dens = max(1, min(1.5, dist / 12))
    b.size = max(1, min(1.35, sqrt(dist / 10)))
    local l = sqrt(b.Dx * b.Dx + b.Dy * b.Dy)
    if l < 0.05 then
        b.P1x, b.P1y, b.P1z = 1, 0, 0
    else
        b.P1x, b.P1y, b.P1z = b.Dy / l, -b.Dx / l, 0
    end
    b.P2x = b.Dy * b.P1z - b.Dz * b.P1y
    b.P2y = b.Dz * b.P1x - b.Dx * b.P1z
    b.P2z = b.Dx * b.P1y - b.Dy * b.P1x
end

--- Lance un souffle de feu.
--- d : le dragon (table de DBL_Core) ; sa gueule est suivie à chaque image.
--- tx, ty : point visé au sol (cases) ; tz : étage du sol visé ; dur : durée du jet (s).
--- opts (facultatif) :
---   attack = true : attaque d'un dragon sauvage sur un personnage (opts.target, suivi), jet droit,
---                   visé à hauteur de poitrine, pas de feux au sol ;
---   sinon : souffle du dragon monté, cône devant le dragon qui balaie de ±14°, la cible suit le dragon,
---           feux au sol selon l'option de partie « GroundFires » ;
---   target (personnage), sweep (degrés), aimHeight (m), cone (x angle), groundFires (booléen),
---   follow (false : la cible reste fixe).
function Fire.breath(d, tx, ty, tz, dur, opts)
    if not d or tx == nil or ty == nil then return nil end
    opts = opts or {}
    seedRandom()
    updateEnv(true)
    local mpl = DBL.metersPerLevel
    local attack = opts.attack == true
    local b = {
        d = d, tx = tx, ty = ty, tz = floor(tz or 0), dur = dur or 1.2, t = 0, attack = attack,
        target = opts.target,
        aimH = opts.aimHeight or (attack and 0.8 or 0.1),
        sweep = math.rad(opts.sweep or (attack and 0 or 14)),
        cone = opts.cone or (attack and 1.0 or 1.3),
        fires = opts.groundFires,
        acc = { flame = 0, core = 0, ember = 0, smoke = 0, gfire = 0 },
        hit = false, lightT = 0, midT = 0, fadeT = 0, firesAt = nil, scorchN = 0,
        vdx = 0, vdy = 0, vdz = 0, px = d.x, py = d.y, pz = d.z * mpl,
    }
    if b.fires == nil then b.fires = (not attack) and DBL.sandbox("GroundFires", true) end
    if DBL.mode() ~= "sp" then b.fires = false end           -- feux au sol : solo seulement (voir l'en-tête)
    if not attack and not b.target and opts.follow ~= false then
        local dx, dy = tx - d.x, ty - d.y
        b.follow = true
        b.fwd = dx * d.hx + dy * d.hy
        b.side = dy * d.hx - dx * d.hy
    end
    b.mx, b.my, b.mz = mouthOf(d, mpl)
    aim(b, mpl)
    local lz = floor(b.mz / mpl)
    DBL.playAt("DBL_Fire", b.mx, b.my, lz)          -- le rugissement de flammes du mod
    DBL.playAt("CampfireLight", b.mx, b.my, lz)     -- et le « whoosh » d'un feu qui prend (jeu)
    table.insert(Fire.breaths, b)
    Fire.stats.maxQuads = 0
    Fire.stats.maxLights = 0
    Fire.stats.lights = 0
    DBL.log(string.format("fire breath (%s): %.1f m to the target, v0 %.1f m/s, ground fires %s",
        attack and "attack" or "rider", b.dist, b.v0, tostring(b.fires)))
    return b
end

-- Le dragon bouge : vitesse lissée (les flammes en gardent une part), gueule, visée.
local function prepareBreath(b, dt, mpl)
    b.t = b.t + dt
    local d = b.d
    local dz = d.z * mpl
    local vx, vy, vz = (d.x - b.px) / dt, (d.y - b.py) / dt, (dz - b.pz) / dt
    if vx * vx + vy * vy + vz * vz > 900 then vx, vy, vz = 0, 0, 0 end      -- saut (téléportation)
    local k = min(1, dt * 8)
    b.vdx = b.vdx + (vx - b.vdx) * k
    b.vdy = b.vdy + (vy - b.vdy) * k
    b.vdz = b.vdz + (vz - b.vdz) * k
    b.px, b.py, b.pz = d.x, d.y, dz
    b.mx, b.my, b.mz = mouthOf(d, mpl)
    aim(b, mpl)
end

local function spawnJet(b, list, j, sub)
    local p = take()
    local a = TWO_PI * rnd()
    local r = j.tan * b.cone * sqrt(rnd())
    local c, s = cos(a) * r, sin(a) * r
    local dx = b.Dx + b.P1x * c + b.P2x * s
    local dy = b.Dy + b.P1y * c + b.P2y * s
    local dz = b.Dz + b.P1z * c + b.P2z * s
    local sp = b.v0 * rr(j.s0, j.s1) / sqrt(dx * dx + dy * dy + dz * dz)
    p.vx = dx * sp + b.vdx * INHERIT
    p.vy = dy * sp + b.vdy * INHERIT
    p.vz = dz * sp + b.vdz * INHERIT
    p.x = b.mx + p.vx * sub
    p.y = b.my + p.vy * sub
    p.z = b.mz + p.vz * sub
    p.age = sub
    p.life = rr(j.l0, j.l1)
    p.seed = rnd() * 100
    local rot = rr(-0.35, 0.35)          -- chaque flamme penche un peu (environ ±20°)
    p.cr, p.sr = cos(rot), sin(rot)
    p.ground = false
    p.bounced = false
    p.gz = b.gz
    p.size = b.size
    p.b = b
    list[#list + 1] = p
end

local function spawnSmoke(x, y, z, vx, vy, vz, life)
    local list = P.smoke
    if #list >= MAXP.smoke then return end
    local p = take()
    p.x, p.y, p.z = x, y, z
    p.vx, p.vy, p.vz = vx, vy, vz
    p.age = 0
    p.life = life
    p.seed = rnd() * 100
    p.frame = floor(rnd() * 16)
    p.rot = rnd() * TWO_PI
    p.b = nil
    list[#list + 1] = p
end

local function addScorch(x, y, z)
    local list = Fire.scorches
    if #list >= SCORCH_MAX then table.remove(list, 1) end
    table.insert(list, { x = x, y = y, z = z, t = 0, life = 20, r = rr(2.0, 2.5), flip = rnd() < 0.5 })
end

-- Une flamme touche le sol : le premier impact lance l'anneau, la trace, le son.
local function groundHit(b, x, y, gz)
    if not b.hit then
        b.hit = true
        b.hitT = b.t
        b.ix, b.iy, b.igz = x, y, gz
        b.sx, b.sy = x, y
        b.scorchN = 1
        addScorch(x, y, gz)
        table.insert(Fire.rings, { x = x, y = y, z = gz, t = 0 })
        DBL.playAt(b.attack and "MolotovCocktailExplode" or "FlameTrapExplode", x, y, b.tz)
        if b.fires then b.firesAt = b.t + 0.15 end
    else
        -- l'impact suit le jet qui bouge (dragon en vol, balayage)
        b.ix = b.ix + (x - b.ix) * 0.12
        b.iy = b.iy + (y - b.iy) * 0.12
        local ddx, ddy = b.ix - b.sx, b.iy - b.sy
        if b.scorchN < 3 and ddx * ddx + ddy * ddy > 9 then
            b.scorchN = b.scorchN + 1
            b.sx, b.sy = b.ix, b.iy
            addScorch(b.ix, b.iy, gz)
        end
    end
end

-- ---------------------------------------------------------------- physique des particules
local function updateFlames(dt)
    local list = P.flame
    local fd = exp(-DRAG * dt)
    for i = #list, 1, -1 do
        local p = list[i]
        p.age = p.age + dt
        if p.age >= p.life then
            if rnd() < 0.25 then        -- une flamme qui meurt laisse parfois de la fumée
                spawnSmoke(p.x, p.y, p.z, p.vx * 0.2 + env.wx, p.vy * 0.2 + env.wy, 0.8, rr(1.2, 2.0))
            end
            drop(list, i)
        else
            p.vx, p.vy, p.vz = p.vx * fd, p.vy * fd, p.vz * fd
            p.vz = p.vz + (p.ground and 2.5 or 0.8) * dt          -- poussée vers le haut
            local a = 7.0 * min(1, p.age / 0.2) * dt              -- turbulence, après la sortie de la gueule
            local s, tt = p.seed, p.age
            p.vx = p.vx + a * sin(tt * 9 + s)
            p.vy = p.vy + a * cos(tt * 7 + s * 1.3)
            p.vz = p.vz + a * 0.6 * sin(tt * 11 + s * 0.7)
            p.x = p.x + p.vx * dt
            p.y = p.y + p.vy * dt
            p.z = p.z + p.vz * dt
            if p.z <= p.gz then
                p.z = p.gz
                if not p.ground then
                    -- éclaboussure : glisse sur le sol, plus lente, puis monte
                    p.ground = true
                    p.vz = 1.5
                    p.vx, p.vy = p.vx * 0.45, p.vy * 0.45
                    local ang = TWO_PI * rnd()
                    p.vx = p.vx + cos(ang) * 2.5
                    p.vy = p.vy + sin(ang) * 2.5
                    p.life = max(p.life, p.age + 0.35)
                    if p.b then groundHit(p.b, p.x, p.y, p.gz) end
                end
            end
        end
    end
end

local function updateCores(dt)
    local list = P.core
    local fd = exp(-DRAG * dt)
    for i = #list, 1, -1 do
        local p = list[i]
        p.age = p.age + dt
        p.vx, p.vy, p.vz = p.vx * fd, p.vy * fd, p.vz * fd
        p.x = p.x + p.vx * dt
        p.y = p.y + p.vy * dt
        p.z = p.z + p.vz * dt
        if p.age >= p.life or p.z <= p.gz then drop(list, i) end
    end
end

local function updateEmbers(dt)
    local list = P.ember
    local fd = exp(-1.0 * dt)
    for i = #list, 1, -1 do
        local p = list[i]
        p.age = p.age + dt
        if p.age >= p.life then
            drop(list, i)
        else
            p.vx, p.vy, p.vz = p.vx * fd, p.vy * fd, p.vz * fd
            p.vz = p.vz + (p.age > 0.25 and -4.0 or 2.0) * dt     -- monte un instant, puis retombe
            p.x = p.x + p.vx * dt
            p.y = p.y + p.vy * dt
            p.z = p.z + p.vz * dt
            if p.z <= p.gz then
                p.z = p.gz
                if not p.bounced then        -- un seul rebond
                    p.bounced = true
                    p.vz = abs(p.vz) * 0.35
                else
                    p.vz = 0
                    p.vx, p.vy = p.vx * 0.8, p.vy * 0.8
                end
            end
        end
    end
end

local function updateSmoke(dt)
    local list = P.smoke
    local fd = exp(-0.6 * dt)
    for i = #list, 1, -1 do
        local p = list[i]
        p.age = p.age + dt
        if p.age >= p.life then
            drop(list, i)
        else
            p.vx = env.wx + (p.vx - env.wx) * fd
            p.vy = env.wy + (p.vy - env.wy) * fd
            p.x = p.x + p.vx * dt
            p.y = p.y + p.vy * dt
            p.z = p.z + p.vz * dt
        end
    end
end

local function updateGFire(dt)
    local list = P.gfire
    for i = #list, 1, -1 do
        local p = list[i]
        p.age = p.age + dt
        if p.age >= p.life then drop(list, i) end
    end
end

-- Émissions d'un souffle pour ce pas de temps ; renvoie false quand le souffle est fini.
local function emitBreath(b, dt, mpl)
    local acc = b.acc
    -- le front de flamme arrive sur le point visé en T_HIT : impact même si aucune flamme n'a touché le
    -- sol (jet presque horizontal quand la gueule est basse, pendant l'attaque d'un dragon sauvage)
    if not b.hit and b.t >= T_HIT + 0.05 then groundHit(b, b.ax, b.ay, b.gz) end
    if b.t < b.dur then
        for key, j in pairs(JET) do
            local list = P[key]
            local a = acc[key] + j.rate * b.dens * dt
            while a >= 1 do
                a = a - 1
                if #list < MAXP[key] then spawnJet(b, list, j, rnd() * dt) end
            end
            acc[key] = a
        end
    end
    if b.hit then
        -- flammes du jeu et fumée à l'impact
        if b.t < b.dur + 0.2 then
            local a = acc.gfire + GFIRE_RATE * dt
            while a >= 1 do
                a = a - 1
                local list = P.gfire
                if #list < MAXP.gfire then
                    local p = take()
                    local ang, r = TWO_PI * rnd(), 1.6 * sqrt(rnd())
                    p.x, p.y, p.z = b.ix + cos(ang) * r, b.iy + sin(ang) * r, b.igz
                    p.age = 0
                    p.life = rr(0.6, 1.0)
                    p.frame0 = floor(rnd() * 30)
                    p.big = rnd() < 0.5
                    p.size = rr(0.8, 1.2)
                    p.b = nil
                    list[#list + 1] = p
                end
            end
            acc.gfire = a
        end
        if b.t < b.dur + 0.4 then
            local a = acc.smoke + SMOKE_RATE * dt
            while a >= 1 do
                a = a - 1
                local ang, r = TWO_PI * rnd(), 1.2 * sqrt(rnd())
                spawnSmoke(b.ix + cos(ang) * r, b.iy + sin(ang) * r, b.igz + 0.5,
                    env.wx + rr(-0.3, 0.3), env.wy + rr(-0.3, 0.3), rr(0.7, 1.1), rr(1.6, 2.6))
            end
            acc.smoke = a
        end
        -- feux au sol, une fois, juste après l'impact
        if b.firesAt and b.t >= b.firesAt then
            b.firesAt = nil
            -- les zombies déjà en feu à ce moment (choisis par le serveur, ou d'avant) ne comptent pas
            if b.zombieBudget ~= nil then Fire.snapshotBurning(b) end
            local n, tries = 1 + floor(rnd() * 3), 0
            while n > 0 and tries < 10 do
                tries = tries + 1
                local ang, r = TWO_PI * rnd(), 1.6 * sqrt(rnd())
                local ok, res = pcall(startGroundFire, floor(b.ix + cos(ang) * r), floor(b.iy + sin(ang) * r), b.tz, b)
                if not ok then
                    logError("ground fire", res)
                    break
                end
                if res then n = n - 1 end
            end
        end
    end
    -- lumières au sol sous le jet
    if b.t < b.dur then
        b.midT = b.midT - dt
        if b.midT <= 0 then
            b.midT = MID_EVERY
            local f
            if b.hit then
                f = 0.5
            else
                f = 0.5 * min(1, (1 - exp(-DRAG * b.t)) / (1 - exp(-DRAG * T_HIT)))
            end
            local x = b.mx + (b.ax - b.mx) * f
            local y = b.my + (b.ay - b.my) * f
            local lz = DBL.floorZ(x, y, b.mz / mpl, true)     -- 0.10.20 : toit d'une tour (étage 8 et plus)
            addLight(x, y, lz, 1.0, 0.5, 0.15, 6, 7)
        end
        if b.hit then
            b.lightT = b.lightT - dt
            if b.lightT <= 0 then
                b.lightT = LIGHT_EVERY
                local fl = 0.8 + 0.2 * rnd()
                addLight(b.ix, b.iy, b.tz, fl, 0.42 * fl, 0.1 * fl, rr(10, 12.99), 5)
            end
        end
    elseif b.hit and b.t < b.dur + 2 then
        -- la lueur de l'impact s'éteint en 2 s
        b.fadeT = b.fadeT - dt
        if b.fadeT <= 0 then
            b.fadeT = 0.16
            local f = 1 - (b.t - b.dur) / 2
            addLight(b.ix, b.iy, b.tz, 0.9 * f, 0.38 * f, 0.09 * f, 4 + 7 * f, 5)
        end
    end
    return b.t < b.dur + 2.2
end

local function step(dt)
    Fire.clock = Fire.clock + dt
    local mpl = DBL.metersPerLevel
    updateEnv(false)
    local breaths = Fire.breaths
    for i = 1, #breaths do prepareBreath(breaths[i], dt, mpl) end
    updateFlames(dt)
    updateCores(dt)
    updateEmbers(dt)
    updateSmoke(dt)
    updateGFire(dt)
    for i = #breaths, 1, -1 do
        local b = breaths[i]
        if not emitBreath(b, dt, mpl) then
            table.remove(breaths, i)
            DBL.log(string.format("fire breath done: max %d quads per frame, max %d lights alive, %d lights, %d ground fire(s)",
                Fire.stats.maxQuads, Fire.stats.maxLights, Fire.stats.lights, #Fire.groundFires))
        end
    end
    for i = #Fire.scorches, 1, -1 do
        local s = Fire.scorches[i]
        s.t = s.t + dt
        if s.t >= s.life then table.remove(Fire.scorches, i) end
    end
    for i = #Fire.rings, 1, -1 do
        local r = Fire.rings[i]
        r.t = r.t + dt
        if r.t >= 0.35 then table.remove(Fire.rings, i) end
    end
    if #Fire.groundFires > 0 then updateGroundFires(dt) end
end

-- Y a-t-il quelque chose à simuler ou à dessiner ?
function Fire.busy()
    return #Fire.breaths > 0 or #P.flame > 0 or #P.core > 0 or #P.ember > 0 or #P.smoke > 0 or #P.gfire > 0
        or #Fire.scorches > 0 or #Fire.rings > 0 or #Fire.groundFires > 0
end

local lastMs = nil
local pendingAt = 0
local guardAt = 0

function Fire.update()
    local ms = getTimestampMs()
    local dt = lastMs and (ms - lastMs) / 1000 or 0
    lastMs = ms
    if dt <= 0 or isGamePaused() then return end
    dt = min(dt, 0.1)
    if Fire.busy() then
        local n = floor(dt * 30) + 1                 -- pas de 1/30 s au plus
        local h = dt / n
        local ok, err = true, nil
        for _ = 1, n do
            ok, err = pcall(step, h)
            if not ok then break end
        end
        if not ok then logError("update", err) end
    else
        Fire.clock = Fire.clock + dt
    end
    if #Fire.groundFires > 0 then
        local ok, err = pcall(Fire.capGroundFires)
        if not ok then logError("ground fire limit", err) end
    end
    if Fire.clock >= guardAt and (#Fire.groundFires > 0 or Fire.playerSpread ~= nil) then
        guardAt = Fire.clock + 0.25
        local ok, err = pcall(guardSpread)
        if not ok then logError("spread guard", err) end
    end
    if Fire.clock >= pendingAt then
        pendingAt = Fire.clock + 1
        local ok, err = pcall(cleanPending)
        if not ok then logError("cleanup", err) end
        ok, err = pcall(DBL.Dragon.unhush)
        if not ok then logError("fire spread", err) end
    end
end

-- ---------------------------------------------------------------- dessin
local V = { ox = 0, oy = 0, rx = 0, ry = 0, exx = 0, exy = 0, eyx = 0, eyy = 0, ezx = 0, ezy = 0,
            ppm = 0, gW = 0, gH = 0, sw = 0, sh = 0, R = nil, quads = 0 }

local TEX = {}
local function tex(name)
    local t = TEX[name]
    if t == nil then
        t = getTexture(TEXDIR .. name .. ".png") or false
        TEX[name] = t
        if not t then DBL.log("texture missing: " .. name) end
    end
    return t or nil
end

-- Rectangle de texture (coordonnées brutes du GPU), lu une fois la taille de l'image connue.
local UV = {}
local function uvOf(name)
    local u = UV[name]
    if u then return u end
    local t = tex(name)
    if not t then return nil end
    local w, h = t:getWidth(), t:getHeight()
    local x0, x1, y0, y1 = t:getXStart(), t:getXEnd(), t:getYStart(), t:getYEnd()
    if not w or w <= 0 or not h or h <= 0 or x1 <= x0 or y1 <= y0 then return nil end
    u = { t = t, x0 = x0, x1 = x1, y0 = y0, y1 = y1, w = w, h = h }
    UV[name] = u
    DBL.log(string.format("fire texture %s: %dx%d, uv %.3f..%.3f x %.3f..%.3f", name, w, h, x0, x1, y0, y1))
    return u
end

-- Coordonnées des images d'un atlas (cols x rows), rentrées d'un demi-pixel (pas de débord).
local function atlas(name, cols, rows)
    local u = uvOf(name)
    if not u then return nil end
    if u.frames then return u end
    local du, dv = (u.x1 - u.x0) / cols, (u.y1 - u.y0) / rows
    local iu, iv = (u.x1 - u.x0) * 0.5 / u.w, (u.y1 - u.y0) * 0.5 / u.h
    local frames = {}
    for f = 0, cols * rows - 1 do
        local c, r = f % cols, floor(f / cols)
        frames[f] = { u.x0 + c * du + iu, u.y0 + r * dv + iv, u.x0 + (c + 1) * du - iu, u.y0 + (r + 1) * dv - iv }
    end
    u.frames = frames
    return u
end

-- Un quad tourné : centre (cx, cy), demi-tailles (hw le long de X, hh le long de Y), X = (ca, sa) à
-- l'écran, Y = (-sa, ca) ; le haut de l'image est du côté -Y.
local function quad(t, cx, cy, hw, hh, ca, sa, u0, v0, u1, v1, r, g, b, a)
    local m = (hw > hh and hw or hh) * 1.5
    if cx + m < 0 or cx - m > V.sw or cy + m < 0 or cy - m > V.sh then return end
    local xx, xy = ca * hw, sa * hw
    local yx, yy = -sa * hh, ca * hh
    V.R:render(t, cx - xx - yx, cy - xy - yy, cx + xx - yx, cy + xy - yy, cx + xx + yx, cy + xy + yy,
        cx - xx + yx, cy - xy + yy, u0, v0, u1, v0, u1, v1, u0, v1, r, g, b, a)
    V.quads = V.quads + 1
end

local function screenX(x, y, z)
    return V.ox + (x - V.rx) * V.exx + (y - V.ry) * V.eyx + z * V.ezx
end
local function screenY(x, y, z)
    return V.oy + (x - V.rx) * V.exy + (y - V.ry) * V.eyy + z * V.ezy
end

-- Ellipse posée au sol (cercle de rayon rad mètres vu en iso).
local function groundQuad(u, x, y, z, rad, r, g, b, a, flip)
    local u0, u1 = u.x0, u.x1
    if flip then u0, u1 = u1, u0 end
    quad(u.t, screenX(x, y, z), screenY(x, y, z), rad * V.gW, rad * V.gH, 1, 0, u0, u.y0, u1, u.y1, r, g, b, a)
end

local function emitFade(b)
    if b.t < b.dur then return min(1, b.t / 0.05) end
    return max(0, 1 - (b.t - b.dur) / 0.2)
end

-- Sous les flammes (mode additif) : traces brûlées, lueur au sol, fumée, lueur du jet.
local function drawUnder()
    local u = uvOf("DBL_Scorch")
    if u then
        for _, s in ipairs(Fire.scorches) do
            local a = 0.45 * min(1, s.t / 0.3) * min(1, (s.life - s.t) / 6)
            if a > 0.005 then groundQuad(u, s.x, s.y, s.z, s.r, a, a, a, a, s.flip) end
        end
    end
    local gain = env.gain
    local glow = uvOf("DBL_Glow")
    if glow then
        for _, b in ipairs(Fire.breaths) do
            if b.hit then
                local f = min(1, (b.t - b.hitT) / 0.15)
                if b.t > b.dur then f = f * max(0, 1 - (b.t - b.dur) / 2) end
                f = f * gain * (0.85 + 0.15 * sin(Fire.clock * 23 + b.dist))
                if f > 0.004 then groundQuad(glow, b.ix, b.iy, b.igz, 3.5, 0.9 * f, 0.38 * f, 0.08 * f, 0.01) end
            end
        end
    end
    local sm = atlas("DBL_SmokeAtlas", 4, 4)
    if sm then
        local ppm, lit = V.ppm, env.smokeLit
        for _, p in ipairs(P.smoke) do
            local k = p.age / p.life
            local o = 0.42 * max(0, sin(math.pi * min(1, k * 1.3))) ^ 0.8 * (1 - k)
            if o > 0.005 then
                local uv = sm.frames[p.frame]
                local s = (0.8 + 2.2 * k) * ppm
                local ang = p.rot + k
                local ol = o * lit
                quad(sm.t, screenX(p.x, p.y, p.z), screenY(p.x, p.y, p.z), s, s, cos(ang), sin(ang),
                    uv[1], uv[2], uv[3], uv[4], ol, ol, ol, o)
            end
        end
    end
    if glow then
        for _, b in ipairs(Fire.breaths) do
            local fe = emitFade(b)
            if fe > 0 then
                -- jusqu'à l'impact, ou jusqu'au front de flamme tant qu'il n'a pas touché le sol
                local ex, ey, ez
                if b.hit then
                    ex, ey, ez = b.ix, b.iy, b.igz
                else
                    local f = min(1, (1 - exp(-DRAG * b.t)) / (1 - exp(-DRAG * T_HIT)))
                    ex, ey, ez = b.mx + (b.ax - b.mx) * f, b.my + (b.ay - b.my) * f, b.mz + (b.az - b.mz) * f
                end
                for i = 0, 5 do
                    local f = i / 5
                    local x, y = b.mx + (ex - b.mx) * f, b.my + (ey - b.my) * f
                    local z = ez + (b.mz - ez) * (1 - f) ^ 1.3
                    local s = (1.0 + 2.2 * f) * V.ppm
                    local g = 0.28 * gain * fe * (0.85 + 0.15 * sin(Fire.clock * 31 + i * 1.7))
                    quad(glow.t, screenX(x, y, z), screenY(x, y, z), s, s, 1, 0, glow.x0, glow.y0, glow.x1, glow.y1,
                        g, g * 0.42, g * 0.12, 0.01)
                end
            end
        end
    end
end

-- Flammes du jeu (Fire_02 / Fire_03, 30 images à 30 images/s), alpha ordinaire, posées comme une case.
local VNAMES = { [true] = {}, [false] = {} }
for i = 0, 29 do
    VNAMES[true][i] = "Fire_03_" .. i
    VNAMES[false][i] = "Fire_02_" .. i
end
local VTEX = {}
local function vanillaTex(name)
    local t = VTEX[name]
    if t == nil then
        t = getTexture(name) or false
        VTEX[name] = t
    end
    return t or nil
end

local function drawVanilla()
    local list = P.gfire
    if #list == 0 then return end
    local tileW = V.exx - V.eyx                  -- largeur d'une case à l'écran
    for _, p in ipairs(list) do
        local k = p.age / p.life
        local a = 0.8 * min(1, k * 6) * (1 - k) ^ 0.7      -- le jeu les dessine à 0,7 (IsoFire.setLifeStage)
        -- pz-modkit: ignore kahlua-modulo -- frame0 (0 à 29) et l'âge ne sont jamais négatifs
        local t = vanillaTex(VNAMES[p.big][(p.frame0 + floor(p.age * 30)) % 30])
        if t and a > 0.01 then
            local wo, ho = t:getWidthOrig(), t:getHeightOrig()
            if wo > 0 and ho > 0 then
                local s = tileW / wo * p.size * (0.8 + 0.4 * sin(math.pi * k))
                -- le centre du losange de la case est en (wo/2, ho - wo/4) dans l'image d'une case
                local cx, cy = screenX(p.x, p.y, p.z), screenY(p.x, p.y, p.z)
                local left, top = cx - wo * 0.5 * s + t:getOffsetX() * s, cy - (ho - wo * 0.25) * s + t:getOffsetY() * s
                local w, h = t:getWidth() * s, t:getHeight() * s
                if left < V.sw and top < V.sh and left + w > 0 and top + h > 0 then
                    V.R:render(t, left, top, w, h, 1, 0.92, 0.8, a, nil)
                    V.quads = V.quads + 1
                end
            end
        end
    end
end

-- Au-dessus (mode additif) : flammes, traits de feu, braises, éclair à la gueule, anneau d'impact.
local function drawFlames()
    local fa = atlas("DBL_FlameAtlas", 8, 8)
    if not fa then return end
    local gain, occl, ppm = env.gain, env.occl, V.ppm
    local exx, exy, eyx, eyy, ezx, ezy = V.exx, V.exy, V.eyx, V.eyy, V.ezx, V.ezy
    local lean = 0.045 * ppm
    for _, p in ipairs(P.flame) do
        local k = min(1, p.age / p.life)
        local fi = floor(k * 56 + p.seed % 8)
        if fi > 63 then fi = 63 end
        local uv = fa.frames[fi]
        local s = (0.45 + 2.6 * (1 - (1 - k) * (1 - k))) * ppm * 0.5 * p.size
        local stretch = p.ground and 1 or (1 + 1.6 * (1 - k) * (1 - k))
        -- direction à l'écran : la vitesse, un peu vers le haut
        local vx = (p.vx * exx + p.vy * eyx + p.vz * ezx) * 0.035
        local vy = (p.vx * exy + p.vy * eyy + p.vz * ezy) * 0.035 - lean
        local l = sqrt(vx * vx + vy * vy)
        local dx, dy = 0, -1
        if l > 0.0001 then dx, dy = vx / l, vy / l end
        local ca0, sa0 = -dy, dx            -- le haut de l'image (la pointe) suit (dx, dy)
        local ca, sa = ca0 * p.cr - sa0 * p.sr, sa0 * p.cr + ca0 * p.sr
        local i = gain * (1.15 - 0.4 * k) * (0.85 + 0.15 * sin(p.age * 40 + p.seed))
        quad(fa.t, screenX(p.x, p.y, p.z), screenY(p.x, p.y, p.z), s * 0.8, s * stretch, ca, sa,
            uv[1], uv[2], uv[3], uv[4], i, i * (0.95 - 0.25 * k), i * (0.9 - 0.5 * k), occl)
    end
end

-- Trait de la tête (position) à la queue (position il y a 0,07 s), tête à droite de la texture.
local function drawTrails(list, u, lenK, width, isEmber)
    local gain = env.gain
    local exx, exy, eyx, eyy, ezx, ezy = V.exx, V.exy, V.eyx, V.eyy, V.ezx, V.ezy
    for _, p in ipairs(list) do
        local k = min(1, p.age / p.life)
        local hx, hy = screenX(p.x, p.y, p.z), screenY(p.x, p.y, p.z)
        local lx = (p.vx * exx + p.vy * eyx + p.vz * ezx) * 0.07
        local ly = (p.vx * exy + p.vy * eyy + p.vz * ezy) * 0.07
        local L = sqrt(lx * lx + ly * ly)
        local ca, sa = 1, 0
        if L > 0.0001 then ca, sa = lx / L, ly / L end
        if L < 4 then L = 4 end
        local i, r, g, b
        if isEmber then
            i = gain * 1.6 * (1 - k) * (0.6 + 0.4 * sin(p.age * 35 + p.seed))     -- clignote
            r, g, b = i, i * 0.6, i * 0.25
        else
            i = gain * 1.1 * (1 - k)
            r, g, b = i, i * 0.9, i * 0.7
        end
        if i > 0.004 then
            local w = isEmber and max(1.0, width) or width * (1 - 0.3 * k)
            quad(u.t, hx - ca * L * 0.5, hy - sa * L * 0.5, L * lenK, w, ca, sa, u.x0, u.y0, u.x1, u.y1, r, g, b, 0.01)
        end
    end
end

local function drawOver()
    drawFlames()
    local st = uvOf("DBL_Streak")
    if st then drawTrails(P.core, st, 0.9, 0.25 * V.ppm, false) end
    local em = uvOf("DBL_Ember")
    if em then drawTrails(P.ember, em, 0.5, 0.035 * V.ppm, true) end
    local gain = env.gain
    local glow = uvOf("DBL_Glow")
    if glow then
        for _, b in ipairs(Fire.breaths) do
            local fe = emitFade(b) * gain * (0.9 + 0.1 * sin(Fire.clock * 47 + b.dist))
            if fe > 0.004 then
                local s = 1.3 * V.ppm
                quad(glow.t, screenX(b.mx, b.my, b.mz), screenY(b.mx, b.my, b.mz), s, s, 1, 0,
                    glow.x0, glow.y0, glow.x1, glow.y1, 0.9 * fe, 0.55 * fe, 0.2 * fe, 0.01)
            end
        end
    end
    local ring = uvOf("DBL_Ring")
    if ring then
        for _, r in ipairs(Fire.rings) do
            local rk = r.t / 0.35
            local f = (1 - rk) * gain
            if f > 0.004 then groundQuad(ring, r.x, r.y, r.z, 0.6 + 2.6 * rk, f, f * 0.6, f * 0.3, 0.01) end
        end
    end
end

-- Appelée par DBL_Render à la fin de son dessin (Events.OnPreUIDraw).
function Fire.draw()
    if not Fire.busy() then return end
    local player = getSpecificPlayer(0)
    if not player then return end
    -- projection du jeu : 4 appels à isoToScreen, puis tout se calcule ici (le zoom change sans cesse)
    local mpl = DBL.metersPerLevel
    local rx, ry = floor(player:getX()), floor(player:getY())
    local ox, oy = isoToScreenX(0, rx, ry, 0), isoToScreenY(0, rx, ry, 0)
    V.ox, V.oy, V.rx, V.ry = ox, oy, rx, ry
    V.exx, V.exy = isoToScreenX(0, rx + 1, ry, 0) - ox, isoToScreenY(0, rx + 1, ry, 0) - oy
    V.eyx, V.eyy = isoToScreenX(0, rx, ry + 1, 0) - ox, isoToScreenY(0, rx, ry + 1, 0) - oy
    V.ezx, V.ezy = (isoToScreenX(0, rx, ry, 1) - ox) / mpl, (isoToScreenY(0, rx, ry, 1) - oy) / mpl
    V.ppm = V.exx / SQ2                       -- pixels d'écran par mètre (même mesure que DBL_Render)
    if not (V.ppm > 0) then return end
    V.gW = sqrt(V.exx * V.exx + V.eyx * V.eyx)  -- demi-axes à l'écran d'un cercle de 1 m posé au sol
    V.gH = sqrt(V.exy * V.exy + V.eyy * V.eyy)
    local core = getCore()
    V.sw, V.sh = core:getScreenWidth(), core:getScreenHeight()
    V.quads = 0
    local R = getRenderer()
    V.R = R
    -- deux passages additifs, et entre les deux les flammes du jeu en alpha ordinaire ;
    -- le mode additif est TOUJOURS coupé à la sortie, même après une erreur
    R:setDoAdditive(true)
    local ok, err = pcall(drawUnder)
    R:setDoAdditive(false)
    if ok then ok, err = pcall(drawVanilla) end
    if ok then
        R:setDoAdditive(true)
        ok, err = pcall(drawOver)
        R:setDoAdditive(false)
    end
    if not ok then logError("draw", err) end
    local st = Fire.stats
    st.quads = V.quads
    if V.quads > st.maxQuads then st.maxQuads = V.quads end
end

-- ---------------------------------------------------------------- événements
Events.OnTick.Add(Fire.update)
Events.OnSave.Add(Fire.onSave)
Events.OnGameStart.Add(function()
    pendingAt = 0      -- au chargement : retirer tout de suite les feux restés dans la sauvegarde
end)
