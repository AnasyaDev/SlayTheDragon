# Warlock — fiche de conception

Fiche réécrite le 12/12/2026 d'après la conception décidée avec le joueur : elle remplace la précédente, dont les
Soul Shards venaient des morts et des drains et dont le soin passait par des cartes de drain, parce que le joueur a
choisi un autre cœur (une carte permanente qui rend les PV payés selon le DoT posé, et des Soul Shards gagnés
seulement en payant des PV). Classe non codée.

Règles communes (tour, Cast, Interrupt, Cooldown, Exhaust, Retain, Innate, Surge, Spend N, Last Breath, états
communs) : `docs/gdd-classes.md` et `docs/classes.md`. Langage des cartes : `docs/interface.md`, « Langage des
cartes ». Textes de jeu en anglais. Chiffres : points de départ calés sur les cartes existantes (`Data/Priest.lua`,
`Data/Rogue.lua`, `Data/Mage.lua`), à régler par simulation.

## En bref

| | |
|---|---|
| PV de départ | 70 (inchangé, `docs/classes/decisions.md`) |
| Ressource | Soul Shards, 0 à 5, sur la pastille de classe ; +1 par tranche de 3 PV payés ; remis à 0 à la fin du combat |
| Ce que font les Soul Shards | chaque DoT posé par une carte jouée gagne +1 par Soul Shard ; Siphon Life les dépense tous |
| Carte permanente | **Siphon Life** (1 mana) : toujours en main, hors du deck ; rend des PV égaux au DoT total sur les ennemis, 5 par Soul Shard au plus ; ne retire aucun DoT |
| Main | 6 cartes au début du tour : 5 piochées + Siphon Life |
| Mécanique de coût | `Pay N HP.` : coût en PV, jamais mortel (§ 1.1) |
| Deck de départ (10) | Shadow Bolt ×3, Demon Skin ×4, Corruption ×2, Life Tap ×1 |
| Bibelot de départ | Orb of Soran'ruk : DoT 2 sur tous les ennemis au début de chaque combat |
| Voies | Affliction (DoT sur tous, encaisser avant la première mort), Demonology (garder les Soul Shards hauts pour le démon), Destruction (un DoT profond, des coups qui le lisent, les Soul Shards en dégâts) |
| Interrupt | Spell Lock (Demonology) |
| Last Breath | Soulstone (Demonology, rare) |
| Soin | seulement Siphon Life, plus deux appoints (Healthstone, Soulstone) ; aucune autre carte de soin |

