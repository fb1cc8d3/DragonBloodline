-- Mod d'essai du banc multijoueur (tests/sim_mp.lua --selftest) : fichier partagé.
ST = ST or {}
ST.NET = "SelfTest"
ST.sharedLoaded = (ST.sharedLoaded or 0) + 1
ST.hasNext = next ~= nil
ST.hasRandom = math.random ~= nil
ST.got = ST.got or {}

function ST.rec(cmd, args, who)
    table.insert(ST.got, { cmd = cmd, args = args, who = who })
end

function ST.count(cmd)
    local n = 0
    for _, g in ipairs(ST.got) do
        if g.cmd == cmd then n = n + 1 end
    end
    return n
end
