-- Mutations du mod de référence (tests/mp/reference_mod) : chacune casse UNE règle du multijoueur, et le
-- scénario indiqué doit échouer. Elles prouvent que les vérifications des scénarios attrapent vraiment ces
-- erreurs (un banc qui passe toujours ne vérifie rien). Lancées par « lua tests/sim_mp.lua --selftest ».
-- Format : { nom, scénario(s) (--only), graine, { [fichier] = { { texte, remplacement }, … } } }
local SRV = "server/DragonBloodline/Ref_Server.lua"
local CLI = "client/DragonBloodline/Ref_Client.lua"
local CORE = "shared/DragonBloodline/Ref_Core.lua"

return {
    { "ride accepté d'un autre que le cavalier", "i1", 1, { [SRV] = { {
        "    if not d or d.rider ~= id then return end\n    for _, k in ipairs", "    if not d then return end\n    for _, k in ipairs" } } } },
    { "souffle sans plafond de 4 cibles", "i1", 1, { [SRV] = { { "    if #list > 4 then return end\n", "" } } } },
    { "cibles du souffle sans contrôle de portée", "i1", 1, { [SRV] = { {
        "\n                and D.dist(d.x, d.y, t.x, t.y) <= reach + 2 then", " then" } } } },
    { "souffle du passager accepté", "i1", 1, { [SRV] = { {
        "    if not d or d.rider ~= player:getOnlineID() then return end\n    if type(args.t)", "    if not d then return end\n    if type(args.t)" } } } },
    { "mount sans le trait accepté", "i2", 1, { [SRV] = { {
        '    if not D.isRider(player) then refuse(player, "mount", "IGUI_DBL_NotBloodline"); return end\n', "" } } } },
    { "seul le cavalier enflamme les zombies (comme en solo)", "f", 1, { [CLI] = {
        { "not z:isRemoteZombie() and ", "" },
        { "        igniteMine({ x = args.x, y = args.y, hx = args.a, hy = args.b }, args.r)\n", "" } } } },
    { "feux au sol créés sur le client", "f", 1, { [CLI] = { {
        "    startFx()\n    play(\"DBL_Fire\", d.x, d.y, d.z)\n    igniteMine(d, reach)",
        "    startFx()\n    local gsq = getCell():getGridSquare(math.floor(d.x + d.hx * 4), math.floor(d.y + d.hy * 4), 0)\n"
            .. "    if gsq then gsq:AddTileObject(IsoFire.new(getCell(), gsq)) end\n    play(\"DBL_Fire\", d.x, d.y, d.z)\n    igniteMine(d, reach)" } } } },
    { "aucune case créée pour les montés distants", "e", 1, { [CLI] = { { "    if z >= 1 then ensureSquares(x, y, z, d) end\n", "" } } } },
    -- (pas de mutation « aucune case créée pour le joueur monté lui-même » : dans ces scénarios, chaque client crée
    -- déjà des cases autour de l'autre monté, à 0,6 case, et elles restent ; c'est le banc solo, tests/sim_dbl.lua,
    -- qui l'attrape : cavalier seul, case courante jusqu'à 6 étages sous lui sans Ride.keepVisible)
    -- graine 1 depuis « Cliquez pour commencer » (0.7.2) ; 4 depuis la 0.10.22 (copies remises à zéro en plein vol dans
    -- le scénario e : avec la graine 1, A visible 97,2 % des images, juste au-dessus du seuil ; graines 4 et 7 : 95 %, et
    -- 100 % sans la mutation)
    { "cases 3 × 3 à floor(z) seulement (règle du plan § 6)", "e", 4, { [CLI] = {
        { "    local steps = math.ceil(v * 0.6)\n", "    local steps = 0\n" },
        { "for lz = math.max(1, math.floor(z) - 1), math.floor(z) + 1 do", "for lz = math.floor(z), math.floor(z) do" } } } },
    { "chute des montés pas remise à zéro sur le serveur", "e", 1, { [SRV] = { {
        "            if p then p:setFallTime(0); p:setLastFallSpeed(0); p:setbFalling(false) end", "" } } } },
    { "noclip pas remis à chaque tic", "e", 1, { [CLI] = { { "            if me.ride then p:setNoClip(true, true) end\n", "" } } } },
    { "copie distante pas épinglée au siège", "e", 1, { [CLI] = { { "    hold(r, x, y, z, d)\n    r:setVariable", "    r:setVariable" } } } },
    -- 0.10.22 (pas de mutation « rassise sans isMoving remis à faux » : le jeu tire isMoving d'une copie de sa position
    -- du réseau, setMoving(false) n'y change rien, ni en vol ni au repos)
    { "copie distante remise à zéro pas rassise (debout sur le dragon posé)", "g", 1, { [CLI] = { { "    keepSeated(r, id)\n", "" } } } },
    { "DBL_RideCopy pas posé sur les copies distantes (debout en vol après une remise à zéro)", "e", 1, { [CLI] = { {
        '    r:setVariable("DBL_RideCopy", true)\n', "" } } } },
    { "DBL_RideCopy pas retiré à la descente (copie debout en pose de cavalier)", "g", 1, { [CLI] = { {
        '                r:setVariable("DBL_RideCopy", false)\n', "" } } } },
    { "DBL_Riding pas posé sur les copies distantes", "c", 1, { [CLI] = { {
        '    hold(r, x, y, z, d)\n    r:setVariable("DBL_Riding", true)', "    hold(r, x, y, z, d)" } } } },
    { "passager sur la selle au lieu du siège arrière", "d", 1, { [CORE] = { { "D.BACK = 0.6", "D.BACK = 0" } } } },
    { "sons joués avec playSound (relayés)", "b", 1, { [CLI] = { { "e:playSoundImpl(name, false, nil)", "e:playSound(name)" } } } },
    { "pas de renversement chez la victime", "b", 1, { [CLI] = { { '            p:setBumpType("stagger")\n', "" } } } },
    { "blessures pas posées sur le serveur", "b", 1, { [SRV] = { {
        "    sendDamage(victim)\n",
        "    for _, n in ipairs(parts) do local pp = victim:getBodyDamage():getBodyPart(BodyPartType[n]); pp:AddDamage(-100); "
            .. "pp:setCut(false); pp:setScratched(false) end\n" } } } },
    { "passager pas libéré quand le cavalier descend", "g", 1, { [SRV] = { {
        "    d.rider, d.pass = nil, nil\n    d.restUntil", "    d.rider = nil\n    d.restUntil" } } } },
    { "déconnexion du cavalier pas vue par le serveur", "h", 1, { [SRV] = { {
        "if check and (not getPlayerByOnlineID(d.rider)", "if false and (not getPlayerByOnlineID(d.rider)" } } } },
    { "pas de hello", "0", 1, { [CLI] = { { 'sendClientCommand(p, NET, "hello", { v = "ref" })', "" } } } },
}
