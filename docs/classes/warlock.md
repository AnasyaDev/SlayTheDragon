# Warlock — fiche de conception

Fiche réécrite le 12/12/2026 d'après la conception décidée avec le joueur : elle remplace la précédente, dont les
Soul Shards venaient des morts et des drains et dont le soin passait par des cartes de drain, parce que le joueur a
choisi un autre cœur (une carte permanente qui rend les PV payés selon le DoT posé, et des Soul Shards gagnés
seulement en payant des PV). Révisée le 14/12/2026 après les réponses du joueur : état Malefic (accélération des
DoT, § 1.4), Siphon Life rejouable dans le même tour, mot de règle du Priest renommé, Class Call de Nefarian ; puis,
le même jour, les trois dernières questions (§ 13) : Soul Shards partagés gardés, Fel Hide épargne les tics de DoT,
Felhunter sans Interrupt. Révisée le 14/12/2026 au codage (décision du joueur) : Siphon Life n'est plus une carte
permanente en main mais un **sort de classe**, lancé depuis un emplacement à part, hors de la main (§ 1.3, § 1.5).

Règles communes (tour, Cast, Interrupt, Cooldown, Exhaust, Retain, Innate, Surge, Spend N, Last Breath, états
communs) : `docs/gdd-classes.md` et `docs/classes.md`. Langage des cartes : `docs/interface.md`, « Langage des
cartes ». Textes de jeu en anglais. Chiffres : points de départ calés sur les cartes existantes (`Data/Priest.lua`,
`Data/Rogue.lua`, `Data/Mage.lua`), à régler par simulation.

## En bref

| | |
|---|---|
| PV de départ | 70 (inchangé, `docs/classes/decisions.md`) |
| Ressource | Soul Shards, 0 à 5, sur la pastille de classe ; +1 par tranche de 3 PV payés ; remis à 0 à la fin du combat |
| Ce que font les Soul Shards | chaque DoT posé par une carte jouée gagne +1 par Soul Shard ; Siphon Life et Malefic Grasp les dépensent tous |
| Sort de classe | **Siphon Life** (1 mana) : dans un emplacement à part, hors de la main et du deck, relançable tant qu'il reste des Soul Shards ; rend des PV égaux au DoT total sur les ennemis, 5 par Soul Shard au plus ; ne retire aucun DoT |
| Accélération | état **Malefic** sur un ennemi (⌛) : son DoT frappe double, puis tombe de moitié au lieu de perdre 1 ; posé par **Malefic Grasp** (deck de départ) |
| Main | 5 cartes piochées, comme les autres classes ; Siphon Life n'y est pas |
| Mécanique de coût | `Pay N HP.` : coût en PV, jamais mortel (§ 1.1) |
| Deck de départ (10) | Shadow Bolt ×3, Demon Skin ×4, Corruption ×2, Malefic Grasp ×1 |
| Bibelot de départ | Orb of Soran'ruk : DoT 2 sur tous les ennemis au début de chaque combat |
| Voies | Affliction (DoT sur tous, encaisser avant la première mort, Malefic sur tous), Demonology (garder les Soul Shards hauts pour le démon, un démon qui accélère), Destruction (un DoT profond, des coups qui le lisent, Conflagrate comme coup de grâce) |
| Interrupt | Spell Lock (Demonology) |
| Last Breath | Soulstone (Demonology, rare) |
| Soin | seulement Siphon Life, plus deux appoints (Healthstone, Soulstone) ; aucune autre carte de soin |

Le joueur paie ses cartes en PV, ce qui lui donne des Soul Shards ; les Soul Shards rendent ses DoT plus forts ; au
bon moment, Siphon Life lui rend en PV le DoT qu'il a posé, borné par les Soul Shards, qu'elle dépense tous. Malefic
fait fondre ce DoT en dégâts rapides : le combat raccourcit, mais Siphon Life n'a plus rien à lire. Bien jouée
(encaisser d'abord, accélérer ensuite, au tour où un ennemi va frapper fort), la boucle rend plus que ce qui a été
payé ; jouée dans le mauvais ordre, elle ne rend presque rien.

## 1. Règles propres (spécification)

### 1.1 Pay N HP

Repris de la fiche précédente, sans changement :

1. Le coût en PV est payé avant les effets de la carte, après le mana. Une carte Cast interrompue a déjà coûté ses
   PV (et donné ses Soul Shards, § 1.2).
2. Le paiement ne tue jamais : la carte est injouable si le paiement ferait tomber les PV à 0 ou moins (`canPlay`,
   raison `hp` : « Not enough HP. »). À 3 PV ou moins, aucune carte `Pay 3 HP.` n'est jouable.
3. Le paiement n'est pas un coup : il ignore l'Absorb, Pain Suppression et les immunités, ne réveille rien et
   n'interrompt pas le propre Cast du joueur. Il compte comme des PV perdus pour les seuils (crochet `onHpLost`) et
   dans la statistique `hpPaid`.
4. Le tour gratuit (`freeTurnActive`) retire le coût en mana, pas le coût en PV.
5. Un coût en PV modifié (talent, carte de zone) change aussi le nombre de Soul Shards gagnés : on compte ce qui est
   vraiment payé.

L'explication de `Pay N HP` reste commune (Warrior, carte neutre, cartes de zone). Pour le Warlock, l'infobulle
ajoute une phrase : « Costs N HP, never lethal. Every 3 HP paid: +1 Soul Shard. »

### 1.2 Soul Shards

1. **Gain** : chaque tranche de 3 PV payés donne 1 Soul Shard, au moment du paiement, avant les effets de la carte.
   Le reste est gardé pour le paiement suivant (Pay 2 HP puis Pay 1 HP = 1 Soul Shard). Toutes les cartes du
   Warlock coûtent 3 ou 6 PV : 1 ou 2 Soul Shards, sans reste. Le reste ne vient que des cartes d'autres sources
   (neutre Pay 5, Web de Duskwood Pay 2, carte de Blackrock Pay 3 à 1).
2. **Seule source** : aucune autre règle, carte, bibelot, épique ou talent ne donne de Soul Shard. Les Soul Shards
   mesurent ce qui a été payé dans le combat.
3. **Plafond 5** : un Soul Shard gagné à 5 est perdu (« Soul Shard lost » dans le journal). Le paiement a quand même
   eu lieu. Exceptions : le bibelot Felcloth Bag (6), l'épique Dark Soul (7 à 10), le talent Demonic Knowledge (+1).
4. **Bonus de DoT** : chaque DoT posé par une carte jouée gagne +1 par Soul Shard détenu au moment où il est posé.
   Sur une carte « to all », chaque ennemi reçoit le bonus. Le Soul Shard que la carte vient de payer compte déjà
   (Corruption jouée à 0 Soul Shard pose DoT 3 + 1 = 4). Le bonus est fixé à la pose : dépenser les Soul Shards
   ensuite ne retire rien des DoT déjà posés.
5. **Sans bonus** : le DoT posé par un bibelot (Orb of Soran'ruk), par un démon en fin de tour (Summon Darkglare),
   copié (Soul Swap) ou ajouté par une épique (Spread, Brimstone). Seul le chiffre « Apply DoT N » d'une carte jouée
   reçoit le bonus.
6. **Deux façons de les dépenser, toutes deux en Surge** : Siphon Life (soin) et Malefic Grasp (accélération) ; la
   voie Destruction en a une troisième, Soul Fire (dégâts). Une Surge dépense tous les Soul Shards : faire deux de ces
   choses dans le même tour demande de payer des PV entre les deux.
7. **Fin du combat** : Soul Shards et reste remis à 0. Rien n'est gardé d'un combat à l'autre.

### 1.3 Siphon Life, le sort de classe

Texte : `Surge: heal equal to the DoT on all enemies, up to 5 per Soul Shard.` — 1 mana, Skill, Shadow, icône
`Spell_Shadow_Requiem`.

Nom : Siphon Life est un sort de Warlock Affliction de WoW classique, un DoT qui soigne le lanceur : c'est le
principe de la carte (le DoT posé rend des PV). « Drain Life » est écarté : la carte n'inflige aucun dégât, et
« Drain Life » est déjà le nom d'un move ennemi à Duskwood.

**Règle exacte.** À la résolution : soin = le plus petit de (somme des DoT sur les ennemis vivants) et (5 × Soul
Shards dépensés) ; puis tous les Soul Shards sont dépensés (mot-clé commun Surge) ; le reste de PV payés (§ 1.2,
point 1) n'est pas touché. Les DoT des ennemis ne changent pas ; Malefic ne change pas la lecture (Siphon Life lit
la valeur du DoT, pas le double du prochain tic).

**Sort de classe, hors de la main, relançable.** Décisions du joueur du 14/12/2026 (rejouable dans le tour ; puis, au
codage, sort de classe à la place d'une carte permanente en main) :

1. Siphon Life est un **sort de classe** : une place à part, hors de la main (comme un pouvoir héroïque), présente
   pendant tout le combat. Ce n'est pas une carte : jamais en main, dans la pioche, la défausse, la pile épuisée ni le
   deck ; elle ne compte pas dans `HAND_MAX` (main de 5 cartes comme les autres classes). Lancée, elle reste à sa
   place : elle se relance dans le même tour dès qu'il y a de nouveau au moins 1 Soul Shard et 1 mana. Sa fiche est
   écrite comme une carte (nom, coût, école, texte, effets, `minRes`) pour réutiliser coût, Surge, texte et infobulle.
2. Injouable à 0 Soul Shard (`minRes = 1`, raison `resource` : « Not enough Soul Shards. »). C'est sa seule limite
   en dehors du mana.
3. Lancer le sort n'est pas jouer une carte : ni compteurs de cartes du tour, ni Curse of Tongues, ni effets « each
   card played », et rien ne peut la défausser, l'épuiser, la copier, la transformer (Hex), la retirer, la proposer en
   récompense, la vendre ni l'améliorer au feu de camp (elle n'est dans aucune pile). Les talents, bibelots et épiques
   qui la nomment la changent (§ 6, § 7, § 8) par la notification `onClassSpell` et le crochet `spellCost`.
4. Jouable à PV pleins (décision du joueur) : le soin au-delà des PV max est perdu, les Soul Shards aussi.

**Borne du soin.** Chaque Siphon Life coûte 1 mana et ne rend que 5 PV par Soul Shard dépensé ; chaque Soul Shard
coûte 3 PV. Sur un combat, le soin total est donc au plus 5/3 des PV payés (un gain net de 2/3 des PV payés au mieux),
et chaque encaissement coûte 1 mana. La rejouer ne crée aucun soin : elle permet seulement d'encaisser, de payer
encore, puis de réencaisser. Aucun effet ne garde des Soul Shards après Siphon Life sans les retirer du plafond du
soin (Soul Link, § 4.3).

**Cas limites.**

| Situation | Résultat |
|---|---|
| Ennemi endormi (Asleep, Swamp of Sorrows) | son DoT compte ; Siphon Life ne fait aucun dégât et ne le réveille pas |
| Ennemi qui ne peut pas porter de DoT | compte 0 |
| Ennemi mort | compte 0 : son DoT disparaît avec lui |
| Ennemi sous Malefic | son DoT compte à sa valeur (pas doublé) |
| DoT total 0 | soin 0, Soul Shards dépensés quand même ; l'aperçu de la pastille affiche « +0 » |
| PV pleins | jouable ; le soin au-delà des PV max est perdu ; Soul Shards dépensés quand même |
| 0 Soul Shard | injouable (« Not enough Soul Shards. ») |
| Tour gratuit | coûte 0 mana, à chaque fois |
| Interrupt ennemi (Kick, Watch) | aucun effet : Siphon Life n'est pas un Cast |
| Curse of Tongues (Duskwood) | aucun effet : Siphon Life n'est pas une carte jouée (et ne compte pas comme première carte du tour) |
| Mortal Wound (Wetlands), Veil of Shadow (Blackrock) | soin divisé par deux, comme tout soin |
| Fin du combat avec des Soul Shards | perdus, aucun soin |

### 1.4 Malefic, l'accélération des DoT

État posé sur un ennemi, à durée (⌛, debuff) : `Malefic` — « Its DoT ticks for double, then is halved instead of
losing 1. »

Nom : la carte qui le pose s'appelle **Malefic Grasp** (Warlock Affliction de Mists of Pandaria : un canal qui fait
frapper les DoT de la cible plus vite). L'état prend le mot court **Malefic** (`Apply Malefic 2 ⌛`). Vérifié :
aucun état, mot-clé, condition, mot de règle ni carte du jeu ne porte ce nom (`Core/Language.lua`, `Data/`, états des
zones). La carte Malefic Rapture de la fiche du 12/12/2026 est retirée (remplacée par Soul Rot, § 4.2) : trois noms
en « Malefic » se seraient confondus.

