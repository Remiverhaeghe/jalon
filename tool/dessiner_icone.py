"""Dessine l'icône de Jalon : la roue en trois arcs (or, turquoise, bleu) et son repère blanc.

La roue est décrite dans un carré de 100 sur 100, le même que celui de BorneMark
(lib/ui/borne_mark.dart) et de l'en-tête des PDF (lib/logic/pdf_borne.dart), pour que les trois
restent pareils. Écrit assets/icon/icon.png (fond bleu nuit, pour les anciens Android),
assets/icon/foreground.png (transparent, pour l'icône adaptative) et les icônes de la
version web. Lancer : python3 tool/dessiner_icone.py
"""

import math
from pathlib import Path

from PIL import Image, ImageDraw

SIZE = 1024
SCALE = 8  # dessin huit fois plus grand, réduit ensuite pour des bords lisses
NIGHT = (15, 27, 45, 255)
TRACK = (34, 52, 79, 255)
GOLD = (224, 178, 74, 255)
TEAL = (68, 194, 178, 255)
BLUE = (142, 184, 255, 255)
STONE = (234, 240, 247, 255)

# Roue dans le carré de 100 : centre (50, 54), rayon 32, trait 11 ; repère blanc en haut.
CX, CY, RADIUS, STROKE = 50, 54, 32, 11
# Arcs en degrés depuis le haut, dans le sens des aiguilles d'une montre
ARCS = [((0.0, 137.5), GOLD), ((145.0, 237.0), TEAL), ((244.5, 301.8), BLUE)]
MARKER = [(50, 10), (56, 21), (44, 21)]


def _sector(pDraw, pCenter, pRadius, pWidth, pFrom, pTo, pFill):
    """Secteur d'anneau à bouts droits, de pFrom à pTo degrés depuis le haut."""

    vInner, vOuter = pRadius - pWidth / 2, pRadius + pWidth / 2
    vSteps = max(2, int(abs(pTo - pFrom) * 2))
    vAngles = [math.radians(pFrom + (pTo - pFrom) * v / vSteps) for v in range(vSteps + 1)]

    def point(pR, pAngle):
        return (pCenter[0] + pR * math.sin(pAngle), pCenter[1] - pR * math.cos(pAngle))

    vPoints = [point(vOuter, vAngle) for vAngle in vAngles]
    vPoints += [point(vInner, vAngle) for vAngle in reversed(vAngles)]
    pDraw.polygon(vPoints, fill=pFill)


def draw_wheel(pDraw, pLeft, pTop, pSide):
    """Roue dessinée dans le carré de côté pSide dont le coin haut gauche est (pLeft, pTop)."""

    def p(x, y):
        return (pLeft + x * pSide / 100, pTop + y * pSide / 100)

    def u(v):
        return v * pSide / 100

    vCenter = p(CX, CY)
    _sector(pDraw, vCenter, u(RADIUS), u(STROKE), 0, 360, TRACK)
    for (vFrom, vTo), vColor in ARCS:
        _sector(pDraw, vCenter, u(RADIUS), u(STROKE), vFrom, vTo, vColor)
    pDraw.polygon([p(x, y) for x, y in MARKER], fill=STONE)


def render(pSize, pBackground, pShare):
    """Image carrée de pSize, la roue occupant pShare du côté, centrée."""

    vSide = pSize * SCALE
    vImage = Image.new("RGBA", (vSide, vSide), pBackground)
    vBox = vSide * pShare
    draw_wheel(ImageDraw.Draw(vImage), (vSide - vBox) / 2, (vSide - vBox) / 2, vBox)

    return vImage.resize((pSize, pSize), Image.LANCZOS)


def main():
    vRoot = Path(__file__).resolve().parent.parent
    vIcons = vRoot / "assets" / "icon"
    vIcons.mkdir(parents=True, exist_ok=True)
    render(SIZE, NIGHT, 1.0).save(vIcons / "icon.png")
    # Icône adaptative : seuls les 66 % centraux restent visibles, la roue y tient
    render(SIZE, (0, 0, 0, 0), 0.62).save(vIcons / "foreground.png")
    vWeb = vRoot / "web"
    render(32, NIGHT, 1.0).save(vWeb / "favicon.png")
    for vSize in (192, 512):
        render(vSize, NIGHT, 1.0).save(vWeb / "icons" / f"Icon-{vSize}.png")
        # Icône masquable : zone sûre de 80 %
        render(vSize, NIGHT, 0.75).save(vWeb / "icons" / f"Icon-maskable-{vSize}.png")
    render(180, NIGHT, 1.0).save(vWeb / "icons" / "apple-touch-icon.png")


if __name__ == "__main__":
    main()
