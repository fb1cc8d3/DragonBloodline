"""Contrôle des gestes d'attente rejoués sur un cavalier (0.10.30) : python3 -I tests/test_anims.py

Assis par terre, le jeu joue trois petits gestes avec les cuisses (Ext = 5, ShiftWeight, Shiver) : en selle, les jambes se
repliaient en tailleur. Les nœuds du mod ne doivent toucher que le haut du corps, passer devant ceux du jeu et se finir."""
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

DIR = Path(__file__).resolve().parent.parent / "mod/Contents/mods/DragonBloodline/42/media/AnimSets/player/sitext"
WANTED = {"5", "ShiftWeight", "Shiver"}
LEGS = ("Thigh", "Calf", "Foot", "Toe", "Dress")
errors, seen = [], set()
for path in sorted(DIR.glob("*.xml")):
    node = ET.parse(path).getroot()
    cond = {c.findtext("m_Name"): c.findtext("m_Value") for c in node.findall("m_Conditions")}
    bones = [b.findtext("boneName") or "" for b in node.findall("m_SubStateBoneWeights")]
    events = {e.findtext("m_EventName") for e in node.findall("m_Events")}
    seen.add(cond.get("Ext"))
    if cond.get("DBL_Riding") != "true":
        errors.append(f"{path.name} : joué aussi par un personnage qui n'est pas en selle")
    if not bones or any(leg in bone for bone in bones for leg in LEGS):
        errors.append(f"{path.name} : touche les jambes (ou tout le corps)")
    if any(b.findtext("includeDescendants") != "false" for b in node.findall("m_SubStateBoneWeights")):
        errors.append(f"{path.name} : un os entraîne ses descendants (les jambes sous le bassin)")
    if "ExtFinishing" not in events or node.findtext("m_Looped") != "false":
        errors.append(f"{path.name} : ne se finit pas")
    if int(node.findtext("m_ConditionPriority") or 0) < 2:
        errors.append(f"{path.name} : ne passe pas devant le nœud du jeu")
if seen != WANTED:
    errors.append(f"gestes attendus {sorted(WANTED)}, trouvés {sorted(map(str, seen))}")
print("\n".join(errors) or f"test_anims : {len(seen)} gestes, jambes jamais touchées")
sys.exit(1 if errors else 0)
