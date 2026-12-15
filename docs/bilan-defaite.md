# Bilan de défaite

Après le combat perdu, **See the summary** mène au bilan d'expédition habituel. Le bouton **Review defeat** ouvre les détails à la demande. **Back to results** ramène aux gains et déblocages. L'atterrissage ferme la fenêtre sans perdre l'accès à ce dernier bilan pendant la session. Le retour au choix de classe l'efface. Il n'y a pas de bouton après une victoire ou un abandon.

## Ce que montre le panneau

| Section | Lecture |
|---|---|
| Damage taken | Les quatre derniers impacts positifs reçus par le personnage dans le combat fatal, du plus ancien au plus récent. Le dernier est surligné. Le titre précise le nombre de PV avant ce coup et les dégâts excédentaires. Chaque ligne indique le tour, l'origine connue et les dégâts après absorption, y compris les dégâts excédentaires. La part absorbée apparaît en bleu. |
| Your actions | Dernier tour du combat où le joueur a engagé au moins une carte, un sort ou une potion. Le numéro de ce tour reste visible si la défaite survient au début du suivant. La cible est affichée quand elle est connue, avec le coût réel en mana. Cinq actions par page, jusqu'aux 32 dernières, ouverture sur la dernière page. |
| Most played | Cinq cartes les plus jouées sur l'expédition. Les paliers d'une même carte se cumulent. L'identifiant de la variante en combat distingue par exemple Living Bark de Wild Bond. Les égalités sont départagées par identifiant. Les rejouements automatiques, sorts et potions restent hors du classement. |
| Légendaire | Nombre de lancers du sort de la voie et de cartes transformées par cette légendaire qui ont été jouées. Les variantes alternées du Bosquet sont incluses. Sans légendaire, le panneau donne le total des cartes jouées et des potions utilisées. |
| Bosquet | Total des PV effectivement rendus aux compagnons sur l'expédition et noms des compagnons morts dans la zone actuelle. Les places indisponibles d'un groupe prêté pour une quête sont exclues. |

Un coup absorbé en totalité peut apparaître avec zéro dégât. Le nom de l'action vient de l'attaque exécutée ou de la réaction héroïque annoncée, jamais d'une intention future. Les pertes de PV directes, les coûts en vie et les dégâts périodiques ont leur propre libellé quand leur origine est identifiée. En mythique, **Dread Ward** désigne les PV perdus à la fin du tour si la garde est restée en place.

## Cycle de vie

- Le contrôleur active `exp.review` au départ et à la reprise. Une ancienne partie dépourvue de compteurs affiche **Since resuming** si elle avait déjà engagé un combat.
- `Core/Defeat.lua` lit les événements produits par le moteur. `Controller.act` lui confie les lots du combat en cours avant de les effacer. `Expedition.endFight` collecte le dernier lot, y compris en cas de mort dès les effets d'ouverture. La simulation ordinaire laisse le suivi désactivé. Les copies de prévision silencieuses sont ignorées.
- La sauvegarde en cours contient les compteurs par identifiant, les quatre impacts et les actions bornées d'un seul tour. Le bilan ne conserve aucune référence vers les instances du combat. Il ne modifie ni les tirages, ni le format de rejeu, ni le journal permanent.
- La vue `UI/DefeatView.lua` construit son panneau à la première consultation. Seul le bilan de fin en mémoire donne accès aux détails après l'archivage. Un rechargement du client à ce stade les efface.

## Vérification

```sh
lua5.1 Sim/tests_defeat.lua
luajit Sim/tests_defeat.lua
luajit Sim/ui_harness.lua 1 build/snap
```

Le scénario `Sim/ui_defeat.lua` contrôle les boutons, le rechargement en combat, la pagination, les compteurs et les transitions. Les aperçus portent les noms `defeat-end.svg` et `defeat-review.svg`. Vérifier en vol la lisibilité des noms longs, la réouverture après atterrissage et le retour aux résultats avec des points de talent à dépenser.
