#!/bin/sh
# sh tests/tout.sh : tous les bancs hors jeu, avec leur code de sortie (0.10.30). Le banc multijoueur a échoué dans la 0.10.29
# sans être vu : seule la fin de sa sortie était lue.
cd "$(dirname "$0")/.." || exit 1
L="$PWD/mod/Contents/mods/DragonBloodline/42/media/lua"; bad=0; O="$(mktemp -d)"
un() { "$@" > "$O/sortie.txt" 2>&1; r=$?; if [ $r = 0 ]; then echo "ok      $*" | sed "s#$L#\$L#"; else bad=$((bad+1)); echo "ÉCHEC   $*" | sed "s#$L#\$L#"; grep -m3 "ÉCHEC\|error" "$O/sortie.txt"; fi; }
for g in 5 11 77; do un env DBL_SEED=$g lua tests/sim_dbl.lua "$L"; done
un lua tests/sim_dbl.lua "$L" real; un lua tests/sim_dbl.lua "$L" real 42.22
un lua tests/sim_mp.lua "$L"; un lua tests/sim_mp.lua "$L" --real; un lua tests/sim_mp.lua "$L" --real --game 42.22
un lua tests/sim_mp.lua --selftest; un lua tests/sim_lore.lua "$L"; un lua tests/sim_secours.lua "$L"; un lua tests/sim_reglages.lua; un lua tests/test_volume.lua
un python3 -I tests/test_anims.py
rm -rf "$O"; echo "$bad échec(s)"; [ $bad = 0 ]
