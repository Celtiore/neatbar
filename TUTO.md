# NeatBar — mode d'emploi

## Choisir les icônes à masquer

Ouvre les réglages (clic droit sur la chope, **Réglages de NeatBar…**). Dans **Apps** :

- éteins l'interrupteur des apps et des icônes système à masquer ;
- clique sur **Appliquer**.

Une app se masque en entier, avec toutes ses icônes. La recherche filtre la liste ; les apps non
lancées sont repliées en bas.

## La chope

| Geste | Effet |
|---|---|
| Clic | ouvre le panneau des icônes masquées, sous la barre |
| ⌥-clic | réaffiche les icônes masquées dans la barre, puis les remasque |
| Clic droit | menu : réglages, relancer la barre des menus, quitter |

La chope est **vide** quand tout est rangé, **pleine** quand les icônes sont réaffichées dans la
barre. Pour la déplacer, maintiens **⌘** et glisse-la.
À la première installation, elle se place tout à droite, avant les icônes de macOS.

## Le panneau

Un clic sur une icône **ouvre l'application** (ou la ramène au premier plan) ; elle reste masquée.
Pour une icône système, le clic ouvre sa page de réglages (ou l'app Météo). Seules les apps en cours
d'exécution apparaissent dans le panneau.

## Réglages généraux

- **Panneau sous la barre** : désactivé, un clic réaffiche les icônes dans la barre (et ⌥-clic ouvre
  le panneau).
- **Afficher au survol** (désactivé par défaut) : poser le pointeur sur la moitié droite de la barre
  ouvre le panneau, ou réaffiche les icônes si le panneau est désactivé. S'éloigner referme le panneau ;
  un clic sur la chope le garde ouvert.
- **Remasquer automatiquement** : délai de 1 à 60 secondes après un réaffichage dans la barre.
- **Espacement des icônes** : pris en compte après une fermeture de session.
- **Démarrage, Dock, thème**.

## Limites connues

- L'horloge et le Centre de contrôle restent toujours affichés.
- Spotlight, Saisie de texte, Time Machine et Météo peuvent être masqués et remis, mais pas ajoutés
  à la barre : cela se fait dans **Réglages Système, Barre des menus**.
- Masquer Time Machine retire aussi les autres icônes du même programme de macOS, dont VPN.
- « Concentration », « Recopie de l'écran », « Moniteur » et « Minuteur » peuvent être en
  « Afficher si actif » : leur interrupteur est allumé sans icône visible.
- Sur un écran à encoche, macOS range les icônes en trop derrière « « » : ce rangement est le sien.
- Quitter NeatBar ne réaffiche rien.

## Si la barre ne réagit plus

Clic droit sur la chope, **Relancer la barre des menus**. Avant chaque modification de la liste des
apps, NeatBar en garde une copie dans `~/Library/Application Support/NeatBar/Sauvegardes/`.
