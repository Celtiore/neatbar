# NeatBar

NeatBar range la barre des menus de macOS : tu choisis les icônes à masquer, une chope les garde à
portée de clic, et le nombre d'écrans ou leur largeur n'y change rien.

![La barre des menus : tout affiché, puis rangée avec NeatBar](docs/captures/barre.png)

![Le panneau des icônes masquées, sous la barre](docs/captures/panneau.png)

<p>
  <img src="docs/captures/fenetre.png" width="32%" alt="Le choix des icônes à masquer">
  <img src="docs/captures/general.png" width="32%" alt="Les réglages généraux">
  <img src="docs/captures/apropos.png" width="32%" alt="La page À propos">
</p>

## Ce que fait NeatBar

- Masque les apps de ton choix (toutes leurs icônes à la fois) et les icônes système : Wi-Fi,
  Bluetooth, Batterie, Son, Spotlight, Time Machine, Météo, etc.
- **Clic sur la chope** : un panneau sous la barre ; un clic y ouvre l'application.
- **⌥-clic** : les icônes reviennent dans la barre, puis se remasquent.
- Au choix, les icônes masquées s'ouvrent aussi **au survol** de la barre des menus.
- Ouverture avec la session, thème clair ou sombre, espacement des icônes.

L'horloge et le Centre de contrôle restent toujours affichés. Le détail et les limites sont dans le
[mode d'emploi](TUTO.md).

## Prérequis

**macOS 14 ou plus récent.** NeatBar s'appuie sur des réglages de macOS **non documentés**, **essayés
uniquement sur macOS 27** : sur une version antérieure le masquage peut ne pas fonctionner, et une mise
à jour de macOS peut le casser. Avant chaque modification de la liste des
apps, NeatBar en garde une copie dans `~/Library/Application Support/NeatBar/Sauvegardes/`.

## Installation

1. Télécharge le DMG depuis la page **Releases**.
2. Glisse **NeatBar** dans **Applications**, puis ouvre-la.
3. Accorde l'accès complet au disque (ci-dessous), puis relance NeatBar.

Détails et désinstallation : [docs/INSTALLATION.md](docs/INSTALLATION.md).

## Autorisation demandée

| Autorisation | Pourquoi |
|---|---|
| **Accès complet au disque** | La liste des icônes autorisées dans la barre des menus est un fichier que macOS protège. NeatBar la lit et la modifie. |

Cette autorisation est très large : elle ouvre à l'app l'accès à tes fichiers. NeatBar ne s'en sert
que pour cette liste, et son code ne contient aucun accès réseau ; tu peux le vérifier dans
[Sources/](Sources/).

## Compiler depuis les sources

Il faut Xcode. Le kit de construction est dans `.kit/`.

```bash
./.kit/apps test .     # tests
./.kit/apps build .    # produit build/NeatBar.app
```

Sans certificat local, l'app est signée « ad hoc » : macOS redemandera l'accès complet au disque
après chaque compilation. `./.kit/apps cert .` crée un certificat local qui évite cela. Le projet
Xcode (`NeatBar.xcodeproj`) se régénère avec `./.kit/apps xcode .` (XcodeGen).

## Licence

[MIT](LICENSE) © Celtiore. Fourni tel quel, sans garantie.

NeatBar s'inspire de **Bartender**, un logiciel commercial. C'est une **réécriture indépendante** :
aucun code, aucune image et aucune marque n'y ont été repris. Le nom Bartender appartient à ses
auteurs, et NeatBar n'y est pas affilié.
