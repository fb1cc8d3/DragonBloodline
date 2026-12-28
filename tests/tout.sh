#!/bin/sh
# sh tests/tout.sh : tous les bancs hors jeu, côte à côte, avec leur code de sortie (0.10.30 ; côte à côte depuis la 0.10.35).
# Le banc multijoueur a échoué dans la 0.10.29 sans être vu : seule la fin de sa sortie était lue.
cd "$(dirname "$0")/.." || exit 1
L="$PWD/mod/Contents/mods/DragonBloodline/42/media/lua"; O="$(mktemp -d)"; n=0
un() {
  n=$((n+1)); k=$(printf %02d $n)
  ( "$@" > "$O/$k.txt" 2>&1; r=$?
    if [ $r = 0 ]; then echo "ok      $*"; else echo "ÉCHEC   $*"; grep -m3 "ÉCHEC\|error" "$O/$k.txt"; fi > "$O/$k.bilan"; echo $r > "$O/$k.code" ) &
}
for g in 5 11 77; do un env DBL_SEED=$g lua tests/sim_dbl.lua "$L"; done
un lua tests/sim_dbl.lua "$L" real; un lua tests/sim_dbl.lua "$L" real 42.22
un lua tests/sim_mp.lua "$L"; wait
un lua tests/sim_mp.lua "$L" --real; un lua tests/sim_mp.lua "$L" --real --game 42.22
un lua tests/sim_mp.lua --selftest; un lua tests/sim_lore.lua "$L"; un lua tests/sim_secours.lua "$L"; un lua tests/sim_reglages.lua; un lua tests/test_volume.lua
un python3 -I tests/test_anims.py; wait
cat "$O"/*.bilan | sed "s#$L#\$L#"
# un banc sans code de sortie (tué, jamais lancé) compte comme un échec
bon=$(cat "$O"/*.code 2>/dev/null | grep -c '^0$'); rm -rf "$O"; echo "$((n-bon)) échec(s) sur $n"; [ "$bon" = "$n" ]