Le joueur paie ses cartes en PV, ce qui lui donne des Soul Shards ; les Soul Shards rendent ses DoT plus forts ; au
bon moment, Siphon Life lui rend en PV le DoT qu'il a posé, borné par les Soul Shards, qu'elle dépense tous. Bien
jouée (beaucoup de DoT, Soul Shards au plafond, avant qu'un ennemi meure), la boucle rend plus que ce qui a été
payé ; jouée trop tôt elle rend peu ; oubliée, elle ne rend rien.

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
5. Un coût en PV modifié (talent, Burning Pact § 5.1) change aussi le nombre de Soul Shards gagnés : on compte ce
   qui est vraiment payé.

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
6. **Fin du combat** : Soul Shards et reste remis à 0. Rien n'est gardé d'un combat à l'autre.

### 1.3 Siphon Life, la carte permanente

Texte : `Surge: heal equal to the DoT on all enemies, up to 5 per Soul Shard.` — 1 mana, Skill, Shadow, icône
`Spell_Shadow_Requiem`.

Nom : Siphon Life est un sort de Warlock Affliction de WoW classique, un DoT qui soigne le lanceur : c'est le
principe de la carte (le DoT posé rend des PV). « Drain Life » est écarté : la carte n'inflige aucun dégât, et
« Drain Life » est déjà le nom d'un move ennemi à Duskwood.

**Règle exacte.** À la résolution : soin = le plus petit de (somme des DoT sur les ennemis vivants) et (5 × Soul
Shards détenus) ; puis tous les Soul Shards sont dépensés (mot-clé commun Surge) ; le reste de PV payés (§ 1.2,
point 1) n'est pas touché. Les DoT des ennemis ne changent pas.

**Hors du deck.**

1. Siphon Life est en main au début de chaque combat et au début de chaque tour du joueur. Elle n'est jamais dans la
   pioche, la défausse ni la pile épuisée. Elle ne compte pas dans la pioche du tour (5 cartes), mais compte dans la
   limite de main (`HAND_MAX` 10) : avec Siphon Life, la main pleine est atteinte à 9 cartes piochées.
2. Une fois par tour : jouée, elle quitte la main et revient au début du tour suivant. Non jouée, elle reste en
   main à la fin du tour (jamais défaussée).
3. Elle ne peut pas être défaussée, épuisée, copiée, transformée (Hex de Stranglethorn Vale : jamais visée), maudite,
   retirée du deck, proposée en récompense, achetée ni améliorée au feu de camp. Les talents, bibelots et épiques
   qui la nomment la changent (§ 6, § 7, § 8).
4. Elle est jouable à 0 PV manquant. Elle est injouable à 0 Soul Shard (`minRes = 1`, raison `resource` : « Not
   enough Soul Shards. »).

**Cas limites.**

| Situation | Résultat |
|---|---|
| Ennemi endormi (Asleep, Swamp of Sorrows) | son DoT compte ; Siphon Life ne fait aucun dégât et ne le réveille pas |
| Ennemi qui ne peut pas porter de DoT | compte 0 |
| Ennemi mort | compte 0 : son DoT disparaît avec lui |
| DoT total 0 | soin 0, Soul Shards dépensés quand même ; l'aperçu de la pastille affiche « +0 » |
| PV pleins | jouable ; le soin au-delà des PV max est perdu ; Soul Shards dépensés quand même |
| 0 Soul Shard | injouable (« Not enough Soul Shards. ») |
| Tour gratuit | coûte 0 mana |
| Interrupt ennemi (Kick, Watch) | aucun effet : Siphon Life n'est pas un Cast |
| Curse of Tongues (Duskwood) | +1 mana si c'est la première carte jouée du tour, comme toute carte |
| Mortal Wound (Wetlands), Veil of Shadow (Blackrock) | soin divisé par deux, comme tout soin |
| Fin du combat avec des Soul Shards | perdus, aucun soin |

### 1.4 Main de 6

Le Warlock pioche 5 cartes, comme les autres classes ; Siphon Life occupe une sixième place. La place n'est pas
« +1 pioche » : une carte qui donne « draw 1 » pioche toujours une carte du deck, et un effet qui réduit la pioche
(Web) ne touche pas Siphon Life.

### 1.5 Démons

Repris de la fiche précédente : un démon est une Power à la plaque `Demon.` (mot de plaque déjà déclaré dans
`Core/Language.lua`). Un seul démon à la fois : un nouveau démon remplace l'ancien, qui part dans les cartes épuisées
(`slot = "demon"`, `replacedTo = "exhaust"`, déjà gérés par `Core/Combat.lua`). Le démon agit à la fin du tour du
joueur (`onTurnEnd`). « The demon acts now. » (Health Funnel, Hand of Gul'dan) déclenche tout de suite son effet de
fin de tour, une fois de plus ; sans démon, Health Funnel est injouable (« No demon. ») et Hand of Gul'dan ne fait
que ses dégâts. La condition `Demon:` (déjà déclarée) vaut « si un démon est en jeu ». Les démons qui lisent les
Soul Shards les lisent au moment où ils agissent.

### 1.6 Les tensions de la boucle

Écrites pour que les cartes, l'interface et les bots les montrent :

1. **La fin du combat efface les Soul Shards.** Le dernier ennemi mort au début de son tour par un DoT (cas
   fréquent) termine le combat avant le tour suivant du joueur : les Soul Shards gardés sont perdus.
2. **La mort d'un ennemi emporte son DoT.** Contre plusieurs ennemis, le DoT total chute à chaque mort : il faut
   encaisser pendant le tour qui précède la première mort.
3. **Le DoT baisse à chaque tic, mais peu.** Un DoT perd 1 par tour (`dotDecay`). Contre un boss seul, attendre un
   tour coûte 1 PV de soin ; ce qui coûte, c'est le plafond (5 par Soul Shard) et les Soul Shards perdus au-delà de
   5. Le bon moment contre un boss est donc le tour où le DoT atteint 5 × Soul Shards, avant de payer encore.
4. **Le paiement ne tue pas.** À PV bas, les cartes `Pay` deviennent injouables : sans paiement, pas de Soul Shard,
   donc pas de Siphon Life. Le Warlock doit encaisser avant de tomber trop bas, pas après.
5. **Garder ou encaisser.** Les Soul Shards gardés renforcent les DoT suivants (et les démons de Demonology) ; les
   dépenser soigne mais remet le bonus à 0.

## 2. Exemples chiffrés

Exemples écrits à la main, sans simulation. Les intentions des ennemis sont fixées pour l'exemple. Rappel : un DoT
fait ses dégâts au début du tour de son porteur, puis baisse de 1 ; le DoT ignore l'Absorb et le Block.

### 2.1 Trois ennemis (Westfall : Riverpaw Gnoll A 20 PV, Riverpaw Gnoll B 20 PV, Riverpaw Mystic 15 PV)

Deck : départ + Seed of Corruption + Unstable Affliction (12 cartes). Intentions : chaque Gnoll mord pour 7, le
Mystic frappe pour 4 (18 par tour). Début du combat : Orb of Soran'ruk pose DoT 2 sur chacun (sans bonus).

**Tour 1** (70 PV, 0 Soul Shard, 3 mana). Main : Corruption, Life Tap, Seed of Corruption, Shadow Bolt, Demon Skin,
Siphon Life.

| Carte | PV | Soul Shards | Effet | DoT A / B / Mystic |
|---|---|---|---|---|
| Corruption → A | 67 | 1 | DoT 3 + 1 | 6 / 2 / 2 |
| Life Tap | 64 | 2 | +1 mana (4) | 6 / 2 / 2 |
| Seed of Corruption | 61 | 3 | DoT 2 + 3 à tous | 11 / 7 / 7 |
| Shadow Bolt → Mystic | 61 | 3 | Mystic 15 → 9 | 11 / 7 / 7 |
| Demon Skin | 61 | 3 | 5 Absorb | 11 / 7 / 7 |

Siphon Life rendrait maintenant min(25, 3 × 5) = 15, et il reste 1 mana. Tour des ennemis : tics A 20 → 9 (DoT 10),
B 20 → 13 (DoT 6), Mystic 9 → 2 (DoT 6) ; 18 de coups − 5 Absorb → 48 PV. DoT total : 22.

**Tour 2** (48 PV, 3 Soul Shards). Main : Corruption, Unstable Affliction, Shadow Bolt, Demon Skin, Demon Skin,
Siphon Life. Corruption → B : 45 PV, 4 Soul Shards, DoT 3 + 4 → B 13. DoT total 10 + 13 + 6 = 29. Au prochain tour
ennemi, les trois meurent sur leur tic (A 9 PV / DoT 10, B 13 / 13, Mystic 2 / 6) : c'est le dernier tour pour
encaisser.

| Moment | Ce qui se passe | PV payés | PV rendus | PV à la fin |
|---|---|---|---|---|
| **Bon** : tour 2, avant les tics mortels | Siphon Life : min(29, 4 × 5) = 20 → 65 ; puis Shadow Bolt et Demon Skin | 12 | 20 | 65 |
| **Moyen** : tour 1, avec le mana restant | Siphon Life : min(25, 15) = 15, mais 61 + 15 dépasse 70 : 9 rendus, 6 perdus ; 0 Soul Shard pour le tour 2 : Corruption pose DoT 3 + 1 sur B (DoT 10 ; avec Shadow Bolt, B meurt quand même) ; Siphon Life au tour 2 : 1 Soul Shard → 5 | 12 | 9 + 5 = 14 | 59 |
| **Mauvais** : garder les Soul Shards « pour plus tard » | tour 2 sans Siphon Life ; les trois ennemis meurent au début de leur tour, le combat finit, 4 Soul Shards perdus | 12 | 0 | 45 |

À retenir : contre plusieurs ennemis, le DoT dépasse vite le plafond ; ce qui limite est le nombre de Soul Shards et
la mort des ennemis. Le moyen montre aussi le soin perdu au-delà des PV max.

### 2.2 Un boss (Westfall : Edwin VanCleef, 98 PV)

Deck : départ + Immolate + Conflagrate + Incinerate (13 cartes). Intentions : tour 1 Combo 10 × 2, tour 2 Parry
(Block 12, Strength 3), tour 3 Mortal Strike 22. À 50 % il appelle deux Defias Henchmen (10 à 12 PV, sans DoT).
Début du combat : Orb of Soran'ruk, DoT 2.

| Tour | Cartes (dans l'ordre) | PV | Soul Shards | DoT du boss | Siphon Life rendrait |
|---|---|---|---|---|---|
| 1 | Corruption (DoT 3 + 1), Life Tap (+1 mana), Shadow Bolt (98 → 92), Demon Skin ×2 (10 Absorb) | 64 | 2 | 6 | min(6, 10) = 6 |
| ennemi 1 | tic 6 (92 → 86, DoT 5) ; Combo 20 − 10 | 54 | 2 | 5 | |
| 2 | Corruption (DoT 3 + 3), Immolate (Deal 3, DoT 4 + 4), Conflagrate (Deal 4 + 4), Incinerate (Deal 6 + 3) | 45 | 5 | 19 | min(19, 25) = 19 |
| ennemi 2 | tic 19 (66 → 47 : les deux Henchmen arrivent ; DoT 18) ; Parry, aucun coup | 45 | 5 | 18 | min(18, 25) = 18 |
| 3 | Corruption à 5 Soul Shards : le Soul Shard payé est perdu, mais DoT 3 + 5 → 26 | 42 | 5 | 26 | min(26, 25) = 25 |

| Moment | PV payés avant | PV rendus | Remarque |
|---|---|---|---|
| **Bon** : tour 3, après Corruption | 18 | 25 | 42 → 67 avant Mortal Strike ; Life Tap repart de 0 (1 Soul Shard) |
| **Moyen** : tour 2, dès 5 Soul Shards | 15 | 19 | 6 de moins que le plafond, mais aucun Soul Shard perdu ensuite ; acceptable si Mortal Strike tombait au tour 2 |
| **Mauvais** : tour 1, avec le mana restant | 6 | 6 | le DoT n'a pas encore monté, et le tour 2 pose ses DoT sans bonus (Corruption +1 et Immolate +2 au lieu de +3 et +4) |

À retenir : contre un boss, le DoT n'est pas la limite (il ne perd que 1 par tour : 19 → 18 en attendant un tour) ;
la limite est le plafond 5 × Soul Shards. Le bon moment est le tour où le DoT atteint 25 avec 5 Soul Shards, avant de
payer encore. Payer à 5 Soul Shards garde le bonus de +5 sur le DoT posé, mais le Soul Shard est perdu : le bot doit
le compter.

## 3. Deck de départ

| Carte | Nombre | Rôle |
|---|---|---|
| Shadow Bolt | 3 | dégâts directs sans coût en PV |
| Demon Skin | 4 | défense |
| Corruption | 2 | le DoT payé en PV : la boucle dès le tour 1 |
| Life Tap | 1 | paiement sans DoT : Soul Shard et mana |

Trois cartes payantes sur dix : 1,5 par tour en moyenne, soit 1 à 2 Soul Shards par tour. Avec Orb of Soran'ruk,
Siphon Life rend déjà quelque chose au tour 2 d'un combat contre plusieurs ennemis.

## 4. Les 34 cartes

Colonnes : **Niv.** = niveau de classe qui débloque la carte (§ 9) ; dans les textes, « / » sépare les clauses
(`\n`) ; plaques (`Power.`, `Demon.`, `Cast.`) en tête, `Cooldown N.` et `Exhaust.` en fin ; **Amélioré** = palier
+1. Les paliers +2 et +3 suivent `docs/ameliorations.md` au codage (même règle que les autres classes : +2 relève le
chiffre principal, +3 ajoute un mot de plaque ou un effet). Toutes les cartes tiennent en quatre lignes de 22
caractères. Toutes les cartes du Warlock sont à 0, 1 ou 2 mana ; aucune ne dépend d'une règle cachée : `Pay N HP.`
est expliqué par son infobulle, le bonus de Soul Shard par celle de la ressource.

### 4.1 Départ (rareté basic) et carte permanente

| id | Nom | École | Coût | Type | Texte | Amélioré | Icône |
|---|---|---|---|---|---|---|---|
| `shadow_bolt` | Shadow Bolt | Shadow | 1 | Attack | Deal 6. | Deal 9. | Spell_Shadow_ShadowBolt |
| `demon_skin` | Demon Skin | Shadow | 1 | Skill | Gain 5 Absorb. | Gain 8 Absorb. | Spell_Shadow_RagingScream |
| `corruption` | Corruption | Shadow | 0 | Skill | Pay 3 HP. / Apply DoT 3 | Pay 3 HP. / Apply DoT 5 | Spell_Shadow_AbominationExplosion |
| `life_tap` | Life Tap | Shadow | 0 | Skill | Pay 3 HP. / +1 mana. | Pay 3 HP. / +1 mana. / Draw 1. | Spell_Shadow_BurningSpirit |
| `siphon_life` | Siphon Life | Shadow | 1 | Skill | Surge: heal equal to the DoT on all enemies, up to 5 per Soul Shard. | (pas d'amélioration au feu de camp ; Soul Siphon : 6 par Soul Shard) | Spell_Shadow_Requiem |

Corruption à DoT 3 au lieu de SW: Pain 5 (Priest, 1 mana) : 0 mana, et le bonus de Soul Shard l'amène à 4 ou plus.

### 4.2 Affliction (10 : DoT sur tous ; 5 communes, 3 inhabituelles, 2 rares)

| id | Nom | Rareté | Niv. | Coût | Type | Texte | Amélioré | Icône |
|---|---|---|---|---|---|---|---|---|
| `seed_of_corruption` | Seed of Corruption | common | 1 | 1 | Skill | Pay 3 HP. / Apply DoT 2 to all | Pay 3 HP. / Apply DoT 3 to all | Spell_Shadow_SeedOfDestruction |
| `unstable_affliction` | Unstable Affliction | common | 1 | 1 | Skill | Pay 3 HP. / Apply DoT 6 | Pay 3 HP. / Apply DoT 9 | Spell_Shadow_UnstableAffliction_3 |
| `curse_of_exhaustion` | Curse of Exhaustion | common | 1 | 1 | Skill | Apply DoT 3 / Apply Demoralized 2 ⌛ | Apply DoT 5 / Apply Demoralized 2 ⌛ | Spell_Shadow_GrimWard |
| `haunt` | Haunt | common | 1 | 1 | Attack | Deal 6. / DoT: draw 1. | Deal 9. / DoT: draw 1. | Ability_Warlock_Haunt |
| `malefic_rapture` | Malefic Rapture | common | 1 | 1 | Attack | Deal 4 to each enemy with DoT. | Deal 6 to each enemy with DoT. | Ability_Warlock_EverlastingAffliction (l'icône du sort manque au paquet) |
| `dark_pact` | Dark Pact | uncommon | 1 | 0 | Skill | Pay 6 HP. / Gain 10 Absorb. | Pay 6 HP. / Gain 14 Absorb. | Spell_Shadow_DarkRitual |
| `soul_swap` | Soul Swap | uncommon | 2 | 1 | Skill | Pay 3 HP. / Copy the target's DoT to each other enemy. / Exhaust. | (coût 0) | ability_warlock_soulswap |
| `agony` | Agony | rare | 4 | 1 | Power | Power. / Enemy DoT no longer drops. | (coût 0) | Spell_Shadow_CurseOfSargeras |
| `death_coil` | Death Coil | uncommon | 6 | 1 | Attack | Pay 3 HP. / Deal 6. / Apply Stunned 1 ⌛ / Cooldown 3. | Pay 3 HP. / Deal 9. / Apply Stunned 1 ⌛ / Cooldown 3. | Spell_Shadow_DeathCoil |
| `summon_darkglare` | Summon Darkglare | rare | 7 | 2 | Power | Demon. / End of turn: apply DoT 3 to all | Demon. / End of turn: apply DoT 4 to all | INV_BeholderWarlock |

Seed of Corruption reste sous Mind Sear (DoT 5 à tous, 1 mana) : avec 3 Soul Shards, elle pose 5 à chacun. Soul Swap
copie la valeur du DoT de la cible (sans bonus de Soul Shard, § 1.2) : posée après Unstable Affliction, elle étale
le DoT profond sur tous. Agony supprime la baisse du DoT (`dotDecay` à 0) : contre un boss, le DoT ne baisse plus du
tout et le plafond 5 × Soul Shards est atteint chaque fois. Death Coil remplace l'ancien drain : un Stunned, sans
soin. Curse of Exhaustion est la défense d'Affliction sans coût en PV ; son nom évite les Curses de Duskwood (Curse of
Weakness et Curse of Tongues existent déjà).

### 4.3 Demonology (10 : démon et Soul Shards gardés ; 4 communes, 4 inhabituelles, 2 rares)

| id | Nom | Rareté | Niv. | Coût | Type | Texte | Amélioré | Icône |
|---|---|---|---|---|---|---|---|---|
| `summon_imp` | Summon Imp | common | 1 | 1 | Power | Demon. / End of turn: deal 2 + 1 per Soul Shard to a random enemy. | Demon. / End of turn: deal 3 + 1 per Soul Shard to a random enemy. | Spell_Shadow_SummonImp |
| `summon_voidwalker` | Summon Voidwalker | common | 1 | 1 | Power | Demon. / Pay 3 HP. / End of turn: gain 2 Absorb + 1 per Soul Shard. | Demon. / Pay 3 HP. / End of turn: gain 3 Absorb + 1 per Soul Shard. | Spell_Shadow_SummonVoidWalker |
| `demonbolt` | Demonbolt | common | 1 | 1 | Attack | Pay 3 HP. / Deal 7. / Demon: deal 1 more per Soul Shard. | Pay 3 HP. / Deal 10. / Demon: deal 1 more per Soul Shard. | INV_DemonBolt |
| `spell_lock` | Spell Lock | common | 1 | 0 | Skill | Interrupt the target's cast. / Demon: draw 1. / Cooldown 2. | (Cooldown 1) | Spell_Shadow_MindRot |
| `soul_link` | Soul Link | uncommon | 1 | 1 | Power | Power. / Siphon Life keeps 1 Soul Shard. | Power. / Siphon Life keeps 2 Soul Shards. | ability_warlock_SoulLink |
| `health_funnel` | Health Funnel | uncommon | 1 | 0 | Skill | Pay 3 HP. / The demon acts now. | Pay 3 HP. / The demon acts now. / Draw 1. | Spell_Shadow_LifeDrain |
| `hand_of_guldan` | Hand of Gul'dan | uncommon | 2 | 1 | Attack | Pay 3 HP. / Deal 5 to all. / The demon acts now. | Pay 3 HP. / Deal 7 to all. / The demon acts now. | ability_warlock_handofguldan |
| `soulstone` | Soulstone | rare | 4 | 1 | Power | Power. / Last Breath: stay at 1 HP, heal 10. | Power. / Last Breath: stay at 1 HP, heal 15. | Spell_Shadow_SoulGem |
| `summon_felhunter` | Summon Felhunter | uncommon | 6 | 1 | Power | Demon. / End of turn: interrupt one casting enemy. | (coût 0) | Spell_Shadow_SummonFelHunter |
| `summon_felguard` | Summon Felguard | rare | 7 | 2 | Power | Demon. / Pay 6 HP. / End of turn: deal 2 per Soul Shard to the last target. | Demon. / Pay 6 HP. / End of turn: deal 3 per Soul Shard to the last target. | Spell_Shadow_SummonFelGuard |

Soul Link : la Surge de Siphon Life compte tous les Soul Shards pour le plafond, puis en laisse 1 (2 amélioré),
comme Predator du Druid (« The Surge counts the whole reserve, then N stays in it. »). Le démon garde ainsi sa force
après l'encaissement. « last target » = `c.player.lastTarget` (déjà existant) ; s'il est mort, un ennemi au hasard.
Soulstone est le Last Breath de la classe : un soin unique, pas une source régulière.

### 4.4 Destruction (10 : un DoT profond et des coups qui le lisent ; 4 communes, 4 inhabituelles, 2 rares)

| id | Nom | Rareté | Niv. | École | Coût | Type | Texte | Amélioré | Icône |
|---|---|---|---|---|---|---|---|---|---|
| `immolate` | Immolate | common | 1 | Fire | 1 | Attack | Pay 3 HP. / Deal 3. / Apply DoT 4 | Pay 3 HP. / Deal 4. / Apply DoT 6 | Spell_Fire_Immolation |
| `incinerate` | Incinerate | common | 1 | Fire | 1 | Attack | Deal 6. / DoT: deal 3 more. | Deal 8. / DoT: deal 4 more. | Spell_Fire_Burnout |
| `conflagrate` | Conflagrate | common | 1 | Fire | 0 | Attack | Pay 3 HP. / Deal 4. / DoT: deal 4 more. | Pay 3 HP. / Deal 6. / DoT: deal 6 more. | Ability_Warlock_Backdraft |
| `shadow_ward` | Shadow Ward | common | 1 | Shadow | 0 | Skill | Pay 3 HP. / Gain 8 Absorb. | Pay 3 HP. / Gain 11 Absorb. | Spell_Shadow_AntiShadow |
| `chaos_bolt` | Chaos Bolt | uncommon | 1 | Fire | 2 | Attack | Cast. / Pay 6 HP. / Deal 18. / DoT: deal 8 more. | Cast. / Pay 6 HP. / Deal 24. / DoT: deal 10 more. | Ability_Warlock_ChaosBolt |
| `rain_of_fire` | Rain of Fire | uncommon | 1 | Fire | 2 | Attack | Cast. / Deal 11 to all. | Cast. / Deal 15 to all. | Spell_Shadow_RainOfFire |
| `soul_fire` | Soul Fire | uncommon | 2 | Fire | 1 | Attack | Surge: deal 7 per Soul Shard. | Surge: deal 9 per Soul Shard. | Spell_Fire_Fireball02 |
| `eradication` | Eradication | rare | 4 | Fire | 1 | Power | Power. / Attacks deal 3 more to an enemy with DoT. | (coût 0) | Ability_Warlock_Eradication |
| `shadowfury` | Shadowfury | uncommon | 6 | Shadow | 1 | Skill | Pay 3 HP. / Deal 4 to all. / Apply Stunned 1 ⌛ to all / Cooldown 4. | Pay 3 HP. / Deal 7 to all. / Apply Stunned 1 ⌛ to all / Cooldown 4. | ability_warlock_shadowfurytga |
| `summon_infernal` | Summon Infernal | rare | 7 | Fire | 2 | Power | Demon. / End of turn: deal 5 to all. | Demon. / End of turn: deal 7 to all. | Spell_Shadow_SummonInfernal |

Soul Fire est l'autre façon de dépenser les Soul Shards : 5 Soul Shards = 35 dégâts (1 mana) au lieu de 25 PV. Un
Warlock Destruction choisit à chaque plafond entre le soin et le coup. Chaos Bolt interrompu (Kick de VanCleef) a
coûté ses 6 PV et donné ses 2 Soul Shards. `minRes = 1` pour Soul Fire, comme Siphon Life.

Cartes de l'ancienne fiche retirées : Drain Life, Drain Soul et l'ancien Siphon Life (soins réguliers : le soin
passe par la seule carte permanente), Shadowburn (Soul Shards gagnés par les morts), Curse of Weakness (nom pris à
Duskwood), Dark Harvest et Demonic Sacrifice (gagnaient des Soul Shards hors paiement), Dark Soul et la carte
Healthstone (devenus épique et bibelot). Les sorts de soin du WoW d'origine restent absents : pas de difficulté
artificielle, mais pas de second soin massif.

### 4.5 Les trois voies

**Affliction — le DoT sur tous, encaissé avant la première mort.** Seed of Corruption et Curse of Exhaustion couvrent
tous les ennemis, Unstable Affliction et Soul Swap creusent puis étalent ; le DoT total dépasse vite 25, donc
Siphon Life rend le plafond dès 5 Soul Shards. Tour type : deux cartes payantes, une Seed of Corruption à 3 ou 4 Soul
Shards, Siphon Life le tour où les tics vont tuer le premier ennemi. Malefic Rapture et Haunt finissent ce que le DoT
n'a pas tué. Agony sert le boss.

**Demonology — garder les Soul Shards hauts.** Les démons lisent les Soul Shards détenus quand ils agissent (Imp,
Voidwalker, Felguard, Demonbolt) : la voie paie pour monter à 5 et y rester, et encaisse rarement. Soul Link garde 1
ou 2 Soul Shards après Siphon Life ; Health Funnel et Hand of Gul'dan font agir le démon une fois de plus. Tour type :
démon posé au tour 1 ou 2, un paiement par tour pour revenir au plafond, Siphon Life seulement quand les PV baissent
ou avant la fin du combat. Risque : sans démon, la voie est la plus faible (Health Funnel injouable) ; Spell Lock
(l'Interrupt) y est rangé pour lui donner un tour utile sans démon.

**Destruction — un DoT profond, des coups qui le lisent, les Soul Shards en dégâts.** Immolate et Corruption posent
le DoT sur une cible ; Conflagrate, Incinerate, Chaos Bolt et Eradication frappent plus fort si la cible a un DoT
(condition `DoT:`, existante). Soul Fire transforme le plafond en dégâts. Tour type contre un boss : Immolate,
Conflagrate, puis au plafond, Siphon Life si les PV baissent, Soul Fire sinon. La voie tient : elle utilise la même
boucle, mais sa sortie des Soul Shards est double (soin ou coup).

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
| 4 Stranglethorn Vale | Fire and Brimstone | Destruction | `Attacks: Brimstone 1.` | Brimstone : `Each Attack that hits an enemy with DoT raises that DoT by N.` | 1 / 2 / 3 / 4 | Ability_Warlock_FireandBrimstone | un DoT unique qui grossit à chaque coup (Shadow Bolt, Incinerate, Conflagrate) |
| 5 Swamp of Sorrows | Dark Harvest | Affliction | `Siphon Life: Harvest 1.` | Harvest : `Siphon Life then makes the DoT of the N enemies with the most DoT tick at once.` | 1 / 2 / 3 / 4 | Spell_Warlock_HarvestofLife | encaisser devient aussi un coup : le DoT lu pour le soin frappe tout de suite |
| 6 Burning Steppes | Master Demonologist | Demonology | `End of turn: Mastery 3.` | Mastery : `End of turn with a demon in play: gain N Absorb, +1 per Soul Shard.` | 3 / 4 / 5 / 6 | Spell_Shadow_ShadowPact | la défense contre les gros coups de la zone 6, pour une voie qui garde ses Soul Shards |
| 7 Blackrock Mountain | Dark Soul | Affliction | `Soul Shards: Soulburn 7.` | Soulburn : `Soul Shards go up to N instead of 5.` | 7 / 8 / 9 / 10 | spell_Warlock_Soulburn | un plafond plus haut : plus de bonus de DoT et un Siphon Life jusqu'à 5 × N |

Par voie : Affliction 3, Demonology 2, Destruction 2. Textes : deux lignes, aucun « you / your ». Nouveaux
déclencheurs : `Siphon Life`, `Lost Soul Shards`, `Soul Shards`. Précisions :

- **Leech** compte le soin avant le plafond des PV (soin de 25 à 65/70 : 5 PV rendus, 25 × N % en Absorb) ; à 0 Soul
  Shard, Siphon Life est injouable, donc Leech ne donne rien.
- **Spread** pose une valeur fixe, sans bonus de Soul Shard, une fois par carte (pas par cible : une carte à tous ne
  déclenche rien).
- **Unleash** ne compte que les Soul Shards perdus au plafond pendant un paiement (pas ceux de la fin du combat ni
  ceux de Siphon Life). Sans démon, rien.
- **Harvest** : le soin lit le DoT avant les tics ; chaque tic fait ses dégâts puis baisse de 1 (pas avec Agony),
  comme un tic normal (`Combat.tickDot`, déjà appelé par Envenom). Un ennemi tué ainsi ne donne rien d'autre.
- **Soulburn** relève le plafond par le crochet `resCap` (existant) ; Felcloth Bag et Demonic Knowledge s'y
  ajoutent (+1 chacun au-delà de N).

### 5.1 Class Call de Nefarian (Blackrock Mountain)

Le Warlock reçoit aujourd'hui le repli (Demoralized, `BR.CLASS_CALL_DEFAULT` dans `Core/ZoneRules/blackrock.lua`).
Proposition : état **Burning Pact** (debuff, 1 tour) : `Cards that cost HP cost 3 more HP.` Réplique du raid :
« Warlocks, you shouldn't be playing with magic you don't understand. See what happens? ». Effet concret : chaque
carte payante coûte 6 au lieu de 3 et donne donc 2 Soul Shards au lieu de 1 ; le Warlock perd plus de PV ce tour-là,
mais monte au plafond plus vite. Question ouverte (§ 13).

## 6. Bibelots de classe (6)

| id | Nom | Rareté | Niv. | Effet | Icône |
|---|---|---|---|---|---|
| `orb_of_soranruk` | Orb of Soran'ruk | départ | 1 | `Start of each combat: apply DoT 2 to all enemies.` | INV_Misc_Orb_03 (à confirmer contre l'objet du jeu) |
| `healthstone` | Healthstone | common | 1 | `Once per combat, when HP drop below half: heal 8.` | INV_Stone_04 |
| `felcloth_bag` | Felcloth Bag | uncommon | 3 | `Soul Shards go up to 6.` | INV_Misc_Bag_FelclothBag |
| `black_book` | The Black Book | uncommon | 5 | `Each Demon card played: draw 1.` | INV_Misc_Book_06 |
| `infernal_stone` | Infernal Stone | rare | 7 | `Siphon Life costs 0.` | INV_Stone_05 |
| `felheart_horns` | Felheart Horns | rare | 7 | `End of turn, if every enemy has DoT: gain 4 Absorb.` | INV_Helmet_08 (à confirmer) |

Orb of Soran'ruk amorce la boucle, comme Apprentice's Wand pour le Mage : un DoT déjà posé avant la première carte,
sans bonus de Soul Shard. Il remplace Healthstone comme bibelot de départ (le gabarit du GDD veut un bibelot de
départ qui lance la mécanique) ; Healthstone reste en bibelot commun de niveau 1, un appoint unique par combat.
« Demonic Rune » (ancienne fiche) est écarté : un bibelot commun porte déjà ce nom (`Data/Relics.lua`). Felcloth Bag
sert Demonology (plus de Soul Shards à lire), The Black Book aussi, Infernal Stone libère un mana à chaque
encaissement (rare : c'est 1 mana par tour quand on encaisse chaque tour), Felheart Horns sert Affliction.

## 7. Arbre de talents (24 points)

Forme : `docs/talents.md` (§ 2.1). Mécanique : Pay N HP, Soul Shards (1 par 3 PV payés, plafond 5, +1 DoT par Soul
Shard sur les DoT des cartes), Siphon Life (5 PV par Soul Shard au plus). 70 PV : Toughness +2 par rang.

| Rangée (ouverte à) | Nœud | Rangs | Effet (texte de jeu, par rang) | Point d'accroche |
|---|---|---|---|---|
| 1 (0) | **Toughness** (générique) | 3 | `+2 max HP.` (+2 / +4 / +6) | PV de départ |
| 1 | **Improved Corruption** | 3 | `Corruption applies 1 more DoT.` (+1 / +2 / +3) | crochet `apply` (carte `corruption`) |
| 1 | **Improved Life Tap** | 2 | 1 : `Life Tap also draws 1.` 2 : `Life Tap also draws 2.` | `onCardCommitted` (carte `life_tap`) |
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
Nœuds de mécanique dans les rangées 3 et 4 (Specialization, Grim Ward, Demonic Knowledge, Soul Siphon en rangée 2).
Le nœud « une fois par expédition » est Unending Resolve. Aucun nœud ne touche les ennemis ni la dureté des zones.
Soul Siphon est la seule amélioration de Siphon Life hors épique et bibelot (la carte ne s'améliore pas au feu de
camp).

Ordre du bot (point de départ, à régler comme le Druid) : Improved Corruption 3, Improved Life Tap 1, Toughness 1
(5 points), Soul Siphon, Provisions, Improved Shadow Bolt, Toughness 3 (10), Specialization, Grim Ward, Field
Medic, Improved Life Tap 2, Improved Demon Skin 1 (15), Improved Demon Skin 3, Demonic Knowledge, Unending Resolve 1
(20), Fel Domination, Veteran's Arsenal 2, Unending Resolve 3 (24). Voie du bot : Affliction.

## 8. Ce que le moteur doit apprendre

### 8.1 Ce qui existe déjà

- `Pay N HP` : champ `payHp`, crochet `payHp`, `Combat.payHpOf`, `canPlay` (raison `hp`), stat `hpPaid`, notification
  `onPayHp` puis `Combat.loseHp(c, pay, "pay")` dans `playBody` (`Core/Combat.lua`).
- Ressource de classe `{ id, cap, keep }`, `Combat.gainRes`, crochet `resCap`, `minRes` (raison `resource`), mot-clé
  Surge (dépense tout), exemple « garder N après la Surge » : Predator du Druid (`Core/Classes/druid.lua`).
- Déclarations de langage : ressource `shards` (Soul Shard), condition `Demon`, plaque `Demon`, mot-clé `Pay N HP`
  (`Core/Language.lua`, l. 271, 295, 300, 325).
- DoT : état `pain`, `Combat.tickDot`, crochet `dotDecay`, notification `onDotTick`, crochet `apply` (valeur d'un état
  posé sur un ennemi), condition `DoT:`.
- Démons : `slot = "demon"`, `replacedTo = "exhaust"`, `onTurnEnd`, `c.player.lastTarget`, `Combat.strike`.
- Mort : `Combat.kill`, `onEnemyDeath` ; soin : crochet `heal`, `onHeal` ; Last Breath : `preventDeath`.
- Grille de progression avec cartes hors grille : table `EXTRA` de `Sim/tests.lua` (l. 349).

### 8.2 Ce qui manque

| Besoin | Où | Détail |
|---|---|---|
| Carte permanente hors du deck | `Core/Combat.lua` (`Combat.new`, début du tour du joueur, `afterPlay`, `endPlayerTurn`) | champ de classe `fixedCard = "siphon_life"` ; la carte est mise en main au début de chaque tour si absente ; après le jeu, ni défausse ni épuisement (retour au tour suivant) ; gardée en fin de tour ; comptée dans `HAND_MAX` ; jamais dans pioche, défausse, épuisées |
| Exclusions de la carte permanente | `Core/ZoneRules/stranglethorn.lua` (Hex), `Core/ZoneRules/duskwood.lua` (Curses), `Core/Rewards.lua`, `Core/Expedition.lua` (deck, feu de camp, retrait, marchand), `Combat.transformCard`, effets de défausse et de copie | jamais visée, jamais proposée, jamais améliorée ; drapeau commun sur la définition (`fixed = true`) |
| Gain de Soul Shards par PV payés | `Core/Classes/warlock.lua` | `onPayHp` : ajoute le montant payé au reste, 1 Soul Shard par tranche de 3 ; perte au plafond journalisée (`onShardLost` pour Unleash) ; remise à 0 au début du combat |
| Bonus de DoT par Soul Shard | `Core/Classes/warlock.lua` | crochet `apply` : `pain` posé par une carte jouée (`d` présent, pas une copie) → + Soul Shards |
| Effet `siphon` | `Core/Classes/warlock.lua` ou `Core/Effects.lua` | somme des `pain` des ennemis vivants, plafond `SIPHON_PER_SHARD` × Soul Shards, soin par `Combat.heal` (Mortal Wound, Veil of Shadow s'appliquent) ; Surge ; une fois par tour |
| Lecture « DoT total » pour l'interface et les bots | `Core/Classes/warlock.lua` | `Warlock.siphonPreview(c)` : soin qu'elle rendrait maintenant (après PV max et réduction de soin) |
| Cible « each enemy with DoT » | `Core/Effects.lua` | filtre de cible pour Malefic Rapture |
| Effet « the demon acts now » | `Core/Classes/warlock.lua` | rejoue l'`onTurnEnd` du démon en jeu ; condition de jeu « No demon. » pour Health Funnel |
| Copie de DoT | `Core/Effects.lua` | Soul Swap : `pain` de la cible posé sur les autres, sans passer par le bonus |
| Infobulle propre au Warlock pour `Pay N HP`, texte de la ressource | `Core/Language.lua` l. 271 et 300 | « gained by paying HP: 1 per 3 HP, up to 5. » (le texte actuel parle des morts et des drains) |
| Mot de règle « Life Tap » du Priest | `Core/Classes/priest.lua` l. 97 | renommer le mot de règle de Shadow Covenant (par exemple « Masochism ») : le harnais refuse un mot de règle qui porte le nom d'une carte, et Life Tap devient une carte du Warlock |
| Class Call du Warlock | `Core/ZoneRules/blackrock.lua` (`BR.CLASS_CALL`) | état Burning Pact (§ 5.1) si le joueur le retient |
| Données | `Data/Warlock.lua`, `ns.Classes.warlock` (`hp = 70`, `resource = { id = "shards", cap = 5, keep = false }`, `fixedCard`, `startRelic = "orb_of_soranruk"`), `Data/Talents/warlock.lua` | 34 cartes + Siphon Life, 6 bibelots, 7 épiques, arbre |
| Tests | `Sim/tests_warlock.lua`, `Sim/tests_epic_warlock.lua`, `EXTRA` ou exception de grille pour Siphon Life dans `Sim/tests.lua` | |

## 9. Progression (niveaux de classe 1 à 7)

| Niveau | Affliction | Demonology | Destruction | Bibelots |
|---|---|---|---|---|
| 1 | Seed of Corruption, Unstable Affliction, Curse of Exhaustion, Haunt, Malefic Rapture, Dark Pact | Summon Imp, Summon Voidwalker, Demonbolt, Spell Lock, Soul Link, Health Funnel | Immolate, Incinerate, Conflagrate, Shadow Ward, Chaos Bolt, Rain of Fire | Orb of Soran'ruk, Healthstone |
| 2 | Soul Swap | Hand of Gul'dan | Soul Fire | |
| 3 | | | | Felcloth Bag |
| 4 | Agony (rare) | Soulstone (rare) | Eradication (rare) | |
| 5 | | | | The Black Book |
| 6 | Death Coil | Summon Felhunter | Shadowfury | |
| 7 | Summon Darkglare (rare) | Summon Felguard (rare) | Summon Infernal (rare) | Infernal Stone, Felheart Horns |

Plus les 4 cartes de départ au niveau 1 (22 cartes ; 34 au niveau 7), et Siphon Life hors grille. Aucune rare au
niveau 1, comme le Druid, le Mage et le Rogue. Le niveau 1 suffit pour jouer la boucle dans chaque voie : un
paiement à DoT, une défense, l'Interrupt.

## 10. Interface (en mots ; disposition maquettée à part)

- **Pastille de classe** : nombre de Soul Shards (0 à 5, ou au plafond relevé), plafond visible ; si un reste existe
  (§ 1.2), « 2/3 HP to next ». Sous la pastille, l'aperçu de Siphon Life : « Siphon Life: +N HP », où N est le soin
  qu'elle rendrait maintenant (après PV max et réduction de soin) ; si une partie est perdue, « (M over max HP) ».
- **Siphon Life** : une place à part dans la main, toujours au même endroit, cadre distinct des cartes du deck ; son
  texte affiche le chiffre du moment. Grisée à 0 Soul Shard ou déjà jouée ce tour.
- **DoT** : la valeur de chaque ennemi existe déjà ; ajouter la somme des DoT (pour lire Siphon Life d'un coup d'œil)
  et une marque sur l'ennemi que son prochain tic tuera (« son DoT part avec lui »).
- **Cartes payantes** : le coût en PV visible comme le mana ; à 5 Soul Shards, la carte payante signale que le Soul
  Shard serait perdu. Une carte injouable faute de PV le dit (« Not enough HP. »).
- **Journal** : « +1 Soul Shard », « Soul Shard lost », « Siphon Life: healed N (M possible) ».
- **Infobulles** : `Pay N HP` (§ 1.1), Soul Shard (§ 1.2), Siphon Life (règle et cas : morts, PV pleins).

## 11. Conseils pour les bots

- **Encaisser** (Siphon Life) si l'une de ces conditions est vraie :
  1. le prochain tour ennemi tuera un ennemi qui porte un DoT (tic mortel ou coup prévu) et le DoT total actuel
     dépasse ce qui restera après sa mort ;
  2. le combat se termine probablement au prochain tour ennemi (tous les ennemis à tic mortel) ;
  3. DoT total ≥ 5 × Soul Shards et les Soul Shards sont au plafond (sinon le paiement suivant est perdu) ;
  4. PV sous le seuil où les cartes payantes deviennent injouables (PV ≤ 3 × cartes payantes en main + 3).
- **Ne pas encaisser** si le soin réel (après PV max) est inférieur à 3 × Soul Shards, sauf conditions 1 et 2.
- **Ordre dans le tour** : les cartes payantes à DoT d'abord (chacune profite des Soul Shards des précédentes), la
  plus grosse valeur « to all » en dernier ; Siphon Life après le dernier DoT du tour ; payer à 5 Soul Shards
  seulement si le bonus de DoT vaut le Soul Shard perdu.
- **Demonology** : garder 3 à 5 Soul Shards tant que le démon est en jeu ; encaisser seulement aux conditions 1, 2
  et 4. **Destruction** : au plafond contre un boss, Soul Fire si les PV sont au-dessus de 60 %, Siphon Life sinon.
- **Statistiques à sortir** : PV payés, PV rendus par Siphon Life, PV rendus possibles (sans plafond des PV max),
  Soul Shards perdus au plafond, Soul Shards perdus en fin de combat.

## 12. Risques d'équilibrage

- **Soin par combat** : une fois par tour, jusqu'à 25 PV. Contre trois ennemis, le DoT dépasse le plafond dès le tour
  2 ; un bon joueur peut rendre plus de PV qu'il n'en perd. Leviers, dans l'ordre : 4 PV par Soul Shard au lieu de
  5 ; 2 mana pour Siphon Life ; un DoT de départ plus bas.
- **Bonus « to all »** : +1 par Soul Shard sur chaque ennemi : Seed of Corruption à 5 Soul Shards contre trois
  ennemis = 21 DoT. Levier : bonus réduit de moitié sur les cartes à tous.
- **Agony + Soul Shards** : un DoT qui ne baisse plus et grossit à chaque carte ; Agony est rare de niveau 4 pour
  cette raison. Levier : coût 2.
- **Soul Link et Infernal Stone** : encaisser chaque tour sans repartir de 0. Soul Link garde 1 Soul Shard en base.
- **Westfall trop facile** : le deck de départ avec Orb of Soran'ruk tue un groupe de trois en deux tours dans
  l'exemple § 2.1 (main favorable). À mesurer au bot `human` au compte neuf avant tout autre réglage.
- **Spirale à PV bas** : sans PV, pas de paiement, pas de Soul Shard, pas de soin. Healthstone et Soulstone sont les
  seuls filets ; les bots doivent encaisser avant (§ 11, condition 4).
- **Proximité avec le Priest Shadow et le Rogue** : les trois posent du DoT. Différence : le Warlock paie en PV,
  renforce son DoT par les Soul Shards et se soigne sur le DoT total.

## 13. Questions ouvertes pour le joueur

1. Tu es à 70/70 avec 5 Soul Shards et le dernier ennemi meurt de son DoT au prochain tour : Siphon Life rend 0 et
   vide les Soul Shards. La fiche la laisse jouable (aperçu « +0 »). Préfères-tu qu'elle soit grisée à PV pleins ?
2. Tu encaisses au début du tour, puis tu joues encore deux cartes payantes : Siphon Life ne revient qu'au tour
   suivant (une fois par tour). Veux-tu pouvoir la rejouer dans le même tour si tu as de nouveau des Soul Shards ?
3. Life Tap devient une carte du Warlock, et le Priest a un mot de règle « Life Tap » (Shadow Covenant). D'accord
   pour renommer celui du Priest (« Masochism ») ?
4. Contre Nefarian, le Class Call te ferait payer 3 PV de plus par carte payante pendant un tour (Burning Pact), ce
   qui donne aussi un Soul Shard de plus par carte. D'accord, ou préfères-tu qu'il appelle des démons ennemis ?
5. Le bibelot de départ devient Orb of Soran'ruk (DoT 2 sur tous au début du combat) et Healthstone passe en bibelot
   commun. D'accord, avec 70 PV de départ ?
