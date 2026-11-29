-- Dragon Bloodline : identifiants déclarés avant que le jeu lise les scripts (obligatoire depuis la 42.13).
-- Ce fichier doit s'appeler exactement media/registries.lua.

-- Le trait « Lignée de dragonniers » (défini dans scripts/DragonBloodline/DBL_Traits.txt).
-- Le préfixe "dragonbloodline:" évite qu'un autre mod déclare le même identifiant.
CharacterTrait.register("dragonbloodline:dragonrider")

-- 0.4 : le métier « Dragonnier » (scripts/DragonBloodline/DBL_Professions.txt), qui donne le trait.
-- Même fonction que les métiers du jeu (CharacterProfession.register → Registries.CHARACTER_PROFESSION).
CharacterProfession.register("dragonbloodline:dragonrider_job")
