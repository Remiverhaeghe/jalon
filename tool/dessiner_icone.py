"""Dessine l'icône de Jalon : le cadran des échéances, avec ses trois formes.

Écrit assets/icon/icon.png (fond bleu nuit, pour les anciens Android) et
assets/icon/foreground.png (transparent, pour l'icône adaptative). Lancer :
python3 tool/dessiner_icone.py
"""

import math
from pathlib import Path

from PIL import Image, ImageDraw

SIZE = 1024
SCALE = 3  # dessin trois fois plus grand, réduit ensuite pour lisser les bords
NIGHT = (15, 27, 45, 255)
TRACK = (34, 52, 79, 255)
BRASS = (224, 178, 74, 255)
TEAL = (68, 194, 178, 255)
SKY = (142, 184, 255, 255)
TEXT = (234, 240, 247, 255)


def polar(pCenter, pRadius, pDegrees):
    """Point à pDegrees depuis le haut, dans le sens des aiguilles d'une montre."""

    vAngle = math.radians(pDegrees - 90)

    return (
        pCenter + pRadius * math.cos(vAngle),
        pCenter + pRadius * math.sin(vAngle),
    )


def draw_dial(pDraw, pCenter, pRadius):
    """Anneau du cadran, arc de laiton et une échéance de chaque famille."""

    vWidth = pRadius * 0.16
    box = [pCenter - pRadius, pCenter - pRadius, pCenter + pRadius, pCenter + pRadius]
    pDraw.ellipse(box, outline=TRACK, width=int(vWidth))
    # Arc des 60 jours déjà écoulés : du haut jusqu'à 100 degrés
    pDraw.arc(box, start=-90, end=10, fill=BRASS, width=int(vWidth))
    vDot = pRadius * 0.2
    # Abonnement : rond
    x, y = polar(pCenter, pRadius, 100)
    pDraw.ellipse([x - vDot, y - vDot, x + vDot, y + vDot], fill=BRASS)
    # Entretien : losange
    x, y = polar(pCenter, pRadius, 215)
    pDraw.polygon([(x, y - vDot * 1.3), (x + vDot * 1.3, y), (x, y + vDot * 1.3), (x - vDot * 1.3, y)], fill=TEAL)
    # Garantie : carré
    x, y = polar(pCenter, pRadius, 300)
    pDraw.rectangle([x - vDot, y - vDot, x + vDot, y + vDot], fill=SKY)
    # Aiguille : du centre vers la prochaine échéance
    x, y = polar(pCenter, pRadius * 0.62, 100)
    pDraw.line([(pCenter, pCenter), (x, y)], fill=TEXT, width=int(vWidth * 0.55))
    vHub = pRadius * 0.1
    pDraw.ellipse([pCenter - vHub, pCenter - vHub, pCenter + vHub, pCenter + vHub], fill=TEXT)


def render(pBackground, pRadiusShare):
    vSide = SIZE * SCALE
    vImage = Image.new("RGBA", (vSide, vSide), pBackground)
    draw_dial(ImageDraw.Draw(vImage), vSide / 2, vSide * pRadiusShare)

    return vImage.resize((SIZE, SIZE), Image.LANCZOS)


def main():
    vFolder = Path(__file__).resolve().parent.parent / "assets" / "icon"
    vFolder.mkdir(parents=True, exist_ok=True)
    render(NIGHT, 0.34).save(vFolder / "icon.png")
    # Icône adaptative : seuls les 66 % centraux restent visibles, le cadran y tient
    render((0, 0, 0, 0), 0.26).save(vFolder / "foreground.png")


if __name__ == "__main__":
    main()
