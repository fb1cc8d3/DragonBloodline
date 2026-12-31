"""Enregistre un .blend sans le dossier personnel de la machine dedans (à importer depuis un script lancé dans Blender).

L'interface de départ de Blender (--factory-startup) a un navigateur de fichiers dans l'atelier « Shading », et Blender
écrit son dossier dans le .blend : le dossier personnel, avec le nom d'utilisateur (vu le 31/12/2026 dans les quatre
.blend de docs/outils/leger/blender, enregistrés en 0.6.0). Le .blend est compressé : grep ne le voit pas ; contrôle :
    zstd -dc fichier.blend | strings | grep /Users/
Le champ est un tampon de taille fixe : une chaîne plus courte laisse la fin de l'ancienne derrière son zéro ; on
l'écrase d'abord en entier, puis on le vide.
"""
import bpy


def save_blend(path):
    """Enregistre le .blend (compressé, chemins relatifs, sans copie .blend1) sans dossier personnel dedans."""
    for sc in bpy.data.screens:
        for area in sc.areas:
            for sp in area.spaces:
                if sp.type == "FILE_BROWSER" and sp.params:
                    sp.params.directory = b"/" * 1000
                    sp.params.directory = b"//"
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=path, compress=True, relative_remap=True)