**Règle exacte du tic sous Malefic.** Au tic (début du tour du porteur, ou tic déclenché par une carte :
Conflagrate, Harvest) :

1. dégâts = 2 × DoT (sans Absorb, comme tout tic) ;
2. si l'ennemi meurt, son DoT disparaît avec lui ;
3. sinon, DoT = moitié du DoT, arrondie vers le bas (au lieu de DoT − 1) ; à 0, le DoT disparaît.

| DoT | Sans Malefic : tics successifs | Avec Malefic 2 ⌛ : tics successifs, puis sans |
|---|---|---|
| 20 | 20, 19, 18, 17 (74 en 4 tours) | 40, 20, puis 5, 4 (69 en 4 tours) |
| 10 | 10, 9, 8, 7 | 20, 10, puis 2, 1 |
| 3 | 3, 2, 1 | 6, 2, puis fin |
| 1 | 1, puis fin | 2, puis fin |

Malefic avance les dégâts : plus en deux tours (60 contre 39 pour DoT 20), moins à partir du quatrième, et le DoT
restant est divisé par quatre. Sur un petit DoT (3 ou moins), la moitié coûte autant que − 1 : Malefic est un bonus
presque gratuit, de peu de dégâts.

**Durée.** Debuff à durée sur un ennemi (`Core/Statuses.lua`) : posé pendant le tour du joueur, il baisse de 1 à la
fin du round. Malefic 1 ⌛ couvre le tic du prochain tour ennemi ; Malefic 2 ⌛ couvre les deux suivants.
Ré-empilement : les tours s'additionnent, comme les autres debuffs à durée.

**Cas limites.**

| Situation | Résultat |
|---|---|
| Ennemi endormi | le tic sous Malefic fait ses dégâts doublés ; c'est un dégât, il réveille comme un tic normal |
| Ennemi sans DoT | Malefic se pose et dure ; il n'agit que si un DoT est posé avant la fin |
| DoT 1 | tic de 2, puis 0 : le DoT disparaît (comme sans Malefic) |
| Agony (« Enemy DoT no longer drops ») | Malefic l'emporte : la moitié s'applique quand même. Après Malefic, Agony garde ce qui reste |
| Crochets `dotDecay` (talents, épiques d'autres classes) | ignorés sous Malefic : la moitié remplace la baisse |
| Bonus de Soul Shards | rien ne change : il est fixé à la pose du DoT |
| Siphon Life | lit la valeur du DoT, pas le tic doublé ; après un tic sous Malefic, elle lit la moitié |
| Fel Hide (Infernals de Nefarian, § 5.1) | aucun effet sur le tic : Fel Hide épargne les tics, le tic doublé fait 2 × DoT |
| Immunité aux debuffs | aucune dans le jeu aujourd'hui ; un ennemi qui en aurait une ne porterait pas Malefic |

**Où il apparaît.** Malefic est un pilier de la classe : la carte qui le pose est au deck de départ, chaque voie a
sa lecture.

| Carte | Voie | Texte | Lecture |
|---|---|---|---|
| Malefic Grasp | départ | `Surge: apply Malefic 2 ⌛` | une cible, deux tics ; dépense les Soul Shards : concurrente de Siphon Life |
| Soul Rot | Affliction | `Surge: apply Malefic 1 ⌛ to all` | tous les ennemis, un tic : finir un groupe d'un coup, au risque de perdre la fenêtre de Siphon Life |
| Conflagrate | Destruction | `Pay 3 HP. / Deal 4. / The target's DoT deals its damage. / Cooldown 2.` | le coup de grâce : sous Malefic, le tic doublé part tout de suite, pendant le tour du joueur |
| Summon Felhunter | Demonology | `Demon. / End of turn: apply Malefic 1 ⌛ to the last target.` | l'accélération sans dépense de Soul Shards, mais à chaque tour : le DoT de la cible ne s'accumule plus |

Les coups `DoT:` (Incinerate, Chaos Bolt, Eradication) lisent la présence d'un DoT au moment où ils résolvent.
Malefic ne retire le DoT que s'il est à 1 : jouer Incinerate avant ou après Conflagrate revient au même, sauf ce cas.

### 1.5 Main de 5 et emplacement du sort

Le Warlock pioche 5 cartes et garde la limite de main de 10, comme les autres classes ; Siphon Life est dans son
emplacement, hors de la main. Une carte qui donne « draw 1 » pioche toujours une carte du deck, et un effet qui réduit
la pioche (Web) ne touche pas Siphon Life.

### 1.6 Démons

Repris de la fiche précédente : un démon est une Power à la plaque `Demon.` (mot de plaque déjà déclaré dans
`Core/Language.lua`). Un seul démon à la fois : un nouveau démon remplace l'ancien, qui part dans les cartes épuisées
(`slot = "demon"`, `replacedTo = "exhaust"`, déjà gérés par `Core/Combat.lua`). Le démon agit à la fin du tour du
joueur (`onTurnEnd`). « The demon acts now. » (Hand of Gul'dan) déclenche tout de suite son effet de fin de tour, une
fois de plus ; sans démon, Hand of Gul'dan ne fait que ses dégâts. La condition `Demon:` (déjà déclarée) vaut « si
un démon est en jeu ». Les démons qui lisent les Soul Shards les lisent au moment où ils agissent.

### 1.7 Les tensions de la boucle

Écrites pour que les cartes, l'interface et les bots les montrent :

1. **La fin du combat efface les Soul Shards.** Le dernier ennemi mort au début de son tour par un DoT (cas
   fréquent) termine le combat avant le tour suivant du joueur : les Soul Shards gardés sont perdus.
2. **La mort d'un ennemi emporte son DoT.** Contre plusieurs ennemis, le DoT total chute à chaque mort : il faut
   encaisser pendant le tour qui précède la première mort. Malefic avance les morts d'un tour : la fenêtre de Siphon
   Life se ferme un tour plus tôt (§ 2.1, variante).
3. **Accélérer puis encaisser ne rend presque rien.** Malefic Grasp dépense tous les Soul Shards : Siphon Life,
   jouée après dans le même tour, n'a que les Soul Shards repayés depuis (5 PV par carte payante). Au tour suivant,
   elle lit un DoT déjà divisé par deux, ou par quatre.
4. **Encaisser puis accélérer est le bon ordre, et il coûte.** Après Siphon Life, il n'y a plus de Soul Shard pour
   Malefic Grasp : il faut une carte payante entre les deux (3 PV, une carte, souvent 1 mana), et 1 mana pour chaque
   Surge. Le tour qui fait les deux ne fait presque rien d'autre. Et les Soul Shards dépensés ne renforcent plus les
   DoT posés ensuite.
5. **Accélérer sans encaisser raccourcit le combat, mais les PV payés ne reviennent pas.** C'est le bon choix quand
   le prochain coup ennemi coûte plus que ce que Siphon Life rendrait (§ 2.2).
6. **Accélérer coûte des dégâts sur un combat long.** Malefic divise le stock de DoT : au-delà de trois tics, le
   DoT normal aurait fait plus, et les encaissements suivants lisent un DoT plus petit.
7. **Le paiement ne tue pas.** À PV bas, les cartes `Pay` deviennent injouables : sans paiement, pas de Soul Shard,
   donc ni Siphon Life ni Malefic Grasp. Le Warlock doit encaisser avant de tomber trop bas.
8. **Garder ou encaisser.** Les Soul Shards gardés renforcent les DoT suivants (et les démons de Demonology) ; les
   dépenser soigne ou accélère, mais remet le bonus à 0.

**« Toujours encaisser puis accélérer » est-il une routine sans coût ?** Non, à cause du point 4 : les deux Surges
partagent les Soul Shards. Sans cette règle (Malefic Grasp payée en PV au lieu de dépenser les Soul Shards), la
séquence « encaisser, puis Malefic Grasp » coûterait 3 PV et 2 mana sans rien perdre, et se jouerait à chaque tour :
c'est pourquoi Malefic Grasp est une Surge. Il reste une routine raisonnable quand le boss annonce un gros coup, ce
qui est voulu : c'est le jeu bien fait (lire l'intention, encaisser, payer, accélérer), pas un réflexe gratuit.
Contre un combat long sans gros coup annoncé, ne pas accélérer vaut mieux (point 6).

## 2. Exemples chiffrés

Exemples écrits à la main, sans simulation. Les intentions des ennemis sont fixées pour l'exemple. Rappel : un DoT
fait ses dégâts au début du tour de son porteur, puis baisse de 1 (de moitié sous Malefic) ; le DoT ignore l'Absorb
et le Block. Sundered (Combo de VanCleef) n'est pas compté, pour la lecture.

### 2.1 Trois ennemis (Westfall : Riverpaw Gnoll A 20 PV, Riverpaw Gnoll B 20 PV, Riverpaw Mystic 15 PV)

Deck : départ + Seed of Corruption + Unstable Affliction (12 cartes). Intentions : chaque Gnoll mord pour 7, le
Mystic frappe pour 4 (18 par tour). Début du combat : Orb of Soran'ruk pose DoT 2 sur chacun (sans bonus).

**Tour 1** (70 PV, 0 Soul Shard, 3 mana). Main : Corruption, Seed of Corruption, Shadow Bolt, Demon Skin, Malefic
Grasp, Siphon Life.

| Carte | PV | Soul Shards | Effet | DoT A / B / Mystic |
|---|---|---|---|---|
| Corruption → A | 67 | 1 | DoT 3 + 1 | 6 / 2 / 2 |
| Seed of Corruption | 64 | 2 | DoT 2 + 2 à tous | 10 / 6 / 6 |
| Shadow Bolt → Mystic | 64 | 2 | Mystic 15 → 9 | 10 / 6 / 6 |
| Demon Skin | 64 | 2 | 5 Absorb | 10 / 6 / 6 |

Siphon Life rendrait maintenant min(22, 2 × 5) = 10. Tour des ennemis : tics A 20 → 10 (DoT 9), B 20 → 14 (DoT 5),
Mystic 9 → 3 (DoT 5) ; 18 de coups − 5 Absorb → 51 PV. DoT total : 19.

**Tour 2** (51 PV, 2 Soul Shards). Main : Corruption, Unstable Affliction, Shadow Bolt, Demon Skin, Demon Skin,
Siphon Life. Corruption → B : 48 PV, 3 Soul Shards, DoT 3 + 3 → B 11. Unstable Affliction → A : 45 PV, 4 Soul
Shards, DoT 6 + 4 → A 19. DoT total 19 + 11 + 5 = 35. Au prochain tour ennemi, les trois meurent sur leur tic : c'est
le dernier tour pour encaisser.

| Moment | Ce qui se passe | PV payés | PV rendus | PV à la fin |
|---|---|---|---|---|
| **Bon** : tour 2, avant les tics mortels | Siphon Life : min(35, 4 × 5) = 20 → 65 ; puis Shadow Bolt sur B (14 → 8) pour qu'il meure au tic | 12 | 20 | 65 |
| **Moyen** : tour 1, à la place de Demon Skin | Siphon Life : min(22, 10) = 10, mais 64 + 10 dépasse 70 : 6 rendus, 4 perdus ; 18 coups sans Absorb → 52 ; tour 2 : Corruption et Unstable Affliction posent DoT 3 + 1 et 6 + 2 ; Siphon Life : 2 Soul Shards → 10 ; Shadow Bolt sur B pour qu'il meure au tic | 12 | 6 + 10 = 16 | 56 |
| **Mauvais** : garder les Soul Shards « pour plus tard » | tour 2 sans Siphon Life (Shadow Bolt sur B, Demon Skin) ; les trois ennemis meurent au début de leur tour, le combat finit, 4 Soul Shards perdus | 12 | 0 | 45 |

**Ce que Malefic change (variante).** Au tour 1, Malefic Grasp sur A à la place de Demon Skin (dépense 2 Soul
Shards) : A meurt sur son tic doublé (2 × 10 = 20) dès le premier tour ennemi, sans mordre. Le joueur évite 7 de
dégâts mais perd 5 d'Absorb (53 PV au lieu de 51 après le tour ennemi), et perd la fenêtre de Siphon Life sur A (9 à 19 de DoT au
tour 2) ainsi que le bonus de 2 Soul Shards au tour 2. Tour 2 : Corruption puis Unstable Affliction sur B (DoT 5 + 4
+ 8 = 17), Siphon Life : 2 Soul Shards → 10, B et le Mystic meurent au tic. Fin à 57 PV au lieu de 65 : accélérer
contre un groupe qui meurt de toute façon au tour suivant coûte 8 PV. Soul Rot (Malefic à tous) ferait pareil sur
les trois : le combat finit un tour plus tôt, sans rien rendre.

