<#
  publish.ps1 — publie une nouvelle version de NOUR sur le dépôt public GitHub.

  Exemples :
    .\publish.ps1 -VersionCode 11 -VersionName "2.8" `
      -Apk "..\Nour-2.8-direct.apk" `
      -Notes "Corrections et améliorations."

  La première exécution crée le dépôt public (s'il n'existe pas), pousse les
  fichiers et crée la release. L'application installée lit alors update.json
  via :  https://github.com/<compte>/nour-releases/releases/latest/download/update.json
#>
param(
  [Parameter(Mandatory = $true)][int]$VersionCode,
  [Parameter(Mandatory = $true)][string]$VersionName,
  [Parameter(Mandatory = $true)][string]$Apk,
  [string]$Notes = "Nouvelle version de NOUR.",
  [string]$RepoName = "nour-releases",
  [string]$Gh = "$env:LOCALAPPDATA\Tools\gh\bin\gh.exe"
)

$ErrorActionPreference = "Continue"
Set-Location $PSScriptRoot

if (-not (Test-Path $Gh)) {
  $Gh = (Get-Command gh -ErrorAction SilentlyContinue).Source
  if (-not $Gh) { throw "gh introuvable. Installe GitHub CLI ou passe -Gh <chemin gh.exe>." }
}

# 1. Compte connecté
& $Gh auth status *> $null
if ($LASTEXITCODE -ne 0) { throw "Non connecté à GitHub. Lance : gh auth login --web" }
$owner = (& $Gh api user --jq .login).Trim()
Write-Host "Compte GitHub : $owner" -ForegroundColor Cyan

# 2. APK source + hash
$apkItem = Get-Item $Apk
$apkName = $apkItem.Name
$sha = (Get-FileHash $apkItem.FullName -Algorithm SHA256).Hash.ToLower()
Write-Host "APK : $apkName ($([math]::Round($apkItem.Length / 1MB, 1)) Mo) SHA-256 $sha"

# 3. Manifeste update.json
$tag = "v$VersionName"
$apkUrl = "https://github.com/$owner/$RepoName/releases/download/$tag/$apkName"
$manifest = [ordered]@{
  versionCode = $VersionCode
  versionName = $VersionName
  url         = $apkUrl
  sha256      = $sha
  notes       = $Notes
}
$utf8 = New-Object System.Text.UTF8Encoding($false)
[IO.File]::WriteAllText((Join-Path $PWD "update.json"), ($manifest | ConvertTo-Json -Depth 4), $utf8)
Copy-Item $apkItem.FullName $apkName -Force

# 4. Dépôt (créé au premier lancement)
& $Gh repo view "$owner/$RepoName" 2>$null 1>$null
if ($LASTEXITCODE -ne 0) {
  Write-Host "Création du dépôt public $owner/$RepoName ..." -ForegroundColor Yellow
  & $Gh repo create "$owner/$RepoName" --public --description "NOUR - application Android (Coran, horaires de priere, Qibla, hadiths). Canal direct." --disable-wiki
  if ($LASTEXITCODE -ne 0) { throw "Création du dépôt impossible." }
}

# 5. Commit + push de la branche main
if (-not (Test-Path ".git")) {
  git init | Out-Null
  git branch -M main
}
git config user.name $owner
git config user.email "$owner@users.noreply.github.com"
& $Gh auth setup-git
git add -A
git commit -m "NOUR $VersionName (versionCode $VersionCode)" 2>$null
if ($LASTEXITCODE -ne 0) { Write-Host "Rien de nouveau à committer." }
git remote remove origin 2>$null
git remote add origin "https://github.com/$owner/$RepoName.git"
git push -u origin main --force

# 6. Release GitHub avec APK + update.json
& $Gh release view $tag *> $null
if ($LASTEXITCODE -eq 0) {
  Write-Host "Release $tag existe déjà : mise à jour des fichiers." -ForegroundColor Yellow
  & $Gh release upload $tag "$apkName" "update.json" --clobber
} else {
  & $Gh release create $tag "$apkName" "update.json" --title "NOUR $VersionName" --notes $Notes
}
if ($LASTEXITCODE -ne 0) { throw "Publication de la release impossible." }

Write-Host ""
Write-Host "Publié : https://github.com/$owner/$RepoName/releases/tag/$tag" -ForegroundColor Green
Write-Host "Manifeste : https://github.com/$owner/$RepoName/releases/latest/download/update.json"
Write-Host "APK       : $apkUrl"
