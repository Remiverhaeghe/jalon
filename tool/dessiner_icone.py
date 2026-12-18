"""Dessine l'icône de Jalon : une borne kilométrique à chapeau laiton, un « J » gravé.

La borne est décrite dans un carré de 100 sur 100, le même que celui de BorneMark
(lib/ui/borne_mark.dart) et de l'en-tête des PDF, pour que les trois restent pareils.
Écrit assets/icon/icon.png (fond bleu nuit, pour les anciens Android),
assets/icon/foreground.png (transparent, pour l'icône adaptative) et les icônes de la
version web. Lancer : python3 tool/dessiner_icone.py
"""

import math
from pathlib import Path

from PIL import Image, ImageDraw

SIZE = 1024
SCALE = 8  # dessin huit fois plus grand, réduit ensuite pour des bords lisses
NIGHT = (15, 27, 45, 255)
BRASS = (224, 178, 74, 255)
TEAL = (68, 194, 178, 255)
STONE = (234, 240, 247, 255)

# Borne dans le carré de 100 : corps de 30 à 70, dôme de rayon 20 centré en (50, 44),
# chapeau jusqu'à 50, pied à 84, socle de 22 à 78 ; « J » de trait 7.
BODY_LEFT, BODY_RIGHT, DOME_Y, CAP_Y, FOOT_Y = 30, 70, 44, 50, 84
J_X, J_TOP, J_BOTTOM, J_RADIUS, J_STROKE = 57, 55, 69, 7, 7


def _dome(pCx, pCy, pRadius, pBottom, pSteps=720):
    """Contour fermé d'un dôme : demi-cercle du haut puis côtés droits jusqu'à pBottom."""

    vPoints = [
        (
            pCx - pRadius * math.cos(math.pi * vStep / pSteps),
            pCy - pRadius * math.sin(math.pi * vStep / pSteps),
        )
        for vStep in range(pSteps + 1)
    ]

    return [*vPoints, (pCx + pRadius, pBottom), (pCx - pRadius, pBottom)]


def _stroke(pDraw, pPath, pWidth, pFill):
    """Trait épais à bouts ronds le long des points pPath, posé disque après disque pour un bord
    régulier (le trait épais de PIL dessine des angles et des arcs inégaux)."""

    vRadius = pWidth / 2
    for (vX0, vY0), (vX1, vY1) in zip(pPath, pPath[1:]):
        vSteps = max(1, int(math.hypot(vX1 - vX0, vY1 - vY0) / 2))
        for vStep in range(vSteps + 1):
            x = vX0 + (vX1 - vX0) * vStep / vSteps
            y = vY0 + (vY1 - vY0) * vStep / vSteps
            pDraw.ellipse([x - vRadius, y - vRadius, x + vRadius, y + vRadius], fill=pFill)


def draw_borne(pDraw, pLeft, pTop, pSide):
    """Borne dessinée dans le carré de côté pSide dont le coin haut gauche est (pLeft, pTop)."""

    def p(x, y):
        return (pLeft + x * pSide / 100, pTop + y * pSide / 100)

    def u(v):
        return v * pSide / 100

    vCx, vCy = p((BODY_LEFT + BODY_RIGHT) / 2, DOME_Y)
    vRadius = u((BODY_RIGHT - BODY_LEFT) / 2)
    # Corps blanc : dôme et côtés jusqu'au pied
    pDraw.polygon(_dome(vCx, vCy, vRadius, p(0, FOOT_Y)[1]), fill=STONE)
    # Chapeau laiton : le même dôme, arrêté à CAP_Y
    pDraw.polygon(_dome(vCx, vCy, vRadius, p(0, CAP_Y)[1]), fill=BRASS)
    # « J » : jambage puis crochet en demi-cercle vers la gauche, en un seul trait
    vPath = [p(J_X, J_TOP), p(J_X, J_BOTTOM)]
    vHookX, vHookY = p(J_X - J_RADIUS, J_BOTTOM)
    for vStep in range(1, 181):
        vAngle = math.pi * vStep / 180
        vPath.append(
            (vHookX + u(J_RADIUS) * math.cos(vAngle), vHookY + u(J_RADIUS) * math.sin(vAngle))
        )
    _stroke(pDraw, vPath, u(J_STROKE), NIGHT)
    # Socle turquoise
    pDraw.rounded_rectangle([*p(22, FOOT_Y), *p(78, FOOT_Y + 5)], radius=u(2.5), fill=TEAL)


def render(pSize, pBackground, pShare):
    """Image carrée de pSize, la borne occupant pShare du côté, centrée."""

    vSide = pSize * SCALE
    vImage = Image.new("RGBA", (vSide, vSide), pBackground)
    vBox = vSide * pShare
    draw_borne(ImageDraw.Draw(vImage), (vSide - vBox) / 2, (vSide - vBox) / 2, vBox)

    return vImage.resize((pSize, pSize), Image.LANCZOS)


def main():
    vRoot = Path(__file__).resolve().parent.parent
    vIcons = vRoot / "assets" / "icon"
    vIcons.mkdir(parents=True, exist_ok=True)
    render(SIZE, NIGHT, 1.0).save(vIcons / "icon.png")
    # Icône adaptative : seuls les 66 % centraux restent visibles, la borne y tient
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
