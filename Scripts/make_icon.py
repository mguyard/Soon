#!/usr/bin/env python3
"""Assemble l'icône de Soon à partir des fichiers sources de Packaging/Icon :

- Layers/*.svg : les calques Icon Composer (1024 × 1024, déjà positionnés) ;
- AppIcon.svg / AppIcon-dark.svg : la version à plat, claire et sombre (README).

Produit :
- Packaging/AppIcon.icon : le paquet Icon Composer (Liquid Glass) ;
- Packaging/Icon/AppIcon-1024.png : la version à plat en PNG ;
- Packaging/AppIcon.icns : l'icône classique, toujours incluse en secours.

Dessin (variante « Tout le monde est là ») : la carte de la prochaine réunion, inclinée de -6°,
avec ses participants et une barre orange presque pleine, sur un dégradé bleu → violet (palette
de Recto). Aucun texte ni chiffre. Détail des calques : docs/ICON.md.
"""
import json, pathlib, shutil, subprocess, tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
ICON = ROOT / "Packaging" / "Icon"
LAYERS = ICON / "Layers"
PACKAGE = ROOT / "Packaging" / "AppIcon.icon"
ICNS = ROOT / "Packaging" / "AppIcon.icns"


def color(hex_value, alpha=1.0):
    r, g, b = (int(hex_value[i:i + 2], 16) / 255 for i in (1, 3, 5))
    return f"srgb:{r:.5f},{g:.5f},{b:.5f},{alpha:.5f}"


# Dégradé du haut à gauche vers le bas à droite.
DIAGONAL = {"start": {"x": 0.0, "y": 0.0}, "stop": {"x": 1.0, "y": 1.0}}

# Groupes du premier plan vers le fond.
ICON_JSON = {
    "fill-specializations": [
        {"value": {"linear-gradient": [color("#5B8CFF"), color("#8B5CF6")], "orientation": DIAGONAL}},
        {"appearance": "dark",
         "value": {"linear-gradient": [color("#1E2C66"), color("#3B1F6E")], "orientation": DIAGONAL}},
    ],
    "groups": [
        {
            # La barre orange : l'élément mis en avant, seule dans son groupe pour ses reflets.
            "name": "Progress",
            "layers": [{"image-name": "04-progress.svg", "name": "progress", "glass": True}],
            "lighting": "individual",
            "shadow": {"kind": "layer-color", "opacity": 0.5},
            "specular": True,
            "translucency": {"enabled": True, "value": 0.15},
        },
        {
            "name": "Card",
            "layers": [
                {"image-name": "03-content.svg", "name": "content", "glass": False},
                {"image-name": "02-card.svg", "name": "card", "glass": True},
            ],
            "lighting": "combined",
            "shadow": {"kind": "neutral", "opacity": 0.5},
            "specular": True,
            # Translucidité faible : la carte reste bien blanche.
            "translucency": {"enabled": True, "value": 0.05},
        },
        {
            # Lignes de fond : leur opacité est dans le SVG, sans effet de verre.
            "name": "Lines",
            "layers": [{"image-name": "01-lines.svg", "name": "lines", "glass": False}],
            "lighting": "combined",
            "shadow": {"kind": "none", "opacity": 0.5},
            "specular": False,
        },
    ],
    "supported-platforms": {"circles": ["watchOS"], "squares": "shared"},
}


def render_png(svg_path, out, size=1024):
    subprocess.run(["sips", "-s", "format", "png", "-z", str(size), str(size), str(svg_path), "--out", str(out)],
                   check=True, capture_output=True)


def make_icns():
    """Icône classique : la version à plat rendue à chaque taille, puis iconutil."""
    with tempfile.TemporaryDirectory() as tmp:
        tmp = pathlib.Path(tmp)
        big = tmp / "AppIcon-1024.png"
        render_png(ICON / "AppIcon.svg", big)
        iconset = tmp / "AppIcon.iconset"
        iconset.mkdir()
        for size in (16, 32, 128, 256, 512):
            for factor in (1, 2):
                pixels = size * factor
                name = f"icon_{size}x{size}{'@2x' if factor == 2 else ''}.png"
                subprocess.run(["sips", "-z", str(pixels), str(pixels), str(big), "--out", str(iconset / name)],
                               check=True, capture_output=True)
        subprocess.run(["iconutil", "-c", "icns", str(iconset), "-o", str(ICNS)], check=True)
        shutil.copy(big, ICON / "AppIcon-1024.png")


def main():
    layers = sorted(LAYERS.glob("*.svg"))
    expected = {layer["image-name"] for group in ICON_JSON["groups"] for layer in group["layers"]}
    missing = expected - {path.name for path in layers}
    if missing:
        raise SystemExit(f"Calques manquants dans {LAYERS.relative_to(ROOT)} : {', '.join(sorted(missing))}")
    if PACKAGE.exists():
        shutil.rmtree(PACKAGE)
    (PACKAGE / "Assets").mkdir(parents=True)
    for path in layers:
        if path.name in expected:
            shutil.copy(path, PACKAGE / "Assets" / path.name)
    (PACKAGE / "icon.json").write_text(json.dumps(ICON_JSON, indent=2) + "\n", encoding="utf-8")
    make_icns()
    print("Paquet :", PACKAGE.relative_to(ROOT), f"({len(expected)} calques)")
    print("Icônes :", (ICON / "AppIcon-1024.png").relative_to(ROOT), ",", ICNS.relative_to(ROOT))


if __name__ == "__main__":
    main()