À retenir : contre plusieurs ennemis, le DoT dépasse vite le plafond ; ce qui limite est le nombre de Soul Shards et
la mort des ennemis. Accélérer n'y sert que si un ennemi va frapper fort ou soigner (Mystic), et après l'encaissement.

### 2.2 Un boss (Westfall : Edwin VanCleef, 98 PV)

Deck : départ + Immolate + Conflagrate + Incinerate (13 cartes ; mains fixées pour l'exemple). Intentions : Combo
(10 × 2), Kick (9), Mortal Strike (22), Parry. À 49 PV, son attaque suivante est remplacée par l'appel de deux
Defias Henchmen (11 PV, Stab 5 chacun ; ils fuient à sa mort). Début du combat : Orb of Soran'ruk, DoT 2.

**Tours communs.**

| Tour | Cartes (dans l'ordre) | PV | Soul Shards | VanCleef | DoT |
|---|---|---|---|---|---|
| 1 | Corruption (DoT 3 + 1), Shadow Bolt ×2, Demon Skin | 67 | 1 | 86 | 6 |
| ennemi 1 | tic 6 (86 → 80, DoT 5) ; Combo 20 − 5 | 52 | 1 | 80 | 5 |
| 2 | Corruption (DoT 3 + 2), Immolate (Deal 3, DoT 4 + 3), Conflagrate (Deal 4, le DoT 17 frappe tout de suite, DoT 16), Incinerate (6 + 3) : 47, sous 49 | 43 | 4 | 47 | 16 |
| ennemi 2 | tic 16 (47 → 31, DoT 15) ; l'appel remplace Kick : deux Henchmen, aucun coup | 43 | 4 | 31 | 15 |

**Tour 3, le tour décisif** (43 PV, 4 Soul Shards, VanCleef 31 PV et DoT 15 ; il annonce Mortal Strike 22, les
Henchmen Stab 5 chacun). Main : Corruption, Malefic Grasp, Shadow Bolt, Demon Skin, Demon Skin, Siphon Life. Pour
tuer VanCleef sur son tic avant Mortal Strike : DoT ≥ 31 sans Malefic, DoT ≥ 16 avec.

| Ligne | Ordre | PV payés (combat) | PV rendus | PV à la fin | Durée |
|---|---|---|---|---|---|
| **Bon** : encaisser, payer, accélérer | Siphon Life à 4 Soul Shards : min(15, 20) = 15 → 58 ; Corruption : 55, 1 Soul Shard, DoT 15 + 4 = 19 ; Malefic Grasp (dépense 1) ; Demon Skin. Tic 38 : VanCleef meurt avant Mortal Strike | 15 | 15 | 55 | 3 tours |
| **Moyen** : encaisser au plafond, sans accélérer | Corruption : 40, 5 Soul Shards, DoT 15 + 8 = 23 ; Siphon Life : 23 → 63 ; Shadow Bolt (31 → 25) ; Demon Skin. Tic 23 : il reste 2 PV ; Mortal Strike 22 − 5 et deux Stab : 36 ; tour 4, Shadow Bolt le tue | 15 | 23 | 36 | 4 tours |
| **Mauvais** : accélérer, puis encaisser | Malefic Grasp (dépense 4) ; Corruption : 40, 1 Soul Shard, DoT 19 ; Siphon Life : min(19, 5) = 5 → 45. Tic 38 : il meurt. S'il avait survécu, Siphon Life aurait lu 9 au tour suivant | 15 | 5 | 45 | 3 tours |
| **Accélérer sans encaisser** | Corruption : 40, 5 Soul Shards, DoT 23 ; Malefic Grasp (dépense 5) ; Shadow Bolt ; Demon Skin. Tic 46 : il meurt | 15 | 0 | 40 | 3 tours |

À retenir :

- Le bon ordre rend moins que la ligne sans accélération (15 contre 23) : pour garder une carte payante entre les
  deux Surges, il encaisse à 4 Soul Shards au lieu de 5. C'est le coût de l'ordre (§ 1.7, point 4). Il gagne quand
  même 19 PV sur la ligne sans accélération parce qu'il évite Mortal Strike et les Henchmen.
- Le mauvais ordre utilise exactement les mêmes cartes que le bon : seul l'ordre change, et il rend 5 au lieu de 15.
- Accélérer sans encaisser vaut mieux que ne pas accélérer ici (40 contre 36), parce que les coups évités (27 après
  Absorb) dépassent le soin perdu (23). Contre un boss sans gros coup annoncé, c'est l'inverse.

## 3. Deck de départ

| Carte | Nombre | Rôle |
|---|---|---|
| Shadow Bolt | 3 | dégâts directs sans coût en PV |
| Demon Skin | 4 | défense |
| Corruption | 2 | le DoT payé en PV : la boucle dès le tour 1 |
| Malefic Grasp | 1 | l'accélération : l'autre façon de dépenser les Soul Shards |

Deux cartes payantes sur dix : 1 par tour en moyenne. Life Tap, au deck de départ dans la version du 12/12/2026, passe
dans la voie Demonology (§ 4.3), où le paiement sans DoT sert à garder les Soul Shards hauts ; Malefic Grasp prend sa
place. Avec Orb of Soran'ruk, Siphon Life rend déjà quelque chose au tour 2 d'un combat contre plusieurs ennemis.

## 4. Les 34 cartes

Colonnes : **Niv.** = niveau de classe qui débloque la carte (§ 9) ; dans les textes, « / » sépare les clauses
(`\n`) ; plaques (`Power.`, `Demon.`, `Cast.`) en tête, `Cooldown N.` et `Exhaust.` en fin ; **Amélioré** = palier
+1. Les paliers +2 et +3 suivent `docs/ameliorations.md` au codage (même règle que les autres classes : +2 relève le
chiffre principal, +3 ajoute un mot de plaque ou un effet). Toutes les cartes tiennent en quatre lignes de 22
caractères. Toutes les cartes du Warlock sont à 0, 1 ou 2 mana ; aucune ne dépend d'une règle cachée : `Pay N HP.`
est expliqué par son infobulle, le bonus de Soul Shard par celle de la ressource, Malefic par celle de l'état.

### 4.1 Départ (rareté basic) et sort de classe

| id | Nom | École | Coût | Type | Texte | Amélioré | Icône |
|---|---|---|---|---|---|---|---|
| `shadow_bolt` | Shadow Bolt | Shadow | 1 | Attack | Deal 6. | Deal 9. | Spell_Shadow_ShadowBolt |
| `demon_skin` | Demon Skin | Shadow | 1 | Skill | Gain 5 Absorb. | Gain 8 Absorb. | Spell_Shadow_RagingScream |
| `corruption` | Corruption | Shadow | 0 | Skill | Pay 3 HP. / Apply DoT 3 | Pay 3 HP. / Apply DoT 5 | Spell_Shadow_AbominationExplosion |
| `malefic_grasp` | Malefic Grasp | Shadow | 1 | Skill | Surge: apply Malefic 2 ⌛ | (coût 0) | Spell_Shadow_CurseOfAchimonde (l'icône du sort, de MoP, manque au paquet) |
| `siphon_life` | Siphon Life | Shadow | 1 | Skill | Surge: heal equal to the DoT on all enemies, up to 5 per Soul Shard. | (pas d'amélioration au feu de camp ; Soul Siphon : 6 par Soul Shard) | Spell_Shadow_Requiem |

Corruption à DoT 3 au lieu de SW: Pain 5 (Priest, 1 mana) : 0 mana, et le bonus de Soul Shard l'amène à 4 ou plus.
Malefic Grasp : `minRes = 1` (« Not enough Soul Shards. »), une cible ; l'amélioration baisse le coût plutôt que la
durée, parce qu'un Malefic plus long n'est pas toujours meilleur (§ 1.4).

### 4.2 Affliction (10 : DoT sur tous ; 5 communes, 3 inhabituelles, 2 rares)

| id | Nom | Rareté | Niv. | Coût | Type | Texte | Amélioré | Icône |
|---|---|---|---|---|---|---|---|---|
| `seed_of_corruption` | Seed of Corruption | common | 1 | 1 | Skill | Pay 3 HP. / Apply DoT 2 to all | Pay 3 HP. / Apply DoT 3 to all | Spell_Shadow_SeedOfDestruction |
| `unstable_affliction` | Unstable Affliction | common | 1 | 1 | Skill | Pay 3 HP. / Apply DoT 6 | Pay 3 HP. / Apply DoT 9 | Spell_Shadow_UnstableAffliction_3 |
| `curse_of_exhaustion` | Curse of Exhaustion | common | 1 | 1 | Skill | Apply DoT 3 / Apply Demoralized 2 ⌛ | Apply DoT 5 / Apply Demoralized 2 ⌛ | Spell_Shadow_GrimWard |
| `haunt` | Haunt | common | 1 | 1 | Attack | Deal 6. / DoT: draw 1. | Deal 9. / DoT: draw 1. | Ability_Warlock_Haunt |
| `soul_rot` | Soul Rot | common | 1 | 1 | Skill | Surge: apply Malefic 1 ⌛ to all | (coût 0) | INV_Ability_Warlock_SoulRot |
| `dark_pact` | Dark Pact | uncommon | 1 | 0 | Skill | Pay 6 HP. / Gain 10 Absorb. | Pay 6 HP. / Gain 14 Absorb. | Spell_Shadow_DarkRitual |
| `soul_swap` | Soul Swap | uncommon | 2 | 1 | Skill | Pay 3 HP. / Copy the target's DoT to each other enemy. / Exhaust. | (coût 0) | ability_warlock_soulswap |
| `agony` | Agony | rare | 4 | 1 | Power | Power. / Enemy DoT no longer drops, except under Malefic. | (coût 0) | Spell_Shadow_CurseOfSargeras |
| `death_coil` | Death Coil | uncommon | 6 | 1 | Attack | Pay 3 HP. / Deal 6. / Apply Stunned 1 ⌛ / Cooldown 3. | Pay 3 HP. / Deal 9. / Apply Stunned 1 ⌛ / Cooldown 3. | Spell_Shadow_DeathCoil |
| `summon_darkglare` | Summon Darkglare | rare | 7 | 2 | Power | Demon. / End of turn: apply DoT 3 to all | Demon. / End of turn: apply DoT 4 to all | INV_BeholderWarlock |

Seed of Corruption reste sous Mind Sear (DoT 5 à tous, 1 mana) : avec 3 Soul Shards, elle pose 5 à chacun. Soul Swap
copie la valeur du DoT de la cible (sans bonus de Soul Shard, § 1.2) : posée après Unstable Affliction, elle étale
le DoT profond sur tous. Soul Rot remplace Malefic Rapture : c'est la lecture Affliction de Malefic (tous les
ennemis, un seul tic) ; elle finit un groupe un tour plus tôt, et ferme la fenêtre de Siphon Life d'autant. Agony
supprime la baisse de 1 (`dotDecay` à 0) mais pas la moitié de Malefic : contre un boss, le DoT ne baisse plus entre
deux accélérations. Death Coil remplace l'ancien drain : un Stunned, sans soin. Curse of Exhaustion est la défense
d'Affliction sans coût en PV ; son nom évite les Curses de Duskwood (Curse of Weakness et Curse of Tongues existent
déjà).

### 4.3 Demonology (10 : démon et Soul Shards gardés ; 4 communes, 4 inhabituelles, 2 rares)

| id | Nom | Rareté | Niv. | Coût | Type | Texte | Amélioré | Icône |
|---|---|---|---|---|---|---|---|---|
| `summon_imp` | Summon Imp | common | 1 | 1 | Power | Demon. / End of turn: deal 2 + 1 per Soul Shard to a random enemy. | Demon. / End of turn: deal 3 + 1 per Soul Shard to a random enemy. | Spell_Shadow_SummonImp |
| `summon_voidwalker` | Summon Voidwalker | common | 1 | 1 | Power | Demon. / Pay 3 HP. / End of turn: +2 Absorb, +1 per Soul Shard. | Demon. / Pay 3 HP. / End of turn: +3 Absorb, +1 per Soul Shard. | Spell_Shadow_SummonVoidWalker |
| `demonbolt` | Demonbolt | common | 1 | 1 | Attack | Pay 3 HP. / Deal 7. / Demon: deal 1 more per Soul Shard. | Pay 3 HP. / Deal 10. / Demon: deal 1 more per Soul Shard. | INV_DemonBolt |
| `spell_lock` | Spell Lock | common | 1 | 0 | Skill | Interrupt the target's cast. / Demon: draw 1. / Cooldown 2. | (Cooldown 1) | Spell_Shadow_MindRot |
| `soul_link` | Soul Link | uncommon | 1 | 1 | Power | Power. / Siphon Life: spend 1 fewer Soul Shard. | Power. / Siphon Life: spend 2 fewer Soul Shards. | ability_warlock_SoulLink |
| `life_tap` | Life Tap | uncommon | 1 | 0 | Skill | Pay 3 HP. / +1 mana. | Pay 3 HP. / +1 mana. / Draw 1. | Spell_Shadow_BurningSpirit |
| `hand_of_guldan` | Hand of Gul'dan | uncommon | 2 | 1 | Attack | Pay 3 HP. / Deal 5 to all. / The demon acts now. | Pay 3 HP. / Deal 7 to all. / The demon acts now. | ability_warlock_handofguldan |
| `soulstone` | Soulstone | rare | 4 | 1 | Power | Power. / Last Breath: stay at 1 HP, heal 10. | Power. / Last Breath: stay at 1 HP, heal 15. | Spell_Shadow_SoulGem |
| `summon_felhunter` | Summon Felhunter | uncommon | 6 | 1 | Power | Demon. / End of turn: apply Malefic 1 ⌛ to the last target. | (coût 0) | Spell_Shadow_SummonFelHunter |
| `summon_felguard` | Summon Felguard | rare | 7 | 2 | Power | Demon. / Pay 6 HP. / End of turn: deal 2 per Soul Shard to the last target. | Demon. / Pay 6 HP. / End of turn: deal 3 per Soul Shard to the last target. | Spell_Shadow_SummonFelGuard |

Soul Link : Siphon Life laisse 1 Soul Shard (2 amélioré), et le plafond du soin ne compte que les Soul Shards
dépensés (5 Soul Shards avec Soul Link : soin jusqu'à 20, 1 reste). Sans cette règle, Siphon Life rejouable
réencaisserait sans fin les mêmes Soul Shards gardés. Le démon garde ainsi sa force après l'encaissement. Life Tap
(paiement sans DoT, +1 mana) remplace Health Funnel : la voie qui garde ses Soul Shards hauts a besoin d'un
paiement qui ne sert qu'à ça. Summon Felhunter est la lecture Demonology de Malefic : l'accélération sans dépense
de Soul Shards, mais imposée à chaque tour sur la dernière cible (le DoT de cette cible ne s'accumule plus ; on change
de démon pour arrêter). Il remplace le Felhunter qui interrompait : Spell Lock reste l'Interrupt de la classe.
« last target » = `c.player.lastTarget` (déjà existant) ; s'il est mort, un ennemi au hasard. Soulstone est le Last
Breath de la classe : un soin unique, pas une source régulière.

### 4.4 Destruction (10 : un DoT profond et des coups qui le lisent ; 4 communes, 4 inhabituelles, 2 rares)

| id | Nom | Rareté | Niv. | École | Coût | Type | Texte | Amélioré | Icône |
|---|---|---|---|---|---|---|---|---|---|
| `immolate` | Immolate | common | 1 | Fire | 1 | Attack | Pay 3 HP. / Deal 3. / Apply DoT 4 | Pay 3 HP. / Deal 4. / Apply DoT 6 | Spell_Fire_Immolation |
| `incinerate` | Incinerate | common | 1 | Fire | 1 | Attack | Deal 6. / DoT: deal 3 more. | Deal 8. / DoT: deal 4 more. | Spell_Fire_Burnout |
| `conflagrate` | Conflagrate | common | 1 | Fire | 1 | Attack | Pay 3 HP. / Deal 4. / The target's DoT deals its damage. / Cooldown 2. | Pay 3 HP. / Deal 6. / The target's DoT deals its damage. / Cooldown 2. | Ability_Warlock_Backdraft |
| `shadow_ward` | Shadow Ward | common | 1 | Shadow | 0 | Skill | Pay 3 HP. / Gain 8 Absorb. | Pay 3 HP. / Gain 11 Absorb. | Spell_Shadow_AntiShadow |
| `chaos_bolt` | Chaos Bolt | uncommon | 1 | Fire | 2 | Attack | Cast. / Pay 6 HP. / Deal 18. / DoT: deal 8 more. | Cast. / Pay 6 HP. / Deal 24. / DoT: deal 10 more. | Ability_Warlock_ChaosBolt |
| `rain_of_fire` | Rain of Fire | uncommon | 1 | Fire | 2 | Attack | Cast. / Deal 11 to all. | Cast. / Deal 15 to all. | Spell_Shadow_RainOfFire |
| `soul_fire` | Soul Fire | uncommon | 2 | Fire | 1 | Attack | Surge: deal 7 per Soul Shard. | Surge: deal 9 per Soul Shard. | Spell_Fire_Fireball02 |
| `eradication` | Eradication | rare | 4 | Fire | 1 | Power | Power. / Attacks deal 3 more to an enemy with DoT. | (coût 0) | Ability_Warlock_Eradication |
| `shadowfury` | Shadowfury | uncommon | 6 | Shadow | 1 | Skill | Pay 3 HP. / Deal 4 to all. / Apply Stunned 1 ⌛ to all / Cooldown 4. | Pay 3 HP. / Deal 7 to all. / Apply Stunned 1 ⌛ to all / Cooldown 4. | ability_warlock_shadowfurytga |
| `summon_infernal` | Summon Infernal | rare | 7 | Fire | 2 | Power | Demon. / End of turn: deal 5 to all. | Demon. / End of turn: deal 7 to all. | Spell_Shadow_SummonInfernal |

Conflagrate est la lecture Destruction de Malefic : « The target's DoT deals its damage. » (texte d'Envenom, déjà
codé : `tickDot`) fait partir le tic tout de suite. Sans Malefic : dégâts = DoT, puis − 1. Sous Malefic : dégâts =
2 × DoT, puis moitié, pendant le tour du joueur ; Siphon Life jouée ensuite lit donc la moitié : le bon ordre est
Siphon Life, puis Conflagrate. Le tic de Conflagrate ne consomme pas de tour de Malefic (la durée baisse à la fin du
round). Passée de 0 à 1 mana, avec Cooldown 2 : un tic immédiat d'un DoT de 20 vaut 20 dégâts.

Soul Fire est la troisième façon de dépenser les Soul Shards : 5 Soul Shards = 35 dégâts (1 mana) au lieu de 25 PV ou
d'un Malefic. Chaos Bolt interrompu (Kick de VanCleef) a coûté ses 6 PV et donné ses 2 Soul Shards. `minRes = 1` pour
Soul Fire, comme Siphon Life et Malefic Grasp.

Cartes de l'ancienne fiche retirées : Drain Life, Drain Soul et l'ancien Siphon Life (soins réguliers : le soin
passe par le seul sort de classe), Shadowburn (Soul Shards gagnés par les morts), Curse of Weakness (nom pris à
Duskwood), Dark Harvest et Demonic Sacrifice (gagnaient des Soul Shards hors paiement), Dark Soul et la carte
Healthstone (devenus épique et bibelot). Retirées le 14/12/2026 : Malefic Rapture (remplacée par Soul Rot) et Health
Funnel (remplacée par Life Tap). Les sorts de soin du WoW d'origine restent absents : pas de difficulté artificielle,
mais pas de second soin massif.

### 4.5 Les trois voies

**Affliction — le DoT sur tous, encaissé avant la première mort.** Seed of Corruption et Curse of Exhaustion couvrent
tous les ennemis, Unstable Affliction et Soul Swap creusent puis étalent ; le DoT total dépasse vite 25, donc
Siphon Life rend le plafond dès 5 Soul Shards. Tour type : deux cartes payantes, une Seed of Corruption à 3 ou 4 Soul
Shards, Siphon Life le tour où les tics vont tuer le premier ennemi. Soul Rot sert quand un ennemi soigne ou va
frapper fort : elle finit le groupe un tour plus tôt, après l'encaissement. Agony sert le boss.

**Demonology — garder les Soul Shards hauts.** Les démons lisent les Soul Shards détenus quand ils agissent (Imp,
Voidwalker, Felguard, Demonbolt) : la voie paie pour monter à 5 et y rester, et encaisse rarement. Life Tap paie sans
poser de DoT ; Soul Link garde 1 ou 2 Soul Shards après Siphon Life ; Hand of Gul'dan fait agir le démon une fois de
plus ; Summon Felhunter accélère sans toucher aux Soul Shards. Tour type : démon posé au tour 1 ou 2, un paiement par
tour pour revenir au plafond, Siphon Life seulement quand les PV baissent ou avant la fin du combat. Risque : sans
démon, la voie est la plus faible ; Spell Lock (l'Interrupt) y est rangé pour lui donner un tour utile sans démon.

**Destruction — un DoT profond, des coups qui le lisent, le coup de grâce.** Immolate et Corruption posent le DoT
sur une cible ; Incinerate, Chaos Bolt et Eradication frappent plus fort si la cible a un DoT (condition `DoT:`,
existante) ; Conflagrate fait partir le tic, doublé sous Malefic. Soul Fire transforme le plafond en dégâts. Tour type
contre un boss : Immolate, Corruption, Siphon Life au plafond, une carte payante, Malefic Grasp, Conflagrate (tic
doublé tout de suite). La voie tient : elle a trois sorties pour les Soul Shards (soin, accélération, coup).

## 5. Cartes épiques (une par zone)

Gabarit des épiques (`docs/zones/cartes-de-zone.md`) : règle active dès le début du combat, deux lignes au plus,
`Epic.` puis « Déclencheur: Mot N. » ; l'à-côté (mot de règle, `L.rule`) donne la règle complète en 110 caractères
au plus. Noms de règle vérifiés uniques (ni carte, ni état, ni condition, ni mot-clé, ni mot de règle existant ;
« Misery », pris par une épique du Priest, et « Reap », move de Westfall, sont écartés). Les épiques ne donnent
jamais de Soul Shard (§ 1.2, point 2).

| Zone | Épique | Voie | Texte (base) | Mot de règle : à-côté | N (base / +1 / +2 / +3) | Icône | Ce qu'elle fait construire |
|---|---|---|---|---|---|---|---|
| 1 Westfall | Soul Leech | Destruction | `Siphon Life: Leech 50%.` | Leech : `Siphon Life also gains Absorb equal to N% of its heal, overheal included.` | 50 / 75 / 100 / 125 | Ability_Warlock_ImprovedSoulLeech | encaisser souvent, même à PV pleins (le soin perdu devient Absorb) ; simple, lisible en une fois |
| 2 Duskwood | Pandemic | Affliction | `DoT applied: Spread 1.` | Spread : `A card that applies DoT to one enemy also applies DoT N to each other enemy.` | 1 / 2 / 3 / 4 | Spell_Shadow_Contagion | Corruption, Unstable Affliction, Immolate deviennent des cartes à tous ; le DoT total monte avec le nombre d'ennemis |
| 3 Wetlands | Demonic Empowerment | Demonology | `Lost Soul Shards: Unleash 1.` | Unleash : `Each Soul Shard lost to the cap makes the demon act, N times per turn at most.` | 1 / 2 / 3 / 4 | Ability_Warlock_DemonicEmpowerment | rester à 5 et continuer de payer : le paiement perdu fait agir le démon |
| 4 Stranglethorn Vale | Fire and Brimstone | Destruction | `Attacks: Brimstone 1.` | Brimstone : `Each Attack that hits an enemy with DoT raises that DoT by N.` | 1 / 2 / 3 / 4 | Ability_Warlock_FireandBrimstone | un DoT unique qui grossit à chaque coup (Shadow Bolt, Incinerate, Conflagrate), puis Malefic |
| 5 Swamp of Sorrows | Dark Harvest | Affliction | `Siphon Life: Harvest 1.` | Harvest : `The first Siphon Life each turn then makes the DoT of the N enemies with the most DoT tick.` | 1 / 2 / 3 / 4 | Spell_Warlock_HarvestofLife | encaisser devient aussi un coup : le DoT lu pour le soin frappe tout de suite (doublé sous Malefic) |
| 6 Burning Steppes | Master Demonologist | Demonology | `End of turn: Mastery 3.` | Mastery : `End of turn with a demon in play: gain N Absorb, +1 per Soul Shard.` | 3 / 4 / 5 / 6 | Spell_Shadow_ShadowPact | la défense contre les gros coups de la zone 6, pour une voie qui garde ses Soul Shards |
| 7 Blackrock Mountain | Dark Soul | Affliction | `Soul Shards: Soulburn 7.` | Soulburn : `Soul Shards go up to N instead of 5.` | 7 / 8 / 9 / 10 | spell_Warlock_Soulburn | un plafond plus haut : plus de bonus de DoT et un Siphon Life jusqu'à 5 × N |

Par voie : Affliction 3, Demonology 2, Destruction 2. Textes : deux lignes, aucun « you / your ». Nouveaux
déclencheurs : `Siphon Life`, `Lost Soul Shards`, `Soul Shards`. Précisions :

- **Leech** compte le soin avant le plafond des PV (soin de 25 à 65/70 : 5 PV rendus, 25 × N % en Absorb), à chaque
  Siphon Life ; la rejouer n'ajoute rien de gratuit, puisque chaque Siphon Life dépense ses propres Soul Shards.
- **Spread** pose une valeur fixe, sans bonus de Soul Shard, une fois par carte (pas par cible : une carte à tous ne
  déclenche rien).
- **Unleash** ne compte que les Soul Shards perdus au plafond pendant un paiement (pas ceux de la fin du combat ni
  ceux dépensés par une Surge). Sans démon, rien.
- **Harvest** : bornée à la première Siphon Life de chaque tour depuis qu'elle est rejouable (sinon chaque paiement
  suivi d'un encaissement ferait un tic de plus). Le soin lit le DoT avant les tics ; chaque tic fait ses dégâts puis
  baisse comme un tic normal, ou de moitié sous Malefic (`Combat.tickDot`, déjà appelé par Envenom). Un ennemi tué
  ainsi ne donne rien d'autre.
- **Soulburn** relève le plafond par le crochet `resCap` (existant) ; Felcloth Bag et Demonic Knowledge s'y
  ajoutent (+1 chacun au-delà de N).

### 5.1 Class Call de Nefarian (Blackrock Mountain)

Décision du joueur du 14/12/2026 : contre le Warlock, le Class Call appelle des démons ennemis qui encaissent mal
les dégâts. Le Warlock reçoit aujourd'hui le repli (Demoralized, `BR.CLASS_CALL_DEFAULT` dans
`Core/ZoneRules/blackrock.lua`). Règle proposée :

1. **Appel** : à chaque Class Call, Nefarian dit « Warlocks, you shouldn't be playing with magic you don't
   understand. See what happens? » et appelle des **Infernals** jusqu'à en avoir 2 en vie (deux au premier appel ;
   au suivant, de quoi revenir à deux). Le Class Call revient tous les quatre tours de Nefarian (motif actuel :
   Veil, Shadow Flame, Tail Sweep, Class Call).
2. **Infernal** : sbire (`minion` : il fuit à la mort de Nefarian), 16 PV, un move « Immolation » : 4 dégâts au
   joueur à chaque tour. Deux Infernals : 8 par tour, en plus de Nefarian.
3. **Fel Hide** (état sans durée, sur l'Infernal) : `Hits deal half damage to it. DoT ticks deal full damage.` Les
   dégâts des coups qu'il subit sont divisés par deux, arrondis vers le bas : coups, coups à tous, démons. Les tics
   de DoT (début de son tour, Conflagrate, Harvest) ne sont pas réduits (décision du joueur du 14/12/2026) : le DoT
   est la réponse du Warlock aux Infernals.

**Avec la boucle.**

- Un Infernal porte du DoT comme un autre ennemi : Seed of Corruption ou Spread le couvrent, et Siphon Life lit ce
  DoT en entier. Ses tics font leurs dégâts entiers : DoT 6 le tue en trois tics (6 + 5 + 4 = 15, plus un coup), DoT
  8 sous Malefic en un seul (16).
- Les coups sont divisés par deux : Shadow Bolt lui fait 3, Rain of Fire 5. Le frapper est un mauvais usage du mana.
- Affliction couvre les Infernals de DoT et les lit avec Siphon Life avant leur mort ; Destruction les ignore et tue
  Nefarian (ils fuient), ou les finit par Conflagrate (un tic, donc non réduit).

## 6. Bibelots de classe (6)

| id | Nom | Rareté | Niv. | Effet | Icône |
|---|---|---|---|---|---|
| `orb_of_soranruk` | Orb of Soran'ruk | départ | 1 | `Start of each combat: apply DoT 2 to all enemies.` | INV_Misc_Orb_03 (à confirmer contre l'objet du jeu) |
| `healthstone` | Healthstone | common | 1 | `Once per combat, when HP drop below half: heal 8.` | INV_Stone_04 |
| `felcloth_bag` | Felcloth Bag | uncommon | 3 | `Soul Shards go up to 6.` | INV_Misc_Bag_FelclothBag |
| `black_book` | The Black Book | uncommon | 5 | `Each Demon card played: draw 1.` | INV_Misc_Book_06 |
| `infernal_stone` | Infernal Stone | rare | 7 | `The first Siphon Life each turn costs 0.` | INV_Stone_05 |
| `felheart_horns` | Felheart Horns | rare | 7 | `End of turn, if every enemy has DoT: gain 4 Absorb.` | INV_Helmet_08 (à confirmer) |

Orb of Soran'ruk amorce la boucle, comme Apprentice's Wand pour le Mage : un DoT déjà posé avant la première carte,
sans bonus de Soul Shard. Il remplace Healthstone comme bibelot de départ (le gabarit du GDD veut un bibelot de
départ qui lance la mécanique) ; Healthstone reste en bibelot commun de niveau 1, un appoint unique par combat.
« Demonic Rune » (ancienne fiche) est écarté : un bibelot commun porte déjà ce nom (`Data/Relics.lua`). Felcloth Bag
sert Demonology (plus de Soul Shards à lire), The Black Book aussi. Infernal Stone ne rend gratuite que la première
Siphon Life du tour : « Siphon Life costs 0 » sur une carte rejouable libérerait un mana à chaque encaissement et
rendrait le cycle « payer, encaisser » gratuit en mana. Felheart Horns sert Affliction.

## 7. Arbre de talents (24 points)

Forme : `docs/talents.md` (§ 2.1). Mécanique : Pay N HP, Soul Shards (1 par 3 PV payés, plafond 5, +1 DoT par Soul
Shard sur les DoT des cartes), Siphon Life (5 PV par Soul Shard au plus, rejouable), Malefic (tic double, puis
moitié). 70 PV : Toughness +2 par rang.

| Rangée (ouverte à) | Nœud | Rangs | Effet (texte de jeu, par rang) | Point d'accroche |
|---|---|---|---|---|
| 1 (0) | **Toughness** (générique) | 3 | `+2 max HP.` (+2 / +4 / +6) | PV de départ |
| 1 | **Improved Corruption** | 3 | `Corruption applies 1 more DoT.` (+1 / +2 / +3) | crochet `apply` (carte `corruption`) |
| 1 | **Nightfall** | 2 | 1 : `The first Malefic Grasp each combat costs 0.` 2 : `Malefic Grasp costs 0.` | crochet `cost` (carte `malefic_grasp`) |
| 1 | **Improved Demon Skin** | 3 | `Demon Skin grants 1 more Absorb.` (+1 / +2 / +3) | crochet `absorb` ou effet de carte |
| 2 (5) | **Soul Siphon** | 1 | `Siphon Life heals up to 6 per Soul Shard.` | constante `SIPHON_PER_SHARD` 5 → 6 |
| 2 | **Improved Shadow Bolt** | 1 | `Shadow Bolt deals 2 more.` | crochet `damage` (carte `shadow_bolt`) |
| 2 | **Provisions** (générique) | 1 | `Start each expedition with 50 more gold.` | or de départ |
| 3 (10) | **Specialization** (choix) | 1 | Affliction : `Cards that apply DoT to all apply 1 more to each.` Demonology : `Demons count 1 more Soul Shard.` Destruction : `Attacks deal 1 more to an enemy with DoT.` | `apply` (cible `all`) ; lecture des Soul Shards par les démons ; `damage` |
| 3 | **Grim Ward** | 1 | `The first card each turn that costs HP: gain 2 Absorb.` | `onPayHp` (premier du tour) |
| 3 | **Fel Domination** | 1 | `The first Demon card each combat costs 0.` | crochet `cost` |
| 3 | **Field Medic** (générique) | 1 | `Moving to the next zone heals 65% of max HP instead of 50%.` | `zoneHeal` |
| 4 (16) | **Demonic Knowledge** | 1 | `Soul Shard cap +1.` | crochet `resCap` |
| 4 | **Veteran's Arsenal** (générique) | 2 | comme le Warrior | phase `start` |
| 4 | **Unending Resolve** | 3 | `Once per expedition, a hit that would kill you leaves you at 1 HP.` / `… with 10 Absorb.` / `… with 20 Absorb.` | `preventDeath` + `c.tstate` (repris par l'expédition) ; Soulstone (Power) passe avant |

Total 24 points (3 + 3 + 2 + 3 / 1 + 1 + 1 / 1 + 1 + 1 + 1 / 1 + 2 + 3), 14 nœuds. Nœuds génériques : 7 points.
Le nœud « une fois par expédition » est Unending Resolve. Aucun nœud ne touche les ennemis ni la dureté des zones.
Soul Siphon est la seule amélioration de Siphon Life hors épique et bibelot (la carte ne s'améliore pas au feu de
camp). Improved Life Tap (version du 12/12/2026) devient Nightfall : Life Tap n'est plus au deck de départ, Malefic
Grasp si. Aucun nœud ne supposait « une fois par tour » ; Soul Siphon vaut pour chaque Siphon Life.

Ordre du bot (point de départ, à régler comme le Druid) : Improved Corruption 3, Nightfall 1, Toughness 1 (5 points),
Soul Siphon, Provisions, Improved Shadow Bolt, Toughness 3 (10), Specialization, Grim Ward, Field Medic, Nightfall 2,
Improved Demon Skin 1 (15), Improved Demon Skin 3, Demonic Knowledge, Unending Resolve 1, Fel Domination (20),
Veteran's Arsenal 2, Unending Resolve 3 (24). Voie du bot : Affliction.

**Codé le 14/12/2026** (`Data/Talents/warlock.lua`, nombres dans `ns.WarlockTalents` ; tests
`Sim/tests_talents_warlock.lua` ; harnais `Sim/ui_talents.lua`), sans réglage : nœuds, rangs et textes tels que
la table. Points d'accroche réels : Improved Corruption et Specialization Affliction par le crochet `apply`, qui
reçoit maintenant l'effet de la carte (`e.all` : « to all ») ; Improved Demon Skin par `block` (une fois par
Demon Skin, `c.cardCtx`) ; Nightfall et Fel Domination par `cost` et `onCardCommitted` (« la première » = la
première jouée, `c.cls.nightfall`, `c.cls.felDomination`) ; Grim Ward par `onPayHp` (`c.cls.grimRound`) ;
Specialization Demonology par `shardsFor` (Demonbolt, une carte, ne compte pas) ; Unending Resolve :
`c.tstate.unending`. Soul Siphon : `const.SIPHON_PER_SHARD` ; le texte de Siphon Life est tiré de la constante
(`Warlock.siphonText(c)` ; fiche posée au chargement avec la valeur du module ; en combat `Combat.spellText(c)`,
règle de classe `spellText`, que l'emplacement du sort doit lire). Icônes : prises parmi celles déjà embarquées
(les icônes du Warlock attendent `tools/build_media.py --icons-only`) ; à remplacer par `Art.talentIcons.warlock`.
Ordre de la fiche : l'étiquette « (20) » était sur Unending Resolve 1 (19e point), elle va après Fel Domination.

## 8. Ce que le moteur doit apprendre

### 8.1 Ce qui existe déjà

- `Pay N HP` : champ `payHp`, crochet `payHp`, `Combat.payHpOf`, `canPlay` (raison `hp`), stat `hpPaid`, notification
  `onPayHp` puis `Combat.loseHp(c, pay, "pay")` dans `playBody` (`Core/Combat.lua`).
- Ressource de classe `{ id, cap, keep }`, `Combat.gainRes`, crochet `resCap`, `minRes` (raison `resource`), mot-clé
  Surge (dépense tout), exemple « garder N après la Surge » : Predator du Druid (`Core/Classes/druid.lua`).
- Déclarations de langage : ressource `shards` (Soul Shard), condition `Demon`, plaque `Demon`, mot-clé `Pay N HP`
  (`Core/Language.lua`, l. 271, 295, 300, 325).
- DoT : état `pain`, `Combat.tickDot` (dégâts = DoT, puis baisse par le crochet `dotDecay`), notification
  `onDotTick`, effet `tickDot` (Envenom : « The target's DoT deals its damage. »), crochet `apply`, condition `DoT:`.
- États à durée sur un ennemi (debuff, baisse en fin de round, `Core/Statuses.lua`).
- Démons : `slot = "demon"`, `replacedTo = "exhaust"`, `onTurnEnd`, `c.player.lastTarget`, `Combat.strike`.
- Mort : `Combat.kill`, `onEnemyDeath` ; soin : crochet `heal`, `onHeal` ; Last Breath : `preventDeath`.
- Plafond de dégâts par coup (`maxHit`, Panzor) : précédent pour Fel Hide.
- Sbires appelés (`summon`, `minion = true`, fuite à la mort du boss) : Drakonids, Defias Henchmen.
- Grille de progression avec cartes hors grille : table `EXTRA` de `Sim/tests.lua` (l. 349).

### 8.2 Ce qui manque

| Besoin | Où | Détail |
|---|---|---|
| Sort de classe hors de la main, relançable | `Core/Combat.lua` (`Combat.new`, `Combat.spellCost`, `Combat.canCastSpell`, `Combat.legalSpells`, `Combat.castSpell`), `Core/Expedition.lua` (action `{ "spell", cible }`, `X.choices`), `Core/Record.lua` (enregistrée comme toute action), `Sim/bots.lua`, `Sim/replay.lua` | champ de classe `classSpell = "siphon_life"` ; instance `c.spell` créée au début du combat, dans aucune pile ; fiche de carte à drapeau `classSpell` (rareté basic, `noReward`, jamais améliorée : `Card.defById` rend sa base à tout palier) ; coût : 0 au tour gratuit, sinon crochet `spellCost` (le crochet `cost` des cartes n'est pas consulté) ; ni compteurs du tour ni crochets de carte jouée ; notification `onClassSpell (inst, ctx)` après la résolution (`ctx.spell`, `ctx.healed`) |
| Gain de Soul Shards par PV payés | `Core/Classes/warlock.lua` | `onPayHp` : ajoute le montant payé au reste, 1 Soul Shard par tranche de 3 ; perte au plafond journalisée (`onShardLost` pour Unleash) ; remise à 0 au début du combat |
| Bonus de DoT par Soul Shard | `Core/Classes/warlock.lua` | crochet `apply` : `pain` posé par une carte jouée (`d` présent, pas une copie) → + Soul Shards |
| **Tic sous Malefic** | `Core/Combat.lua`, `Combat.tickDot` | deux crochets nouveaux, consultés à chaque tic (début du tour du porteur, `tickDot` d'une carte, Harvest) : `dotTick` (dégâts du tic, défaut = DoT ; Malefic → 2 × DoT) puis `dotLeft` (DoT restant, défaut = DoT − `dotDecay` ; Malefic → moitié arrondie vers le bas, sans consulter `dotDecay`) ; la mort par le tic reste gérée par `dealDamage` |
| État Malefic | `Core/Classes/warlock.lua` (état de classe, comme les états de zone) | `ns.Statuses.malefic = { name = "Malefic", debuff = true, duration = true, text = "Its DoT ticks for double, then is halved instead of losing 1." }` ; les crochets `dotTick` et `dotLeft` le lisent sur l'unité |
| Effet `siphon` | `Core/Classes/warlock.lua` ou `Core/Effects.lua` | somme des `pain` des ennemis vivants, plafond `SIPHON_PER_SHARD` × Soul Shards dépensés, soin par `Combat.heal` (Mortal Wound, Veil of Shadow s'appliquent) ; Surge ; Soul Link laisse N Soul Shards hors du plafond |
| Aperçu pour l'interface et les bots | `Core/Classes/warlock.lua` | `Warlock.siphonPreview(c)` : soin maintenant (après PV max et réduction de soin) ; `Warlock.siphonAfterTick(c)` : soin si on encaissait après le prochain tour ennemi (DoT après tic, moitié sous Malefic, ennemis tués par leur tic comptés 0, mêmes Soul Shards) |
| Effet « the demon acts now » | `Core/Classes/warlock.lua` | rejoue l'`onTurnEnd` du démon en jeu |
| Copie de DoT | `Core/Effects.lua` | Soul Swap : `pain` de la cible posé sur les autres, sans passer par le bonus |
| Infobulle propre au Warlock pour `Pay N HP`, texte de la ressource | `Core/Language.lua` l. 271 et 300 | « gained by paying HP: 1 per 3 HP, up to 5. » (le texte actuel parle des morts et des drains) |
| Mot de règle du Priest renommé (**décidé**) | `Core/Classes/priest.lua` l. 97, `Data/Priest.lua` (texte de l'épique Shadow Covenant) | « Life Tap » → **Masochism** (décision du joueur du 14/12/2026, codé à part) : le harnais refuse un mot de règle qui porte le nom d'une carte, et Life Tap est une carte du Warlock |
| Class Call du Warlock | `Core/ZoneRules/blackrock.lua` (`BR.CLASS_CALL.warlock`, action `class_call`), `Data/Zones/Blackrock.lua` (ennemi `infernal`) | l'action `class_call` ne pose aujourd'hui qu'un état : elle doit savoir appeler (`summon`, jusqu'à 2 en vie) ; état Fel Hide (`halfDamage`) lu dans `dealDamage` pour toutes les sources sauf les tics de DoT (`Combat.tickDot`) |
| Données | `Data/Warlock.lua`, `ns.Classes.warlock` (`hp = 70`, `resource = { id = "shards", cap = 5, keep = true }` : gardés d'un tour à l'autre, 0 au début du combat, `classSpell = "siphon_life"`, `startRelic = "orb_of_soranruk"`), `Data/Talents/warlock.lua` | 34 cartes + Siphon Life, 6 bibelots, 7 épiques, arbre |
| Tests | `Sim/tests_warlock.lua`, `Sim/tests_epic_warlock.lua`, exception de grille pour le sort de classe dans `Sim/tests.lua`, action `spell` dans `Sim/tests_replay.lua` | dont : table des tics de Malefic (§ 1.4), Agony sous Malefic, Siphon Life relancée, hors de la main, pas une carte jouée, Soul Link sans réencaissement |

## 9. Progression (niveaux de classe 1 à 7)

| Niveau | Affliction | Demonology | Destruction | Bibelots |
|---|---|---|---|---|
| 1 | Seed of Corruption, Unstable Affliction, Curse of Exhaustion, Haunt, Soul Rot, Dark Pact | Summon Imp, Summon Voidwalker, Demonbolt, Spell Lock, Soul Link, Life Tap | Immolate, Incinerate, Conflagrate, Shadow Ward, Chaos Bolt, Rain of Fire | Orb of Soran'ruk, Healthstone |
| 2 | Soul Swap | Hand of Gul'dan | Soul Fire | |
| 3 | | | | Felcloth Bag |
| 4 | Agony (rare) | Soulstone (rare) | Eradication (rare) | |
| 5 | | | | The Black Book |
| 6 | Death Coil | Summon Felhunter | Shadowfury | |
| 7 | Summon Darkglare (rare) | Summon Felguard (rare) | Summon Infernal (rare) | Infernal Stone, Felheart Horns |

Plus les 4 cartes de départ au niveau 1 (22 cartes ; 34 au niveau 7), et Siphon Life hors grille. Aucune rare au
niveau 1, comme le Druid, le Mage et le Rogue. Le niveau 1 suffit pour jouer la boucle dans chaque voie : un
paiement à DoT, une défense, l'Interrupt, et Malefic (Grasp au départ, Soul Rot et Conflagrate au niveau 1).

## 10. Interface (en mots ; disposition maquettée à part)

- **Pastille de classe** : nombre de Soul Shards (0 à 5, ou au plafond relevé), plafond visible ; si un reste existe
  (§ 1.2), « 2/3 HP to next ». Le soin que vaut Siphon Life maintenant (après réduction de soin, sans tenir compte des PV
  max : « +15 » même à PV pleins ; décision du 15/12/2026) est le seul chiffre affiché, sous son bouton ; son
  infobulle ne donne que la règle (ni ligne « over max HP », retirée le 15/12/2026 : au joueur de voir ses PV, ni
  aperçu « après le prochain tic » : retiré le 14/12/2026, infobulle jugée trop chargée).
- **Siphon Life** : un emplacement de sort de classe hors de la main (façon pouvoir héroïque), toujours au même
  endroit, cadre distinct des cartes du deck ; son texte affiche le chiffre du moment. Grisée à 0 Soul Shard ou sans
  mana ; elle se rallume dès qu'un paiement redonne un Soul Shard. Disposition à maquetter.
- **Malefic** : sur l'ennemi, l'icône de l'état et ses tours ; la valeur du DoT affiche le prochain tic doublé
  (« DoT 20, next tick 40 »). Une marque sur l'ennemi que son prochain tic tuera (« son DoT part avec lui »).
- **Surges concurrentes** : quand Siphon Life et Malefic Grasp sont toutes deux jouables, l'infobulle de Malefic
  Grasp dit ce que Siphon Life rendrait encore (« Spends the Soul Shards Siphon Life would use: +N »).
- **DoT** : la valeur de chaque ennemi existe déjà ; ajouter la somme des DoT (pour lire Siphon Life d'un coup d'œil).
- **Cartes payantes** : le coût en PV visible comme le mana ; à 5 Soul Shards, la carte payante signale que le Soul
  Shard serait perdu. Une carte injouable faute de PV le dit (« Not enough HP. »).
- **Journal** : « +1 Soul Shard », « Soul Shard lost », « Siphon Life: healed N (M possible) », « Malefic tick: 2 × D,
  DoT D → D/2 ».
- **Infobulles** : `Pay N HP` (§ 1.1), Soul Shard (§ 1.2), Siphon Life (règle et cas : morts, PV pleins), Malefic
  (§ 1.4), Fel Hide (§ 5.1).

## 11. Conseils pour les bots

- **Encaisser** (Siphon Life) si l'une de ces conditions est vraie :
  1. le prochain tour ennemi tuera un ennemi qui porte un DoT (tic mortel ou coup prévu) : comparer les deux
     aperçus (maintenant / après le prochain tic) ;
  2. le combat se termine probablement au prochain tour ennemi (tous les ennemis à tic mortel) ;
  3. DoT total ≥ 5 × Soul Shards et les Soul Shards sont au plafond (sinon le paiement suivant est perdu) ;
  4. PV sous le seuil où les cartes payantes deviennent injouables (PV ≤ 3 × cartes payantes en main + 3) ;
  5. le bot va jouer Malefic Grasp ou Conflagrate sous Malefic ce tour-ci : encaisser **avant**.
- **Ne pas encaisser** si le soin réel (après PV max) est inférieur à 3 × Soul Shards, sauf conditions 1, 2 et 5.
  Réencaisser dans le même tour seulement avec au moins 2 Soul Shards regagnés (1 mana pour 5 PV, c'est cher).
- **Accélérer** (Malefic Grasp, Soul Rot) si :
  1. 2 × DoT de la cible ≥ ses PV et elle annonce un coup qui coûte plus que ce que Siphon Life rendrait (§ 2.2) ;
  2. un ennemi soigne ou appelle et peut mourir sur ce tic ;
  3. sinon, ne pas accélérer : sur un combat long, le stock de DoT vaut plus (§ 1.7, point 6).
- **Ordre dans le tour** : cartes payantes à DoT d'abord (chacune profite des Soul Shards des précédentes), la plus
  grosse valeur « to all » en dernier ; Siphon Life ; puis une carte payante gardée pour regagner 1 Soul Shard ;
  Malefic Grasp ; Conflagrate en dernier. Payer à 5 Soul Shards seulement si le bonus de DoT vaut le Soul Shard perdu.
- **Demonology** : garder 3 à 5 Soul Shards tant que le démon est en jeu ; encaisser seulement aux conditions 1, 2
  et 4 ; avec Summon Felhunter, cibler (`lastTarget`) l'ennemi à finir, pas le boss au stock de DoT.
  **Destruction** : au plafond contre un boss, Soul Fire si les PV sont au-dessus de 60 %, Siphon Life sinon.
- **Contre les Infernals** : ne pas les frapper (coups divisés par deux) ; les couvrir de DoT (tics entiers), sinon
  tuer Nefarian.
- **Statistiques à sortir** : PV payés, PV rendus par Siphon Life, PV rendus possibles (sans plafond des PV max),
  nombre de Siphon Life par tour, Soul Shards perdus au plafond, Soul Shards perdus en fin de combat, Soul Shards
  dépensés en Malefic, dégâts des tics sous Malefic.

## 12. Risques d'équilibrage

- **DoT trop fort à Westfall** : dans l'exemple § 2.2, VanCleef meurt en trois ou quatre tours avec le deck de départ
  et trois cartes, même sans Malefic ; un groupe de trois meurt en deux tours (§ 2.1). Le bonus de Soul Shard sur un
  DoT qui ne perd que 1 par tour vaut beaucoup de dégâts. À mesurer au bot `human` au compte neuf avant tout autre
  réglage. Leviers : DoT de base plus bas, bonus +1 par 2 Soul Shards.
- **Soin par combat** : au plus 5/3 des PV payés, 1 mana par encaissement (§ 1.3). Contre trois ennemis, le DoT dépasse
  le plafond dès le tour 2. Leviers, dans l'ordre : 4 PV par Soul Shard au lieu de 5 ; 2 mana pour Siphon Life.
- **Malefic sur un gros stock** : Agony puis Malefic Grasp sur un boss au DoT 30 = 60 puis 30 en deux tours ;
  Conflagrate ajoute un tic doublé tout de suite (jusqu'à 3 tics doublés en deux tours). Leviers : Conflagrate
  Cooldown 3 ; Malefic Grasp 1 ⌛.
- **Malefic qui ne coûte rien** : si les bots montrent que « encaisser, payer, Malefic Grasp » se joue à chaque tour
  sans perte, passer Malefic Grasp à 2 mana, ou lui faire exiger 2 Soul Shards (`minRes = 2`).
- **Bonus « to all »** : +1 par Soul Shard sur chaque ennemi : Seed of Corruption à 5 Soul Shards contre trois
  ennemis = 21 DoT. Levier : bonus réduit de moitié sur les cartes à tous.
- **Summon Felhunter** : une accélération gratuite à chaque tour ; à surveiller avec Agony et Fire and Brimstone.
- **Spirale à PV bas** : sans PV, pas de paiement, pas de Soul Shard, ni soin ni accélération. Healthstone et
  Soulstone sont les seuls filets ; les bots doivent encaisser avant (§ 11, condition 4).
- **Proximité avec le Priest Shadow et le Rogue** : les trois posent du DoT. Différence : le Warlock paie en PV,
  renforce son DoT par les Soul Shards, se soigne sur le DoT total et peut le brûler (Malefic).

## 13. Décisions du joueur

Toutes tranchées le 14/12/2026 ; aucune question ouverte.

- Siphon Life jouable à PV pleins ; rejouable dans le même tour.
- Mot de règle du Priest renommé Masochism.
- Class Call = Infernals (§ 5.1) ; Fel Hide épargne les tics de DoT.
- Orb of Soran'ruk en bibelot de départ et 70 PV.
- Soul Shards partagés : Malefic Grasp reste une Surge et dispute les Soul Shards à Siphon Life (§ 1.7, § 2.2).
- Summon Felhunter n'interrompt plus ; Spell Lock est la seule carte d'Interrupt.

## 14. Quête de classe Affliction (15/12/2026)

Histoire `warlock_affliction`, « The Darkbinder's Pact », Gakin the Darkbinder ; règles, données, API et cas
tranchés de la légendaire : `docs/quetes.md`. Cartes et bibelot dans `Data/Warlock.lua`, histoire, rencontres et
ennemi Doomguard dans `Data/Quests.lua`.

| id | Nom | Rôle | Texte |
| --- | --- | --- | --- |
| `sealed_grimoire` | Sealed Grimoire | objet du chapitre 1 (Westfall), injouable | Quest. / It opens for a warlock who wins without striking. |
| `summon_doomguard` | Summon Doomguard | gain du chapitre 1 ; épique **temporaire**, Demon, coût 2, sans amélioration | Demon. / End of turn: deal 15 to all. / Single use. |
| `hollow_soulstone` | Hollow Soulstone | objet du chapitre 2 (Duskwood), bibelot sans effet | It fills when enemies die slowly. |
| `major_soulstone` | Major Soulstone | gain du chapitre 2 ; Power rare, coût 1 (+1 : 0 ; +2 : 40 % ; +3 : Innate) | Power. / Last Breath: return to 30% of max HP, +2 mana next turn. |
| `ritual_candles` | Ritual Candles | objet du chapitre 3 (Swamp of Sorrows), injouable | Quest. / The circle is drawn where a fire already burns, and paid in blood. |
| `everlasting_affliction` | Everlasting Affliction | légendaire (fin du chapitre 3, voie de départ) | Legendary. / Card damage is applied as DoT instead. |

Major Soulstone porte ce nom parce que `soulstone` (Power de Demonology, « stay at 1 HP, heal 10 ») existe déjà ;
leurs Last Breath sont distincts (les deux peuvent servir dans le même combat). Démons : le Doomguard frappe
tous les ennemis en fin de tour comme l'Infernal (`Warlock.DEMONS.doomguard`), dans l'emplacement des démons.
