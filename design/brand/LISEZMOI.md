# 2048 · kit logo (piste AB2 Fusion + Swipe)

Couleurs : Encre #1D2340 · Corail fusion #FF5A36 · Crème #F6F2EA

- `2048-symbole-*.svg` : symbole en couleur, sur fond sombre, noir, blanc, et petite taille (sans traits)
- `2048-logo-horizontal*.svg`, `2048-logo-empile.svg` : logo avec le nom
- `app-icon/` : iOS 1024, Play Store 512, Android adaptive (premier plan + fond), favicon.ico
- `2048-guide.png` : planche de règles d'usage

Note : les chiffres « 2048 » sont dessinés en traits SVG (stroke). Avant impression, convertis-les en contours (Illustrator : Objet > Tracé > Vectoriser le contour).

## Flutter (flutter_launcher_icons)
```yaml
flutter_launcher_icons:
  android: true
  ios: true
  image_path: "assets/icon/ios-1024.png"
  adaptive_icon_background: "#1D2340"
  adaptive_icon_foreground: "assets/icon/android-adaptive-foreground.png"
  remove_alpha_ios: true
```
