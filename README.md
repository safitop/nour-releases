# NOUR — Releases

Dépôt public de distribution de l'application Android **NOUR** (canal direct, auto-mise à jour).

Le fichier `update.json` à la racine est lu par l'application installée. Chaque nouvelle version :

1. incrémente `versionCode` dans `android/app/build.gradle` ;
2. reconstruit `Nour-X.Y-direct.apk` (release signée) ;
3. crée une *release* GitHub `vX.Y` avec l'APK en pièce jointe ;
4. met à jour `update.json` (versionCode, versionName, url, sha256, notes).

## Téléchargement

- Dernière APK : voir l'onglet **Releases** de ce dépôt.
- SHA-256 publié dans chaque note de version.

## Structure

| Fichier | Rôle |
| --- | --- |
| `update.json` | Manifeste lu par l'application (version, URL de l'APK, SHA-256, notes). |
| `Nour-2.9.1-direct.apk` | APK release signée de la version courante. |
| `publish.ps1` | Script de publication d'une nouvelle version. |

## Vérifier une APK

```powershell
Get-FileHash .\Nour-2.9.1-direct.apk -Algorithm SHA256
```

Le hash doit correspondre à celui de `update.json`.

## Signature

APK signée avec le keystore de release de NOUR (certificat SHA-256
`e3e344f7403ea84bac8a3a06f89bbdbb047779a7784d8cb962ef078ecfe8798d`).
Les mises à jour s'installent par-dessus l'application existante et conservent
les données (favoris, réglages, lectures hors ligne).
