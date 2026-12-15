# Choix des cartes et des bibelots

## Ce que montre la série de référence

La série `build/balance/release-final.csv` précède ces changements. Elle couvre 805 expéditions en Mythique, 35 par légendaire, avec le bot `human`, tous les talents du profil, les trois chapitres terminés, les boss mixtes et la graine 944. Sur 89 686 cartes proposées en récompense ordinaire, aucune n'appartenait à une autre classe. Le bot en a accepté 27 728.

On additionne les compteurs par identifiant de carte avant de diviser les prises par les offres. Chaque carte d'un choix de trois compte pour une offre. Les dix plus faibles taux de sélection sont les suivants.

| Carte | Prises / offres | Jouées / piochées | Note de base avant → après |
|---|---:|---:|---:|
| Relief Guard | 3 / 295 | 8 / 15 | 3 → 9 |
| Arcane Explosion | 7 / 361 | 44 / 64 | 5 |
| One Two | 7 / 346 | 40 / 57 | 3 → 9 |
| Long Measure | 7 / 341 | 42 / 63 | 3 → 9 |
| Hot Streak | 9 / 310 | 30 / 42 | 3 |
| Volley | 11 / 333 | 101 / 138 | 3 |
| Turn Back | 15 / 336 | 76 / 113 | 3 → 6 |
| Bell of Rime | 16 / 355 | 85 / 106 | 3 → 6 |
| Lock and Load | 15 / 300 | 111 / 123 | 3 |
| Holy Nova | 17 / 338 | 98 / 166 | 4 |

Les compteurs de pioche et de jeu couvrent tous les combats, quelle que soit la provenance de la carte. Un exemplaire peut participer à plusieurs combats. Une prise rare donne peu de données et ces compteurs ne mesurent ni la préférence de vrais joueurs ni l'effet sur la victoire.

## Décisions

**Corriger le choix du bot.** 19 des 20 rares de chapitre héritaient de la note par défaut de 3. Le guerrier donnait entre 8,5 et 9,5 à ses six rares ordinaires. Même en Protection, le bot n'a pris Relief Guard qu'une fois sur 96 propositions, alors qu'elle donne 9 Absorb et 2 Rage pour 1 mana.

`Sim/run.lua` donne aux rares de chapitre sans note la médiane des rares ordinaires déjà notées de leur classe. Les cartes de quête et les variantes restent exclues du calcul. Chaque classe fournit six références. Les médianes valent 4,25 pour le voleur, 4,5 pour le chasseur, 4,75 pour le démoniste, 5,75 pour le prêtre, 6 pour le druide et le mage et 9 pour le guerrier. Major Soulstone conserve sa note explicite de 5.

Cette estimation sert aussi aux achats, améliorations et retraits qui consultent la note de base. Les conseils propres à l'épique du deck, la préférence pour les nouveautés et le hasard du bot continuent de jouer. Pour mesurer l'effet des règles sur les victoires, garder la même version du bot des deux côtés d'une comparaison.

**Garder les dégâts et soins actuels.** Arcane Explosion vaut surtout contre les groupes. Hot Streak dépend des enchaînements Feu. Mesurer ces cartes avec des combats et des decks adaptés avant de les renforcer. Chez le guerrier, la correction ciblée consiste à faire participer Long Measure et One Two à l'alternance de Fureur.

**Distinguer deux récompenses rares de Westfall.** Le choix repose sur leurs effets, car la série de référence ne comptait aucune offre de bibelot.

* Lookout's Spyglass fait piocher une carte de plus aux tours 2 et 4. La seconde pioche récompense les combats qui durent. Harvest Golem Cog conserve l'avantage d'offrir ses deux cartes dès l'ouverture.
* Smuggler's Lantern ajoute une carte au mana du tour 3 pour donner plus de choix au moment de le dépenser. Brilliant Mana Oil accordait déjà le même bonus de mana, puis le répétait tous les trois tours. Les deux effets se cumulent au tour 3 et seule l'huile revient au tour 6.

## Refaire le contrôle

Depuis la racine de l'addon, lancer les vérifications ciblées et générer un nouveau fichier sans écraser la référence.

```sh
lua5.1 Sim/tests_audit.lua
luajit Sim/tests_audit.lua
python3 tools/profiles.py mythic --runs 35 --seed 944 --bosses mixed --output build/balance/audit-cartes.csv
```

`Sim/profiles.lua` conserve les colonnes du CSV et sépare désormais les sources.

| Source | Compteurs |
|---|---|
| Récompenses ordinaires | `offered`, `picked` |
| Choix du bibelot de départ | `startRelicOffered`, `startRelicPicked` |
| Cartes du marchand, neutres et épiques comprises | `shopCardOffered`, `shopCardAffordable`, `shopCardBought` |
| Bibelots du marchand | `shopRelicOffered`, `shopRelicAffordable`, `shopRelicBought` |

Chaque étal compte une seule fois. `Affordable` compare le prix de chaque objet à l'or disponible à l'entrée, avant tout retrait ou achat. Les achats se partagent cet or. Le bot prend le premier bibelot proposé au départ et le premier qu'il peut payer au magasin. Les compteurs de bibelots renseignent donc surtout sur l'ordre des offres et le budget. Les rencontres, les gains automatiques et les choix de boss demandent une analyse séparée.
