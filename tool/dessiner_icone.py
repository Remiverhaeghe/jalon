"""Dessine l'icône de Jalon : une borne kilométrique à chapeau laiton, un « J » gravé.

La borne est décrite dans un carré de 100 sur 100, le même que celui de BorneMark
(lib/ui/borne_mark.dart) et de l'en-tête des PDF, pour que les trois restent pareils.
Écrit assets/icon/icon.png (fond bleu nuit, pour les anciens Android),
assets/icon/foreground.png (transparent, pour l'icône adaptative) et les icônes de la
version web. Lancer : python3 tool/dessiner_icone.py
"""

from pathlib import Path

from PIL import Image, ImageDraw

SIZE = 1024
SCALE = 3  # dessin trois fois plus grand, réduit ensuite pour lisser les bords
NIGHT = (15, 27, 45, 255)
BRASS = (224, 178, 74, 255)
TEAL = (68, 194, 178, 255)
STONE = (234, 240, 247, 255)

# Borne dans le carré de 100 : corps de 30 à 70, dôme de rayon 20 centré en (50, 44),
# chapeau jusqu'à 50, pied à 84, socle de 22 à 78 ; « J » de trait 7.
BODY_LEFT, BODY_RIGHT, DOME_Y, CAP_Y, FOOT_Y = 30, 70, 44, 50, 84
J_X, J_TOP, J_BOTTOM, J_RADIUS, J_STROKE = 57, 55, 69, 7, 7


def draw_borne(pDraw, pLeft, pTop, pSide):
    """Borne dessinée dans le carré de côté pSide dont le coin haut gauche est (pLeft, pTop)."""

    def p(x, y):
        return (pLeft + x * pSide / 100, pTop + y * pSide / 100)

    def u(v):
        return v * pSide / 100

    vDome = [*p(BODY_LEFT, DOME_Y - 20), *p(BODY_RIGHT, DOME_Y + 20)]
    # Corps blanc : dôme puis rectangle jusqu'au pied
    pDraw.pieslice(vDome, 180, 360, fill=STONE)
    pDraw.rectangle([*p(BODY_LEFT, DOME_Y), *p(BODY_RIGHT, FOOT_Y)], fill=STONE)
    # Chapeau laiton : le dôme et une bande jusqu'à CAP_Y
    pDraw.pieslice(vDome, 180, 360, fill=BRASS)
    pDraw.rectangle([*p(BODY_LEFT, DOME_Y), *p(BODY_RIGHT, CAP_Y)], fill=BRASS)
    # « J » : jambage puis crochet en demi-cercle vers la gauche
    vStroke = int(u(J_STROKE))
    pDraw.line([p(J_X, J_TOP), p(J_X, J_BOTTOM)], fill=NIGHT, width=vStroke)
    vHook = [*p(J_X - 2 * J_RADIUS, J_BOTTOM - J_RADIUS), *p(J_X, J_BOTTOM + J_RADIUS)]
    pDraw.arc(vHook, 0, 180, fill=NIGHT, width=vStroke)
    vEnd = u(J_STROKE) / 2
    for vX, vY in ((J_X, J_TOP), (J_X - 2 * J_RADIUS, J_BOTTOM)):
        x, y = p(vX, vY)
        pDraw.ellipse([x - vEnd, y - vEnd, x + vEnd, y + vEnd], fill=NIGHT)
    # Socle turquoise
    pDraw.rounded_rectangle([*p(22, FOOT_Y), *p(78, FOOT_Y + 5)], radius=u(2), fill=TEAL)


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
