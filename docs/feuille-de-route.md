# Slay the Dragon — feuille de route et décisions de jeu

Ce document suit le développement à partir du 15 décembre 2026. Pour chaque lot, conserver ici les décisions, le résultat des essais et les questions ouvertes. Les contrats Lua et les règles détaillées restent dans les fiches liées.

**État du 15 décembre 2026** — Sept classes, **20 histoires, 60 chapitres et 23 légendaires jouables**. Les [onze nouvelles voies et six approfondissements](#les-voies-de-spécialisation) sont intégrés. [Le Bosquet](#le-bosquet) est la première voie qui fait soigner plusieurs compagnons.

## Ordre de travail

Le [suivi des onze profils de progression](progression.md) couvre les trois difficultés, les gains entre paliers et la première victoire sur un compte en progression. Les mesures plus anciennes restent dans [les profils de référence](profils.md).

La [validation du 17 décembre](progression.md#validation-du-17-décembre-2026) donne 21 moyennes sur 28 dans les cibles et 14 écarts sur 28 au plus à 12 points. La prochaine passe devra observer les premiers départs du Guerrier et du Mage, rapprocher les classes à 24 points sans légendaire et revoir les rencontres de Stranglethorn en Mythique à 6 et 12 points avec légendaire.

| Priorité | Lot | État | Critère de sortie |
|---|---|---|---|
| 1 | Une histoire et une légendaire pour chacune des sept classes | Implémenté, à valider en jeu | Chaque classe peut ouvrir seule l’héroïque, sur un compte neuf, après trois chapitres. |
| 2 | Équilibrage transversal | [Comparaison avec et sans talents](profils.md) | Comparer les sept classes sur les mêmes graines, sur compte neuf puis avancé, en normal et héroïque. Relever les morts par zone, choix de cartes et talents dominants. |
| 3 | Boss héroïques | [Quatorze réactions jouables](heroique.md) | Vérifier en vol que le joueur peut prévoir la réaction et identifier comment la contrer. |
| 4 | Mise en scène | Intégrée et testée hors jeu | Apparition des légendaires, transformation d’objet, introduction des boss, dernière phase de Nefarian, fin d’histoire et sons de rareté. Chaque séquence peut être interrompue par un atterrissage. |
| 5 | Progress | Intégré et testé hors jeu | Garder Cards, Zones et Talents. Ajouter Stories pour les chapitres acquis et Collection pour les découvertes. Laisser les indices sur les objets et le journal en accès volontaire. |
| 6 | Rencontres liées | [15 histoires et 31 suites](rencontres-liees.md) | Chaque suite arrive dans la bonne zone après sauvegarde. Contrôler la fréquence des rencontres et les décisions prises en jeu. |
| 7 | Variété des itinéraires | [Deux boss par zone](boss-alternatifs.md) | Vérifier les cadrages en vol et comparer les défaites par boss. Les passages secrets sont intégrés au lot 12. |
| 8 | Comprendre une défaite | [Bilan facultatif](bilan-defaite.md) | Relire le tour fatal, les cartes fréquentes et les pertes du Bosquet, puis revenir au bilan. |
| 9 | Une légendaire par spécialisation | 23 voies jouables | Vérifier les choix au départ en jeu. Le Druide a cinq voies réparties sur deux récits, les six autres classes en ont trois chacune. |
| 10 | Défi de fin de progression | [Mode mythique](mythique.md) | Garder les talents et la difficulté héroïque existante. Contrôler les écarts entre voies et la lisibilité de la garde. |
| 11 | Équilibrage après le Mythique | [Cartes et bibelots](audit-cartes.md) et [talents](audit-talents.md) | Rejouer les profils à graines constantes et vérifier les voies extrêmes sur une autre série. |
| 12 | Chemins secrets | [Trois passages](chemins-secrets.md) et [quatre reliques](reliques-legendaires.md) | Conserver le combat d'origine si le gardien est refusé. Gagner une seule relique légendaire par campagne. |
| 13 | Diversité locale | [Sept phénomènes et 42 groupes supplémentaires](chemins-secrets.md#diversité-des-combats) | Vérifier les intentions, les défenses de groupe et les rencontres sans répétition sur chaque difficulté. |

## Lot 16 — Première expédition guidée

- [Tutoriel d’Anazdormi](tutoriel.md) intégré au jeu. Les sept classes restent disponibles. La première rencontre permet de jouer une attaque, de se défendre et d’essayer la mécanique de classe avant la riposte.
- Les leçons des autres classes et les découvertes se déclenchent au fil des expéditions. Le bouton « ? » reste accessible après avoir passé le guide. Dès la 0.5.1, les anciens comptes rencontrent aussi Anazdormi au prochain choix de classe. Le refus reste enregistré.
- Les essais hors jeu couvrent les sept classes sur 24 graines chacune, les clics, les reprises et le bilan de défaite. À valider dans Forever, le portrait, les mouvements, les polices et la durée de lecture sur un vrai trajet.

## Correctifs du 16 décembre 2026

- [Maître des griffons](zones/wetlands.md) — Sur les nouvelles expéditions, le vol peut rejoindre toutes les branches deux étapes plus loin. La case apparaît uniquement aux étapes 2 à 5. Aucune des 1 092 apparitions sur 3 500 cartes testées ne bloque le vol pour cause de proximité du boss.
- Les règles de placement et de vol restent celles de la version 0.4.0 pour les expéditions sans marqueur de version du griffon. Les 40 enregistrements témoins de cette version se rejouent sans divergence.
- [Comparaison des légendaires](profils.md#comparer-une-voie-avec-et-sans-légendaire) — Le filtre par voie ajoute le témoin de la bonne spécialisation quand `--without` est demandé.

## Lot 15 — Les histoires des phénomènes

- Une rencontre dans la zone touchée, après la deuxième case visitée. Les [sept scènes et leurs règles](chemins-secrets.md#les-sept-décisions-locales) proposent 14 variantes de combat et 21 dénouements. Les trois modes partagent ces règles. Conserver le phénomène de départ reste gratuit.
- La réponse peut changer le rythme des tours, l’ordre des cartes ou le choix de la cible. À Strangleronce, par exemple, suivre la piste de la panthère récompense le fait de laisser un adversaire en vie à la moitié de ses PV. Déclencher les pièges récompense au contraire la première élimination pendant la phase de jeu.
- L’éclair du bandeau et la carte rappellent la règle. Une phrase sur le butin du boss montre la conséquence du choix pour le personnage rencontré. Les scènes réutilisent les décors et modèles locaux. Vérifier en vol le cadrage des personnages, la lisibilité des trois réponses et le dénouement au-dessus des cartes.
- Les parties en cours conservent leurs règles. Les 46 suites du moteur passent, dont 625 contrôles dédiés aux phénomènes sous Lua 5.1 et LuaJIT. Les 2 243 vérifications d’interface passent hors jeu. Les 21 branches ont également été rejouées dans les trois modes, soit 63 relectures sans divergence.
- [Mesure sur 805 campagnes mythiques](profils.md#les-histoires-des-phénomènes). Le bot a fait 731 choix et vu 681 dénouements. Il remporte 495 campagnes (61,5 %), contre 511 (63,5 %) au lot 14. Avant de modifier les chiffres, observer les décisions du joueur dans les Steppes et à Blackrock.

## Lot 14 — Griffe, Précision et clocher

- **Griffe** garde les dégâts et l'Absorption de Pulverize, même contre une cible seule. Il faut désormais choisir entre protéger le tour en cours et récupérer les PV de Regen au début du prochain tour. Les soins directs restent disponibles. Le jeton de Regen prévient le joueur après le lancement.
- **Précision** récupère 5 PV avec Deadeye Shot à trois crans sur une cible qui possède encore de l’Absorption. Tirer avant de détruire le bouclier devient intéressant. La prévisualisation annonce le soin avant le tir.
- Au **clocher**, en Mythique, la lanterne ajoute 7 dégâts à chaque impact du gardien tant qu’elle reste allumée. La règle est annoncée avant le choix de la relique. Le montant des coups est recalculé après chaque mort.
- L'affiche WANTED reste disponible pour la prochaine élite ordinaire de la zone. Elle ne remplace plus un gardien et ne se cumule plus avec la récompense du clocher.
- [Résultats du contrôle](profils.md#griffe-précision-et-clocher) sur 105 campagnes mythiques par voie, 71 victoires pour la Griffe et 60 pour Précision. Sur la série commune aux 23 voies, le bot a gagné 511 des 805 campagnes mythiques (63,5 %). Les changements de classe concernent les trois modes. Seul le renforcement de la lanterne est réservé au Mythique.
- Le clocher reste très accessible. Le coût net moyen du combat passe de 9,40 à 10,14 PV. Vérifier en vol si la règle de la lanterne et le coût de Pulverize sont lisibles avant d'ajouter de nouvelles mécaniques.

## Lots 11 à 13 — décisions du 15 décembre

- Conserver les 24 points et les 23 voies. Ajuster le rythme de la Griffe, les protections de Précision et Fureur et le bonus de Corruption. Le Démoniste de départ reste inchangé. Précision garde sa visée sur une mort et rembourse un point quand un tir perforant achève sa cible.
- Corriger l'évaluation de 19 cartes rares de quête par le simulateur et mesurer séparément offres, budget et achats. Renforcer Lookout's Spyglass et Smuggler's Lantern à Westfall.
- Montrer le risque et les deux gains possibles avant d'engager le gardien. Le passage emprunte un combat existant après l'étape 2. La durée de la carte reste de huit étapes et les quêtes de classe gardent leur place. En Mythique, un troisième ennemi accompagne le gardien.
- Faire varier une zone par expédition jusque dans le combat de boss. Ajouter 14 ennemis ordinaires et trois gardiens, avec une tactique au survol de chacun. Les groupes hors boss passent de 91 à 133.
- Le [bilan des chemins secrets](profils.md#bilan-des-chemins-secrets) donnait 309/322 en Héroïque et 513/805 en Mythique avant le lot 14 pour le bot à 24 points. Sur deux séries, la Griffe gagnait 58/70, le Bosquet 47/70 et Précision 27/70. La Griffe et Précision restent les deux extrêmes à vérifier.
- En Mythique, les gardiens provoquent 37 défaites en 710 défis. Le clocher a cédé 296 fois sur 297. À la forge, le gardien a remporté 26 des 170 combats. Observer en priorité si les joueurs hésitent à entrer, et s'ils perçoivent ce risque sur la carte.
- Les 45 suites de tests et les 2 204 contrôles d'interface passent hors jeu. Vérifier dans Forever les cadrages des modèles réutilisés, le survol de la couronne et de l'éclair, et la lisibilité des deux récompenses en vol.

## Lots 6 à 8 et 10 — décisions du 15 décembre

- À la demande du joueur, conserver la puissance d’un arbre complet en héroïque. Débloquer le Mythique après une victoire héroïque du compte. Aucun gain de puissance exclusif. L’accès à l’héroïque reste lié à la première légendaire.
- Les rencontres à conséquences font partie de la campagne en cours. Leur suite se joue à l’arrivée dans une zone sans prendre une étape de carte ou de quête.
- Chaque zone tire un seul adversaire parmi deux. Le tirage est indépendant de la route. Les deux fins donnent les mêmes gains.
- Le détail de défaite s’ouvre à la demande depuis le bilan. Les compteurs de la partie en cours survivent à la reprise. Le journal conserve les résultats habituels.
- Le [rapport des profils](profils.md#équilibrage-des-voies-et-des-boss) compare les 23 voies. Avant les passages secrets, avec les 24 points et une légendaire, le bot humain gagne 297 des 322 campagnes héroïques et 430 des 805 campagnes mythiques. La seconde série porte sur les huit voies modifiées. Sur 70 départs, le Bosquet atteint 52,9 %, la Griffe 78,6 %, Précision et Fureur 35,7 % chacune. Vérifier en vol la gestion des réserves du Druide, les liens des compagnons et les choix de survie du Chasseur et du Guerrier.

## Lots 2 à 5 — premières mesures

**Équilibrage.** Le bot a gagné 288 des 828 campagnes héroïques avec légendaire, contre 265 avant la révision des boss et de dix voies. Neuf voies sur 23 atteignent la cible indicative de 25 à 35 %. Les 36 départs par voie suffisent à repérer les gros écarts. Le nouveau deck du Bosquet gagne 126 des 360 campagnes de contrôle. Les [mesures avec talents](profils.md) ont conduit au choix du Mythique. Voir les [résultats par voie et le protocole](equilibrage-voies.md). Les mesures plus bas conservent l’historique des premières versions.

**Boss.** Les [sept règles héroïques](heroique.md) sont annoncées sur la carte et suivies pendant le combat. Tuer le saboteur neutralise Ambush, briser le bouclier de Morbent interrompt Plague Script et la deuxième phase de Nefarian réagit à la voie équipée. Sans légendaire, Shadow Echo reste en place pendant cette phase.

**Mise en scène.** Le jeu annonce les boss, les deux transitions de Nefarian et la victoire finale. Chaque objet de chapitre fait place à la carte gagnée après le bouton de poursuite. Les sorts ont des effets colorés et les récompenses un son de rareté. Vérifier les sons du client Forever et la lisibilité des bandeaux sur les modèles 3D pendant un vol. Interrompre la séquence par un atterrissage puis vérifier la reprise.

**Progression.** Dans Progress, Stories affiche les trois chapitres par récit et Collection garde les cartes déjà obtenues. Les variantes dépendent de la carte de base et de la légendaire. L’import des anciens decks est limité aux traces encore présentes dans la sauvegarde. Les [contrôles d’interface](interface.md#histoires-collection-et-annonces) couvrent les découvertes, les filtres et les transitions.

## Lot 1 — huit histoires pour sept classes

Le Démoniste Affliction conserve le pacte de Gakin et le Démoniste Démonologie obtient une seconde histoire. Les six autres classes reçoivent chacune une histoire complète. La spécialisation donne la couleur de l’histoire. Toutes les voies de la classe peuvent la jouer. Aucun point de talent particulier n’est requis.

- Une case facultative par expédition. Refuser laisse le chapitre disponible pour la suivante.
- Le premier objet est une carte dont l’indice décrit une épreuve à réussir en un combat. Elle se transforme en épique à usage unique.
- Le deuxième est un bibelot à trois états. Son évolution reflète les combats gagnés de l’expédition. Le dernier palier donne une carte rare.
- Le troisième ouvre un choix au feu de camp. Accepter renonce au repos et lance un combat d’élite. Une victoire donne la légendaire.
- Un chapitre résolu reste acquis même en cas de défaite ultérieure. Les deux premières récompenses rejoignent les tirages de la classe aux expéditions suivantes.
- La première légendaire du compte ouvre l’héroïque à toutes les classes. **La référence de difficulté inclut une légendaire. Partir sans elle reste possible**, même avec une classe qui n’en a encore gagné aucune.

Les indices de résolution ci-dessous sont réservés au développement. Les dialogues et la carte du monde ne doivent pas les dévoiler.

### Décisions de conception

L’Insanity du Prêtre est déjà sans plafond. La prise de risque viendra d’un échange de vie contre du mana. Chez le Mage, Frozen dépend de Stunned ou Demoralized. Prolonger la seconde condition évite de maintenir un étourdissement permanent. Le Chasseur possède déjà un pouvoir appelé Spirit Bond. Sa légendaire doit rester utile avec Lone Wolf. Les DoT du Voleur partagent le même état interne, quelle que soit leur origine.

### Contrôles à effectuer

- [x] Parcourir les trois chapitres de chaque histoire, y compris refus, échec et reprise.
- [x] Vérifier les gains du compte, la sélection de départ, la séparation entre classes et la compatibilité des sauvegardes.
- [x] Vérifier les légendaires en combat, leurs limites par tour, les clones et le rejeu.
- [x] Contrôler les rencontres, icônes évolutives, cartes, infobulles et médaillons dans le simulateur d’interface.
- [x] Mesurer la faisabilité des chapitres avec le bot human.
- [ ] Valider en jeu les modèles, le lettrage et les sensations de difficulté.

Voir [moteur des quêtes](quetes.md), [interface](interface.md) et [équilibrage](equilibrage.md).

## Registre des histoires livrées

Le premier chapitre commence à Westfall et le second à Duskwood. Pour les onze nouveaux récits, le Mage Givre et le Druide Restauration, le troisième commence dans les Wetlands. Les autres commencent dans le Swamp of Sorrows. La rencontre d’élite peut avoir lieu à un feu de camp d’une zone ultérieure.

| Voie et histoire | Chapitre I, une victoire | Chapitre II, cumul des victoires | Chapitre III, prix et adversaire |
|---|---|---|---|
| Druide Farouche · The Borrowed Skin | Changer trois fois de forme, hors entrée initiale | Entrer douze fois en ours | 8 PV · The Hollow Twin |
| Druide Restauration · The Ones We Carry | Utiliser Lifeline sur le Félin | Intercepter deux coups avec l’Ours | 4 PV · The Snarekeeper, deux compagnons doivent survivre |
| Mage Givre · The Thirteenth Bell | Cibler un ennemi gelé avec une attaque | Appliquer Demoralized treize fois | 3 PV · The Hour Keeper |
| Guerrier Protection · The Last Watch | Absorber entièrement deux coups | Absorber 80 dégâts | 9 PV · The Hollow Captain |
| Prêtre Ombre · A Prayer in Reverse | Jouer Sacré et Ombre dans le même tour | Gagner huit points d’Insanity | 5 PV · The Eighth Voice |
| Voleur Assassinat · The Silent Ledger | Parer deux fois | Gagner trente points de Combo | 7 PV · The Ledger Widow |
| Chasseur Maîtrise des bêtes · The Third Whistle | Faire attaquer le familier cinq fois | Gagner vingt points de Frenzy | 8 PV · The Pack Thief |
| Démoniste Affliction · The Darkbinder’s Pact | Vaincre un élite ou un boss sans carte Attack | Tuer quinze ennemis avec un tic de DoT | 15 PV · Doomguard |
| Démoniste Démonologie · A Choir of Cinders | Payer six PV avec des cartes | Gagner douze fragments d’âme | 10 PV · The Fel Foreman |
| Mage Feu · The Last Ember | Jouer une carte Feu ou Fireball, même transformée | En jouer quatre | 5 PV · Ashwing |
| Mage Arcanes · The Missing Minute | Rembourser le mana prêté au tour 1 en atteignant le tour 2 | Rembourser dans trois victoires | 4 PV · The Watchman |
| Démoniste Destruction · A Sun Below Ground | Jouer deux attaques dans un tour | Former trois paires dans leurs tours respectifs | 7 PV · The Pit Owner |
| Guerrier Armes · Three Notches | Jouer trois cartes différentes | Reprendre six fois la même cible que l’attaque précédente | 6 PV · Master Fen |
| Guerrier Fureur · The Second Glove | Former deux paires d’attaques | Alterner huit fois entre attaque et compétence | 5 PV · The Red Champion |
| Prêtre Discipline · A Debt of Mercy | Absorber 6 dégâts | En absorber 36 | 6 PV · The Collector |
| Prêtre Sacré · Three Voices | Jouer trois cartes différentes | Recevoir six soins, même à pleine vie. La première compétence de chaque tour soigne 1 PV | 5 PV · The Breathless Voice |
| Voleur Combat · Heads I Win | Alterner deux fois entre attaque et compétence | Alterner neuf fois | 5 PV · The High Roller |
| Voleur Finesse · The Other Footsteps | Ouvrir deux tours par une attaque | Ouvrir six tours par une attaque | 6 PV · The Quiet Double |
| Chasseur Précision · A Feather in the Wind | Viser le même adversaire avec deux attaques successives | Répéter cinq fois la cible de l’attaque précédente | 5 PV · Cloudwing |
| Chasseur Survie · The Empty Cage | Jouer un piège | Déclencher trois pièges | 5 PV · Bram’s Hound |

Chaque classe suit en priorité l’histoire inachevée de sa spécialisation de talents. À défaut, la première histoire inachevée de la classe est proposée. Pour le Démoniste, l’ordre est Affliction, Démonologie, Destruction. Avec une légendaire déjà équipée, une seconde histoire terminée débloque la suivante sur le compte sans remplacer la première en cours de partie.

| Voie | Épique à usage unique | Carte rare | Légendaire et règle de jeu |
|---|---|---|---|
| Farouche | Borrowed Hide | Root and Fang | **The Wild Within**. Quitter la forme d’ours donne 4 Absorb. Quitter une autre forme fait piocher une carte. Chacun de ces effets se déclenche une fois par tour. |
| Restauration | Grove Balm | Grove Shelter | **Druid of the Grove**. Soigner et guider trois compagnons. Chaque perte dure jusqu’à la prochaine zone. |
| Givre | Stolen Minute | Bell of Rime | **Eternal Winter**. Les cartes de givre prolongent Demoralized d’un tour. Les attaques infligent 2 dégâts de plus aux cibles gelées. |
| Protection | Last Bastion | Relief Guard | **The Immovable Object**. Commencer avec 8 Absorb et en conserver jusqu’à 10 entre les tours. Un coup entièrement absorbé donne 1 Rage. |
| Ombre | Dusk Chorus | Echoing Prayer | **Surrender to Madness**. Commencer avec une copie supplémentaire de SW: Pain+. Une fois par tour, une carte Ombre échange 1 PV contre 1 mana et une pioche si le héros a au moins 2 PV. |
| Assassinat | Widow’s Ink | Green Signature | **The Last Whisper**. La première attaque ciblée du tour ajoute 3 DoT. Un ennemi qui meurt transmet jusqu’à 5 DoT à chaque survivant. |
| Maîtrise des bêtes | Pack Rally | Silver Trail | **Echo of the Pack**. La première attaque après une compétence déclenche une attaque du familier chaque tour. Avec Lone Wolf, piocher une carte et gagner 2 Frenzy. |
| Affliction | Summon Doomguard | Major Soulstone | **Everlasting Affliction**. Les coups des cartes deviennent des DoT à hauteur de 35 % des dégâts, arrondis au plus proche avec un minimum de 1. |
| Démonologie | Imp Riot | Infernal Payday | **Legion’s Call**. Dix-sept cartes changent de fonction. Les diablotins se battent aux côtés du démon majeur. Implosion remplace Siphon Life. |

### Sorts et cartes des légendaires

Chaque légendaire garde sa règle passive et change les choix du joueur dès le premier combat. Les six classes qui n’avaient pas de bouton de sort en gagnent un. Elles peuvent s’en servir une fois par tour. Affliction et Démonologie peuvent relancer leur sort en payant de nouveau son coût. Cataclysm est limité à une utilisation par tour. Les variantes conservent leurs améliorations et le deck enregistré conserve les cartes d’origine. La légendaire et le sort sont décrits ensemble au survol du médaillon de départ.

| Voie | Cartes d’origine → variantes | Sort et décision |
|---|---|---|
| Farouche | Maul → Twin Claws ajoute une trace de félin. Ferocious Bite → Feral Memory ajoute une trace d’ours. | **Primal Union**, 1 mana. Chaque forme distincte laisse une trace. Dépenser deux traces pour gagner 5 Absorb ou passer à trois pour infliger 8 dégâts à tous à la place. Les traces restent entre les tours, puis disparaissent au lancement. |
| Givre | Fireball → Glacial Spike échange le DoT contre Demoralized. Arcane Blast → Ice Lance garde le gain de Charge et ajoute Demoralized. Ces deux attaques passent en Givre. | **Ice Fracture**, 1 mana. Retirer jusqu’à trois tours de Demoralized à chaque ennemi et lui infliger 5 dégâts par tour retiré. Le joueur peut préférer conserver la réduction des dégâts et le bonus contre les cibles gelées. Stunned reste intact. |
| Protection | Bloodrage → Iron Resolve donne aussi 2 Absorb. Heroic Strike → Guarded Blow donne 3 Absorb si la Rage a été dépensée. | **Shield Breaker**, 1 mana. Convertir jusqu’à 15 Absorb en autant de dégâts sur la cible choisie. Le bouclier dépensé ne sera plus disponible pour bloquer la riposte. |
| Ombre | Smite → Mind Spike passe en Ombre. Inner Fire → Veil of Dusk reste Sacré. Chacune donne aussi 1 Insanity. | **Void Pulse**, 0 mana. Dépenser jusqu’à 5 Insanity pour récupérer 2 PV par point. À cinq, infliger aussi 10 dégâts à tous. Sauver ses PV dès maintenant ou garder l’Insanity pour une carte Surge. |
| Assassinat | Feint → Toxic Mist ajoute 1 DoT à tous. Eviscerate → Venomous Cut ajoute 1 DoT par Combo dépensé. | **Venom Burst**, 1 mana. Consommer jusqu’à 5 DoT sur chaque ennemi et lui infliger 3 dégâts par point. Le poison restant peut se propager à la mort. La propagation intervient après le prélèvement sur toutes les cibles. |
| Maîtrise des bêtes | Serpent Sting → Pack Signal donne un écho. Disengage → Circle the Prey ajoute 2 Absorb par écho conservé. | **Pack Hunt**, 1 mana. La première attaque après une compétence donne un écho par tour, jusqu’à trois en réserve. Les dépenser tous pour 1, 2 ou 4 attaques du familier. Avec Lone Wolf, chaque frappe inflige 6 dégâts de base. |
| Affliction | Corruption → Soul Blight donne un fragment supplémentaire après la pose. Demon Skin → Shroud of Pain donne 1 Absorb de plus si le total de DoT atteint 10. | **Soul Tithe**, 1 mana. Garde le soin de Siphon Life. Dépenser au moins trois fragments applique aussi 1 DoT à tous après le soin. Les fragments conservés par Soul Link ne comptent pas. |

### Démonologie en détail

Deux diablotins rejoignent chaque combat. Six peuvent combattre ensemble. Chacun frappe une cible vivante aléatoire pour 2 dégâts de base à la fin du tour, ou 3 à partir de deux fragments en réserve. Le bonus vaut aussi pour les salves déclenchées par carte. Les dégâts d’Implosion gardent leur courbe. Les diablotins restent jusqu’au sacrifice ou à la fin du combat. Ils sont représentés par le compteur sous le sort. Le démon majeur reste indépendant.

Pour 1 mana, **Implosion** sacrifie tous les diablotins, inflige des dégâts de zone selon le tableau ci-dessous et dépense jusqu’à un fragment d’âme par diablotin pour soigner 5 PV par fragment. Aucun fragment n’est requis. Les talents et les effets de combat peuvent modifier ces valeurs. Sans diablotin, le sort est indisponible.

La nouvelle courbe suit `3 × (1,625ⁿ − 1)`, arrondie à l’entier le plus proche. Les valeurs sont figées dans `Data/Demonology.lua`. Volatile Bond ajoute ensuite son bonus par diablotin. L’infobulle affiche la courbe modifiée, les dégâts de base actuels et le gain du prochain palier.

| Diablotins | Salve de fin de tour, 0–1 ou 2+ fragments | Ancienne Implosion, par cible | Nouvelle Implosion, par cible | Gain du dernier diablotin, par cible |
|---:|---:|---:|---:|---:|
| 1 | 2 ou 3 | 6 | 2 | +2 |
| 2 | 4 ou 6 | 12 | 5 | +3 |
| 3 | 6 ou 9 | 18 | 10 | +5 |
| 4 | 8 ou 12 | 24 | 18 | +8 |
| 5 | 10 ou 15 | 30 | 31 | +13 |
| 6 | 12 ou 18 | 36 | 52 | +21 |

La bascule dépend du nombre d’ennemis et de la durée du combat. Sur une seule cible avec moins de deux fragments, deux salves de trois diablotins valent 12 dégâts contre 10 pour Implosion. Avec quatre diablotins, ces deux salves valent 16 contre 18 pour Implosion. Avec au moins deux fragments, deux salves de quatre diablotins valent 24 dégâts et le seuil bascule à cinq diablotins (30 contre 31). Face à trois ennemis, passer de cinq à six diablotins ajoute 63 dégâts répartis sur le groupe. Une élimination immédiate, le soin et les invocations encore en main peuvent justifier un sacrifice anticipé.

| Cartes d’origine | Variantes et rôle |
|---|---|
| Corruption, Seed of Corruption, Unstable Affliction, Soul Swap | Imp Hatchery, Brood Nest, Unstable Portal, Smuggled Eggs alimentent la troupe. |
| Curse of Exhaustion, Immolate | Clinging Imp et Firestarter ajoutent des diablotins au contrôle ou aux dégâts directs. |
| Malefic Grasp, Soul Rot | Open the Gate et March of Imps dépensent les fragments pour invoquer davantage de diablotins. |
| Agony, Soul Link | Brood Mother renouvelle la troupe. Volatile Bond renforce Implosion. |
| Summon Darkglare, Summon Felhunter | Summon Broodlord invoque des diablotins. Summon Herder leur donne une salve supplémentaire. |
| Conflagrate, Haunt | Fire at Will déclenche une salve immédiate. Imp Scout fait piocher en présence d’un diablotin. |
| Incinerate, Chaos Bolt, Eradication | Pack Fire, Legion Bolt et Hellfire Pact récompensent le maintien d’au moins un diablotin. |

Les cartes neutres et les reliques qui appliquent un DoT restent disponibles. Les variantes conservent les améliorations. La sélection est réversible au prochain départ. Si la légendaire est gagnée en cours d’expédition, les variantes et le sort sont actifs au prochain combat.

## Mesures de développement du 15 décembre 2026

### Faisabilité des chapitres

Chaque colonne part directement du chapitre concerné avec le bot `human`. Les échantillons sont indépendants. Le nombre de réussites inclut les parcours qui n’ont jamais atteint la rencontre dans le dénominateur. Pour chaque chapitre, les paliers de contenu sont respectivement 1, 3 et 5, les nombres de zones déjà gagnées sont 0, 2 et 4. Arrêt après les Burning Steppes. La spécialisation Démonologie est imposée pour ses trois séries.

| Voie | I | II | III |
|---|---:|---:|---:|
| Farouche | 27/30 | 16/30 | 2/30 |
| Givre | 27/30 | 19/30 | 9/60 |
| Protection | 21/30 | 11/30 | 3/30 |
| Ombre | 26/30 | 19/30 | 6/30 |
| Assassinat | 26/30 | 17/30 | 2/30 |
| Maîtrise des bêtes | 27/30 | 22/30 | 3/30 |
| Démonologie | 27/30 | 23/30 | 5/30 |

Le Mage n’a obtenu aucune légendaire sur 30 essais avec le dernier chapitre dans le marais. Dans la version des Wetlands, 32 mages sur 60 ont pris la cloche et neuf ont engagé le gardien. Ces neuf ont gagné. L’accès au feu de camp et les PV restants sont à surveiller avant de réduire la difficulté du combat. Affliction avait déjà fait l’objet de [mesures séparées](heroique.md).

### Héroïque, Nefarian vaincu sur 60 départs

Même série de 60 départs par configuration, `seed=1`, bot `human`, sept zones gagnées, palier de contenu 7, histoires terminées, aucun talent. La colonne précédente reprend les résultats avant l’ajout des sept sorts et le changement de courbe. La seconde colonne de mesures inclut les variantes de cette première série. Comparer les ordres de grandeur, les écarts de quelques victoires restent incertains.

| Classe et voie | Sans légendaire | Version précédente | Version actuelle |
|---|---:|---:|---:|
| Druide | 7/60 | 14/60 | 30/60 |
| Mage | 3/60 | 9/60 | 13/60 |
| Guerrier | 7/60 | 22/60 | 22/60 |
| Prêtre | 1/60 | 5/60 | 14/60 |
| Voleur | 3/60 | 8/60 | 16/60 |
| Chasseur | 4/60 | 17/60 | 14/60 |
| Démoniste Affliction | 13/60 | 17/60 | 25/60 |
| Démoniste Démonologie | 13/60 | 23/60 | 18/60 |

La première Primal Union gratuite cumulait protection et attaque et a gagné 47 fois sur 60. La version actuelle fait choisir entre ces effets et coûte 1 mana. Le Druide reste en tête. La première version d’Affliction gagnait 34 fois sur 60. Réduire les bonus de Soul Tithe et de Shroud of Pain l’a ramenée à 25. Pour Démonologie, observer quand les joueurs décident d’imploser, le nombre de cibles et les dégâts perdus sur des ennemis déjà mourants. Le bot valorise la salve de fin de tour, avec une capacité limitée à anticiper les prochaines invocations.

À suivre en jeu, la puissance relative du Druide, les choix du Chasseur avec Lone Wolf et les objectifs de DoT avec Démonologie. Comparer aussi les arbres de talents avancés. Le lot 9 précise les onze autres voies envisagées.

## Les quatre voies de The Borrowed Skin

**Déblocage groupé**. Le troisième chapitre de *The Borrowed Skin* accorde The Wild Within pour l’expédition en cours si le deck accepte encore une légendaire. Au départ suivant, le compte peut choisir une des quatre légendaires ou partir sans. Un chapitre 3 déjà validé suffit. Le choix reste indépendant des talents.

Les formes permanentes commencent dès le premier tour. Chacune transforme 30 cartes de classe, y compris les deux gains de l’histoire. Les six cartes de soin et les deux nouvelles récompenses du Bosquet gardent leur fonctionnement sans changement de forme. Les améliorations suivent la carte d’origine. Les passifs épiques, les talents et les reliques qui dépendent des changements de forme ont des effets adaptés. Les cartes neutres restent disponibles.

| Légendaire | Décision du tour | Soins | Victoires héroïques |
|---|---|---|---:|
| Aucune | Alterner les formes du deck normal | Arbre de vie | 7/60 |
| The Wild Within | Dépenser deux traces pour se protéger ou trois pour toucher tous les ennemis avec Primal Union | Arbre de vie | 30/60 |
| Druid of the Claw | Garder la Frénésie pour les frappes de l’Ours, ou dépenser 1 mana et toute la réserve avec Pulverize. Une à six charges infligent 1, 3, 6, 10, 15 ou 21 dégâts à chaque ennemi et donnent autant d’Absorb que de charges dépensées. Le soin de Regen du prochain tour est suspendu. | Excédent converti en Absorb | 35/60 |
| Druid of the Fang | Dépenser le Combo dans une frappe ou lancer Savage Roar gratuitement pour gagner 15 % par point sur attaques et DoT jusqu’à la fin du tour ennemi. Les DoT infligent 50 % de plus sous la moitié des PV. Chaque ennemi qui meurt avec un DoT rapporte 1 mana. | +1 Combo par soin | 19/60 |
| Druid of the Moon | Jouer trois cartes d’une école pour renforcer l’autre, +3 par impact ou 3 Absorb hors attaque. À partir de trois points de puissance astrale, Celestial Alignment vide la réserve et double les deux éclipses pour ce tour. Les incantations des deux écoles sont alors immédiates. | +1 puissance astrale par soin | 35/60 |

**Règles actuelles des formes permanentes.** L’Ours et le Sélénien utilisent leur réserve restante pour la frappe automatique ou la pulsation en fin de tour. La réserve repart ensuite de zéro. L’Ours conserve 1 Absorb, convertit jusqu’à 3 PV de soin excédentaire en absorption et gagne 1 Frénésie sur le premier coup du tour qui lui coûte des PV. Chaque soin direct du Sélénien donne 1 puissance astrale. Une éclipse ajoute 2 par impact ou 2 Absorb, le double pendant Celestial Alignment. Les deux formes gagnent le bonus de Natural Shapeshifter lors du deuxième changement de type de carte de druide dans un même tour, une seule fois par combat. Living Seed requiert un soin effectif dans ces deux formes. Les valeurs du tableau précédent correspondent aux essais initiaux.

**Premier réglage**. Même protocole que pour le lot 1. Le premier Ours gardait 5 Absorb et gagnait 2 Absorb par Frénésie dépensée avec Pulverize. Il gagnait 49 fois sur 60. Les valeurs sont passées à 3 et 1. La référence sans légendaire et The Wild Within ont été rejouées. Les résultats du bot restent à confirmer en jeu avec des talents. Vérifier particulièrement la valeur des soins déclenchés par Regen et le moment où le Félin lance Savage Roar.

**Contrôles**. Pour chaque voie, vérifier la sélection, la première main, le lancement du sort par clic, le maintien de la forme au soin, les trois améliorations disponibles, l’usage unique de Borrowed Hide, la sauvegarde et le rejeu. Sur le Sélénien, vérifier les deux compteurs, les cartes Solar et Lunar et la durée de l’éclipse. Le test dans le client WoW reste à faire.

## Le Bosquet

*The Ones We Carry* est prioritaire pour un Druide spécialisé Restauration. Les autres Druides la découvrent après *The Borrowed Skin*. Les chapitres prêtent le groupe et le sort nécessaires, sans achat ni talent obligatoire. Pendant les deux premiers chapitres, le prêt prend fin dès l’objectif atteint. Le dernier prêt est réservé au duel. Si la légendaire rejoint le deck après la victoire, les survivants continuent avec le joueur et les compagnons tombés restent absents. Une voie déjà équipée garde sa place jusqu’à la fin de l’expédition.

Jouer le Bosquet avant le récit Farouche reste possible. L’épreuve des trois changements de forme demande alors trois soins pendant un combat et la graine grandit sur douze soins.

**Progression défensive retenue.** Les trois premières zones gardent 16 / 10 / 12 PV. Stranglethorn ajoute 3 PV à chaque compagnon, le marais 2 de plus, puis les Steppes et Blackrock 1 chacun. Le groupe termine à 23 / 17 / 19 PV. Chaque nouveau combat lit sa zone. Un combat sauvegardé garde ses PV en cours. Les portraits annoncent la prochaine hausse. À Blackrock hors boss, les morts en une frappe sur une cible à pleine vie passent de 29,2 à 8,6 %. Cette première version, avant les nouveaux renforts, gagne 64,4 % des 180 campagnes. Voir les [détails par zone](equilibrage-voies.md#contre-épreuve-du-bosquet-et-du-voleur-combat).

**Liens et Sève après équilibrage.** Chaque zone après Westfall donne +2 au premier lien posé avant une action du compagnon. Le bonus atteint +12 à Blackrock. Les liens suivants s'additionnent à leur valeur de base. Avec Restauration, un soin ciblé renforce aussi la prochaine action de l’allié (+3 pour l’Ours et le Félin, +2 pour le Sélénien). Wild Hunt fait agir la meute à partir de 2 Sèves. Chaque point au-delà de 2 ajoute 1 au lien de chaque compagnon vivant.

**Premier réglage des soins.** Le deck de départ offre deux Wild Bond pour renforcer la prochaine action d’un allié et un Oak Ward pour protéger sur deux tours. Mark of the Wild devient Pack Roar, qui renforce le groupe et pioche. Les soins de l’Arbre et la régénération baissent, le prêt de quête conserve ses valeurs. Lifeline rend 2 PV au compagnon ou 1 au Druide. Le lien se consomme à la prochaine action, y compris si Wild Hunt la déclenche. Les portraits indiquent les bonus actifs. Les mêmes 180 départs donnent 61 victoires (33,9 %), puis 126 victoires sur 360 nouveaux départs (35,0 %). Surveiller VanCleef et les Steppes. Voir le [protocole](equilibrage-voies.md#bosquet--choisir-entre-soins-et-renforts).

Les [règles détaillées et le deck](legendes-propositions.md#druide) couvrent les 40 variantes, Lifeline, Sap et les quatre préférences de cible. Chaque zone a ses propres ennemis tireurs ou prédateurs et chacun des sept boss peut changer de cible selon son action. La prévision exécute la fin du tour sur une copie du combat. Il faut donc considérer les morts provoquées par la ligne alliée avant la riposte.

| Essai héroïque, 60 départs identiques | PV Ours / Félin / Sélénien | Dégâts de base | Absorb automatique de l’Ours | Victoires |
|---|---|---|---:|---:|
| Premier prototype | 24 / 14 / 16 | 2 / 4 / 2 | 3 | 49 |
| Attaques réduites | 24 / 14 / 16 | 1 / 3 / 1 | 3 | 49 |
| Version jouable | 16 / 10 / 12 | 1 / 3 / 1 | 1 | 39 |

**Quête en normal.** Sur 25 départs indépendants par chapitre, le bot a validé le collier 23 fois, la cloche 14 fois et la plume 10 fois. Il a pris la plume 13 fois et engagé 10 duels, tous gagnés. Ces essais vont jusqu’aux Wetlands, au niveau de contenu 3, avec la spécialisation Restauration et deux zones déjà débloquées. Le duel semble accessible une fois le feu de camp atteint.

À ce stade, le Bosquet gagne 65 % des campagnes simulées. Les 35 victoires de Claw et Moon sur 60 restent proches compte tenu de la taille de l’échantillon. Tester avec de vrais joueurs la fréquence des combats terminés seul et le temps nécessaire au choix d’une cible. Vérifier la lisibilité des portraits en vol et la reprise d’une partie contenant un soin en attente.

## Les voies de spécialisation

Les trois chapitres se jouent sur des expéditions distinctes. Les objets des deux premières étapes permettent de remplir les objectifs sans posséder la légendaire. Au troisième chapitre, le joueur sacrifie des PV au feu de camp pour provoquer le gardien. Les prix et objectifs figurent dans le [registre](#registre-des-histoires-livrées).

| Voie | Épique à usage unique | Rare | Légendaire et choix en combat |
|---|---|---|---|
| Feu | First Spark | Ember Wing | **The Phoenix Crown**. Alterner les sorts de Feu. Phoenix Dive dépense la chaleur. À deux crans, il frappe tout le groupe. À trois, la prochaine incantation de Feu part aussitôt et donne une copie gratuite. |
| Arcanes | Spare Minute | Turn Back | **The Borrowed Hour**. Borrow Time avance 2 manas. Le premier prêt donne Alter Time, qui restaure les PV, l’absorption et le mana mémorisés au prochain tour si le Mage survit. La dette reste due. Chrono Bolt en rembourse un point. |
| Destruction | Coal Burst | Black Cinder | **The Black Sun**. Une marque réserve une incantation et donne 11 Absorb quand elle est consommée par celle-ci. Deux sorts peuvent attendre. Cataclysm les déclenche et soigne 5 PV par fragment. Chaque fragment renforce un impact de 8. À partir de deux fragments, les incantations marquées ignorent l’absorption. Avec deux incantations en attente, Cataclysm inflige aussi 9 dégâts de zone. À trois fragments, chaque marque présente avant le lancement inflige aussi 12 à tous. |
| Armes | Perfect Opening | Long Measure | **The Final Measure**. Varier les attaques ciblées ouvre jusqu’à trois failles. Mortal Verdict traverse l’armure. À trois failles, Execute fonctionne à tout niveau de PV ce tour. |
| Fureur | Second Windfall | One Two | **The Red Tempo**. Alterner les frappes gauche et droite. Répéter le même côté conclut la série avec un bonus de dégâts. Blood Rush rend 3 PV par paire et réduit le coût de la prochaine attaque dès deux paires. |
| Discipline | Safe Haven | Repayment | **The Golden Thread**. Les dégâts bloqués alimentent Penance jusqu’à 12. Absolution frappe la cible liée, avec un soin sous Atonement. Sans lien, il rend un bouclier qui ne recharge pas Penance. |
| Sacré | Bright Chorus | Quiet Verse | **The Unanswered Prayer**. Écrire jusqu’à trois vers distincts. Le dernier détermine le miracle d’Amen. Chaque vers vaut 4 PV, 7 Absorb au prochain tour ou 8 dégâts de zone. Dès deux vers, Amen rend 1 mana. |
| Combat | House Money | False Shuffle | **The Loaded Coin**. Les attaques retournent la pièce. Les coups de grâce donnent 6 dégâts ou une parade selon la face visible. Double Down donne les deux effets et verrouille la face pour 2 Combo. |
| Finesse | First Blood | Split Image | **A Shadow Behind**. La première attaque furtive du tour laisse une ombre. La rappeler immédiatement avec Shadow Recall ou attendre la frappe du prochain tour pour récupérer la furtivité. |
| Précision | Still Air | True Flight | **One Perfect Shot**. Le familier éclaire la cible. Deadeye Shot dépense la visée pour 6, 16 ou 29 dégâts plus la Frenzy par cran. À deux il perce l’absorption. À trois il interrompt et donne 6 Absorb, ou 12 et un soin de 5 PV contre une cible qui possède de l’absorption. |
| Survie | Snap Shut | Cage Door | **The Last Snare**. Le premier piège répond aux attaques, le second aux incantations et renforcements. Spring the Trap permet de choisir une icône. Le premier déclenchement du tour donne 4 Absorb et inflige 4 dégâts plus la Frénésie à tous les ennemis. Un étourdissement résisté donne 5 Absorb de plus. |

### Six voies approfondies

- **Givre** protège une cible de la dissipation de Demoralized et d’Ice Fracture avec Permafrost.
- **Protection** prépare des contres à déclencher en bloquant. Ring of Steel répond une fois à chaque attaquant.
- **Ombre** retourne les cartes sacrées à 5 Insanity. Ces faces donnent 2 Insanity et coûtent progressivement plus de PV. Redescendre sous 5 permet de sortir du Vide.
- **Assassinat** déplace le poison avec Toxic Dart, le diffuse avec Toxic Cloud et protège jusqu’à trois points de Venom Burst avec Deep Injection.
- **Maîtrise des bêtes** garde les trois derniers ordres de la meute. Ours, Lynx et Faucon ajoutent respectivement absorption, dégâts périodiques et affaiblissement.
- **Affliction** désigne une Soul Effigy. Une attaque sur une autre cible transfère jusqu’à trois DoT. Soul Tithe à trois fragments permet de dupliquer le prochain tic sur les autres ennemis.

### Mesures initiales avant la révision des sept boss

Même série de 36 graines par voie en héroïque, avec les sept zones et le palier 7, toutes les histoires terminées, sans talents. Le bot `human` tient compte des deux incantations en attente. Chaque case donne le nombre de victoires contre Nefarian sur 36 départs. Le Druide et Démonologie conservent leurs séries antérieures.

| Classe | Voie approfondie | Nouvelle voie | Nouvelle voie |
|---|---|---|---|
| Mage | Givre 11 | Feu 14 | Arcanes 9 |
| Démoniste | Affliction 12 | Destruction 5 | — |
| Guerrier | Protection 14 | Armes 15 | Fureur 9 |
| Prêtre | Ombre 12 | Discipline 3 | Sacré 4 |
| Voleur | Assassinat 4 | Combat 8 | Finesse 6 |
| Chasseur | Maîtrise des bêtes 19 | Précision 7 | Survie 4 |

Ces 612 expéditions servent à repérer des écarts. Les petits écarts restent incertains. Examiner d’abord les combats de Discipline et de Maîtrise des bêtes pour distinguer l’impact des cartes de celui des choix du bot. Pour Destruction, vérifier en jeu la décision de conserver une marque ou de la dépenser avant une interruption.

Les tests des chapitres jouent les cartes et contrôlent les déclenchements, puis imposent l’issue du combat pour vérifier les déblocages. Ils ne mesurent pas la difficulté des gardiens. En jeu, vérifier les portraits, les survols et la lisibilité des marques avec plusieurs ennemis, puis une reprise après atterrissage.

### Reproduire les essais

```sh
lua5.1 Sim/tests_stories.lua
for file in Sim/tests_paths*.lua
do
  lua5.1 "$file" || exit 1
done
luajit Sim/sim.lua runner=expedition jobs=6 bot=human runs=36 class=warlock mode=heroic level=7 zones=7 questdone=3 path=black_sun
lua5.1 Sim/tests_druid_forms.lua
lua5.1 Sim/tests_party.lua
lua5.1 Sim/tests_grove_cards.lua
lua5.1 Sim/tests_grove_story.lua
for path in none the_wild_within druid_of_the_claw druid_of_the_fang druid_of_the_moon druid_of_the_grove
do
  luajit Sim/sim.lua runner=expedition jobs=4 bot=human runs=60 class=druid mode=heroic level=7 zones=7 questdone=3 path="$path"
done
luajit Sim/tests_quests.lua
luajit Sim/ui_harness.lua
luajit Sim/sim.lua runner=expedition jobs=4 bot=human runs=60 class=warlock mode=heroic level=7 zones=7 questdone=3 path=legion_call
luajit Sim/sim.lua runner=expedition jobs=4 bot=human runs=30 class=warlock talents=specialization:1 spec=demonology quest=on questdone=1 level=3 zones=2 maxzone=steppes
```

Utiliser `path=none` pour la référence sans légendaire. Contrôler en jeu la lisibilité des indices, le changement de sort, le survol de la réserve de diablotins et la reprise après un atterrissage. Les portraits et modèles des nouveaux personnages réutilisent des apparences déjà disponibles.
