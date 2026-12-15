"""Texte d'un document déposé : PDF (texte intégré), image (reconnaissance optique si Tesseract est
installé), ou texte brut. Tout se fait sur le PC, sans réseau. Sans l'outil nécessaire, le texte
est vide et le document part dans « à vérifier »."""

import shutil
import subprocess
from pathlib import Path

EXTENSIONS_PDF = {".pdf"}
EXTENSIONS_IMAGE = {".jpg", ".jpeg", ".png", ".tif", ".tiff", ".webp"}
EXTENSIONS_TEXTE = {".txt"}
EXTENSIONS = EXTENSIONS_PDF | EXTENSIONS_IMAGE | EXTENSIONS_TEXTE


def texte_pdf(chemin: Path) -> str:
    """Texte intégré d'un PDF, par pypdf ; vide pour un PDF scanné sans texte ou sans pypdf."""
    try:
        from pypdf import PdfReader  # noqa: PLC0415 (facultatif)
    except ImportError:
        return ""
    try:
        return "\n".join(page.extract_text() or "" for page in PdfReader(str(chemin)).pages)
    except Exception:  # noqa: BLE001 (PDF abîmé ou protégé : il ira dans « à vérifier »)
        return ""


def texte_image(chemin: Path) -> str:
    """Texte d'une photo par Tesseract en français, s'il est installé ; vide sinon."""
    tesseract = shutil.which("tesseract")
    if tesseract is None:
        return ""
    try:
        resultat = subprocess.run(
            [tesseract, str(chemin), "stdout", "-l", "fra"],
            capture_output=True,
            text=True,
            timeout=120,
            check=False,
        )
    except (OSError, subprocess.TimeoutExpired):
        return ""
    return resultat.stdout if resultat.returncode == 0 else ""


def texte(chemin: Path) -> str:
    """Texte du document selon son extension ; vide pour un format inconnu."""
    extension = chemin.suffix.lower()
    if extension in EXTENSIONS_PDF:
        return texte_pdf(chemin)
    if extension in EXTENSIONS_IMAGE:
        return texte_image(chemin)
    if extension in EXTENSIONS_TEXTE:
        return chemin.read_text(encoding="utf-8", errors="replace")
    return ""
