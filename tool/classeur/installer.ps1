# Lance le classeur automatiquement à l'ouverture de la session Windows, sans fenêtre, en
# surveillant D:\NAS\entree toutes les 60 secondes. À lancer une fois dans PowerShell :
#     powershell -ExecutionPolicy Bypass -File installer.ps1
# Pour l'arrêter définitivement : powershell -ExecutionPolicy Bypass -File installer.ps1 -Retirer

param(
    [string]$Racine = "D:\NAS",
    [int]$Secondes = 60,
    [switch]$Retirer
)

$Nom = "Classeur NAS"
if ($Retirer) {
    Unregister-ScheduledTask -TaskName $Nom -Confirm:$false -ErrorAction SilentlyContinue
    Write-Host "Tâche « $Nom » retirée."
    exit 0
}

$Python = (Get-Command pythonw.exe -ErrorAction SilentlyContinue).Source
if (-not $Python) {
    Write-Host "Python introuvable : installe Python 3.11 ou plus (python.org), coche « Add to PATH », puis relance."
    exit 1
}
# Lecture du texte des PDF ; Tesseract (photos) reste facultatif
& (Join-Path (Split-Path $Python) "python.exe") -m pip install --user --quiet pypdf

New-Item -ItemType Directory -Force -Path (Join-Path $Racine "entree") | Out-Null
$Exemple = Join-Path $PSScriptRoot "classeur.toml.exemple"
$Config = Join-Path $Racine "classeur.toml"
if (-not (Test-Path $Config)) {
    Copy-Item $Exemple $Config
    Write-Host "Configuration créée : $Config (à compléter : noms des personnes, papiers attendus)."
}

$Script = Join-Path $PSScriptRoot "classeur.py"
$Action = New-ScheduledTaskAction -Execute $Python -Argument "`"$Script`" --racine `"$Racine`" --surveiller $Secondes" -WorkingDirectory $PSScriptRoot
$Declencheur = New-ScheduledTaskTrigger -AtLogOn -User $env:USERNAME
$Reglages = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit ([TimeSpan]::Zero) -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 5)
Register-ScheduledTask -TaskName $Nom -Action $Action -Trigger $Declencheur -Settings $Reglages -Description "Range les papiers déposés dans $Racine\entree" -Force | Out-Null
Start-ScheduledTask -TaskName $Nom
Write-Host "Classeur lancé et programmé à chaque ouverture de session. Dépose tes papiers dans $Racine\entree."
