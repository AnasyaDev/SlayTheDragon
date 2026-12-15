# Les légendaires de spécialisation

Les onze voies proposées et les six approfondissements sont jouables depuis le 15 décembre 2026. La [feuille de route](feuille-de-route.md#les-voies-de-spécialisation) indique les règles livrées et les résultats des simulations. Les [objectifs des chapitres](feuille-de-route.md#registre-des-histoires-livrées) permettent de préparer les essais. Les propositions d’origine restent ici pour suivre les décisions de conception.

## Décisions prises pendant l’intégration

- Le premier emprunt des Arcanes donne Alter Time en main. Le bouton reste réservé à Borrow Time et affiche le mana prévu avant les bonus du prochain tour.
- Destruction peut placer deux marques sur un même ennemi. Une incantation sans marque libre frappe immédiatement à demi-puissance. Cataclysm est gratuit en mana, consomme les fragments et soigne 5 PV par fragment. À trois fragments, les marques explosent sur tout le groupe. La variante de Soul Link s’appelle Brimstone Veil.
- Les exemplaires de Strike alternent entre droite et gauche avant le mélange. Le marchand annonce le côté de la prochaine copie. Les ouvertures d’Armes et le lien de Discipline apparaissent sur leurs cibles.
- Le Voleur Finesse rappelle son ombre sur la cible choisie ou attend la furtivité du prochain tour. La diffusion de poison d’Assassinat porte le nom de Toxic Cloud.
- Le tir de Précision est gratuit et sa puissance dépend de la Frenzy conservée. En Survie, le premier piège déclenché dans le tour donne également 4 Absorb. Spring the Trap cible directement une des deux icônes de piège.
- Les épreuves utilisent des cartes accessibles avant la légendaire. Par exemple, le Démoniste Destruction forme des paires d’attaques au cours d’un même tour et le Prêtre Sacré reçoit un soin sur sa première compétence du tour au deuxième chapitre.

## La promesse d’une légendaire

On doit reconnaître la voie à la première main. Une carte que l’on aurait laissée au marchand doit soudain devenir intéressante. Enfin, deux joueurs avec la même main doivent pouvoir choisir des séquences différentes selon l’intention du boss.

Le lot couvre **onze nouvelles voies** et **six légendaires existantes approfondies**. Legion’s Call reste la référence pour la profondeur de jeu. Les cinq voies jouables du Druide sont décrites dans le document de suivi.

- Une seule légendaire équipée, compatible avec les talents de la classe. L’héroïque reste accessible sans légendaire une fois débloqué.
- Chaque famille de cartes qui perd son utilité reçoit des variantes, y compris les cartes du marchand. Les améliorations et la carte originale persistent. Les variantes sont définies par classe dans les fichiers `Data/Paths*.lua`.
- Les cartes neutres, les potions et les objets de quête restent reconnaissables. Conserver une réponse aux attaques, aux incantations et aux combats à plusieurs cibles.
- La règle de la légendaire reste passive. Le bouton du sort montre la prochaine décision. La ressource de classe continue à servir. Privilégier un seul compteur supplémentaire. Le Bosquet demande trois portraits de groupe avec leurs propres PV.
- Les copies ne se copient jamais. Les gains de mana et les relances gratuits sont bornés par tour. Aucun pouvoir ne doit dépendre d’un ennemi secondaire pour fonctionner contre un boss seul.

## Démoniste

### Destruction · The Black Sun · nouvelle

**Construire un tour qui résout plusieurs sorts à la fois.** Les démons deviennent des incantations destructrices et les DoT des mèches. Chaque mèche sur une cible permet d’y suspendre un sort de Feu jusqu’au début du prochain tour. Deux sorts peuvent attendre simultanément. Une interruption ennemie annule le plus récent.

- Corruption → **Cinder Brand** pose une mèche. Summon Imp → **Rain of Cinders** suspend trois petits impacts. Soul Link → **Fire and Brimstone** étend le prochain impact aux cibles marquées.
- **Cataclysm** dépense les fragments d’âme pour déclencher les impacts en attente immédiatement. Chaque fragment renforce un impact. À trois fragments, les marques explosent aussi. Le sort remplace Siphon Life. Demon Skin devient **Ashen Pact** et rend une partie des PV engagés lorsque la marque est consommée.
- Face à une interruption, on peut sauver un seul sort ou attendre pour en grouper deux. En monocible, les deux mèches peuvent viser le même adversaire.
- Quête *A Sun Below Ground*. Rapporter des braises qui ne refroidissent jamais, faire partir deux incantations ensemble puis affronter leur propriétaire dans une mine.

### Affliction · Everlasting Affliction · approfondissement

**Déplacer les malédictions avant de perdre leur cible.** Soul Blight et Shroud of Pain gardent leur fonctionnement. Un ennemi peut porter le **Soul Effigy**. Tant que l’effigie tient, elle reçoit les dégâts périodiques transférés par le joueur.

- Summon Imp → **Soul Effigy** marque un ennemi et lui applique un DoT. Déplacer la marque conserve les DoT déjà déposés. Une seule marque à la fois.
- Une attaque sur une autre cible devient **Soul Swap**. Elle frappe et transfère jusqu’à trois points de DoT à la cible marquée. Si cette dernière est la seule cible, la carte déclenche immédiatement trois points de DoT en les consommant.
- **Soul Tithe** garde son soin et son effet à trois fragments. À ce seuil, elle permet aussi de répliquer une fois le prochain tic de l’effigie sur les autres ennemis. La copie ne déclenche aucun nouveau transfert.
- Faut-il sacrifier les derniers tics d’un ennemi pour le tuer avant qu’il frappe, ou les mettre à l’abri sur le boss pour préparer la diffusion ?

## Mage

### Feu · The Phoenix Crown · nouvelle

**Entretenir une flamme entre les tours.** Chaque sort de Feu différent joué à la suite monte la chaleur d’un cran, jusqu’à trois. Répéter une carte garde la chaleur. Finir un tour sans lancer de sort de Feu en retire un cran.

- Frostbolt → **Kindling** prépare une incantation. Mana Shield → **Cauterizing Ward** protège et empêche le refroidissement. Arcane Blast → **Flashpoint** frappe sans délai et permet de compléter une séquence.
- **Phoenix Dive** consomme la chaleur pour frapper une cible. À deux crans, le feu se propage. À trois, la prochaine incantation de Feu part aussitôt et revient une fois en main sous forme de copie éphémère.
- Contre deux cibles fragiles, la propagation vaut souvent plus qu’un tour de préparation supplémentaire. Face au boss, conserver Pyroblast jusqu’au troisième cran devient un vrai choix.
- Quête *The Last Ember*. Porter une braise sur plusieurs combats, la rallumer après une extinction, affronter le phénix à sa renaissance.

### Arcanes · The Borrowed Hour · nouvelle

**Déplacer du mana entre deux tours.** Les cartes de Feu deviennent des sorts coûteux et les cartes de Givre des moyens de différer le paiement. Le joueur voit en permanence le mana disponible au prochain tour.

- Frostbolt → **Deferred Bolt** inflige ses dégâts au tour suivant. Mana Shield → **Mana Escrow** réserve un mana et le rend au prochain tour avec de l’Absorb. Fireball → **Arcane Comet** gagne un impact si le joueur dispose d’au moins quatre manas.
- **Borrow Time** donne deux manas maintenant, retirés du tour suivant. Le sort reste indisponible jusqu’au remboursement. La dette ne peut pas réduire le mana de départ sous un. Les tours gratuits ne permettent pas de la contourner.
- Avec 3 mana et une comète à 4, emprunter permet de tuer un lanceur de sorts immédiatement. Si le boss prépare une grosse attaque au tour suivant, économiser devient préférable.
- Quête *The Missing Minute*. Retrouver la minute absente d’une horloge, emprunter puis rembourser dans le même combat, battre le gardien du temps.

### Givre · Eternal Winter · approfondissement

**Choisir quels ennemis libérer du gel.** Les cartes offensives deviennent des sorts de Givre. Les protections préservent le contrôle. Ice Fracture garde son coût et son effet actuels.

- Mana Shield → **Permafrost** protège la durée de Demoralized d’une cible jusqu’au prochain tour. Arcane Missiles → **Ice Shards** frappe une fois de plus les cibles gelées. Flamestrike → **Whiteout** répartit le gel sur tout le groupe.
- Une cible protégée par Permafrost est exclue de **Ice Fracture**. Marquer le boss permet de briser le gel des renforts sans s’exposer à sa riposte. Un nouveau marquage remplace le précédent.

## Guerrier

### Armes · The Final Measure · nouvelle

**Préparer une exécution précise.** Chaque attaque différente sur le même adversaire ouvre une faille, jusqu’à trois. Changer de cible laisse une seule faille sur l’ancienne cible. Les cartes de défense servent aussi à préparer le prochain coup.

- Strike → **Measured Cut** ouvre la première faille. Defend → **Half Guard** bloque et préserve les failles lors du prochain changement de cible. Bloodrage → **Sharpen Edge** transforme de la Rage en pénétration.
- **Mortal Verdict** consomme les failles. À une, il ignore l’Absorb. À deux, il applique Sundered avant de frapper. À trois, il autorise Execute au-dessus de son seuil habituel pendant ce tour.
- Frapper maintenant évite un bouclier. Attendre la troisième faille permet d’utiliser un Execute qui encombrait la main.
- Quête *Three Notches*. Identifier trois marques sur une lame, varier les attaques sur une cible, retrouver le duelliste qui les a laissées.

### Fureur · The Red Tempo · nouvelle

**Alterner main droite et main gauche.** Les attaques portent un côté. Changer de main augmente la cadence. Rejouer le même côté conclut la série avec un coup renforcé. Les cartes défensives deviennent des parades offensives qui permettent de changer de côté.

- Strike → **Right Hook** ou **Left Hook**, en alternance dans le deck de départ. Defend → **Cross Guard** retourne la prochaine attaque. Heroic Strike → **Twin Impact** peut conclure des deux côtés.
- **Blood Rush** dépense la cadence. Chaque paire complète restitue 2 PV. À deux paires, la première attaque de la prochaine série coûte un mana de moins. Une seule réduction par tour.
- Avec deux cartes droites en main, on peut terminer la série pour tuer ou utiliser une parade afin de continuer à se soigner. Les cartes nouvellement acquises indiquent leur côté avant l’achat.
- Quête *The Second Glove*. Retrouver le gant manquant d’un champion, réussir deux paires, le défier sur son ancien terrain.

### Protection · The Immovable Object · approfondissement

**Jouer autour des intentions adverses.** Les attaques de Fureur deviennent des contres. Les grandes frappes d’Armes deviennent des gardes qui rendent des dégâts. Shield Breaker garde sa conversion actuelle.

- Strike → **Shield Jab** prépare une riposte. Whirlwind → **Ring of Steel** riposte une fois contre chaque attaquant. Execute → **Last Stand Reversal** double la prochaine riposte si les PV sont bas.
- L’aperçu de **Shield Breaker** montre l’Absorb restant et les contres encore couverts après dépense. Trois petites attaques annoncées donnent envie de garder le bouclier. Une incantation non offensive invite à le dépenser.

## Prêtre

### Discipline · The Golden Thread · nouvelle

**Choisir qui punir au moment où le bouclier cède.** Une seule cible porte le lien. Les dégâts effectivement absorbés alimentent une réserve de pénitence, plafonnée à 12. Le lien persiste entre les tours. Si la cible meurt, la réserve reste disponible.

- SW: Pain → **Binding Word** pose le lien et une petite protection. Inner Fire → **Woven Ward** maintient une partie de la barrière entre les tours. Smite → **Sentence** permet de déplacer le lien en attaquant.
- **Absolution** décharge la réserve sur la cible liée. Sous Atonement, la moitié des dégâts devient aussi du soin. Sans cible liée, le sort convertit la réserve en Absorb, sans alimenter à nouveau la pénitence.
- Lier le lanceur de sorts au fond du groupe permet de le tuer en bloquant les coups des autres.
- Quête *A Debt of Mercy*. Récupérer un fil d’or dans une chapelle, protéger un blessé, retrouver le collecteur de dettes.

### Sacré · The Unanswered Prayer · nouvelle

**Préparer des miracles dans un ordre choisi.** Un soin direct, une application de Regen et une attaque sacrée inscrivent chacun un vers différent dans le livre de prières. Chaque vers ne peut apparaître qu’une fois et reste inscrit entre les tours.

- Inner Fire → **First Verse** protège et pose Regen. SW: Pain → **Candlelight** inflige des dégâts sacrés. PW: Shield → **Benediction** donne une barrière et un petit soin direct.
- **Amen** consomme les vers. Le dernier détermine le miracle, soin direct pour restaurer des PV, Regen pour protéger le tour suivant, attaque pour frapper le groupe. Chaque vers supplémentaire augmente son effet. Un soin à PV pleins inscrit bien son vers.
- Placer le soin en premier ou en dernier suffit à changer l’issue du tour avec la même main.
- Quête *Three Voices*. Compléter un cantique, en retrouver l’ordre auprès de trois témoins, puis répondre au chœur de la crypte.

### Ombre · Surrender to Madness · approfondissement

**Choisir quand sortir de la forme du Vide.** À 5 Insanity, les cartes sacrées ont une seconde face. Elles accélèrent l’accumulation de folie, avec un coût croissant en PV. L’interface montre la prochaine face avant le franchissement du seuil.

- Flash Heal → **Vampiric Embrace** restitue une partie des prochains dégâts. PW: Shield → **Black Veil** retarde une partie des dégâts jusqu’au tour suivant. Holy Nova → **Void Echo** frappe les ennemis porteurs d’un DoT.
- **Void Pulse** garde son soin et son explosion. Repassez sous 5 pour retrouver les cartes de soin. Une seule entrée dans le Vide par tour évite les boucles de transformation. Les dégâts retardés restent dus après la sortie.

## Voleur

### Combat · The Loaded Coin · nouvelle

**Manipuler un résultat annoncé.** Une pièce montre le prochain bonus. Face procure une frappe supplémentaire, pile une parade. Les attaques la retournent. Les compétences la maintiennent. Les coups de grâce dépensent le Combo et déclenchent le côté visible.

- Sinister Strike → **Crooked Cut** retourne la pièce après le coup. Feint → **Palm the Coin** empêche le prochain retournement. Backstab → **Double Cross** déclenche le côté opposé si la carte ouvre le tour.
- **Double Down** dépense deux Combo pour activer les deux faces à la fois, puis verrouille la pièce jusqu’au tour suivant.
- Avec une attaque multiple annoncée, préparer pile peut valoir davantage qu’une frappe supplémentaire. L’ordre des cartes prime sur la chance.
- Quête *Heads I Win*. Suivre une pièce truquée de taverne en taverne, démasquer le tricheur puis lui proposer son propre jeu.

### Finesse · A Shadow Behind · nouvelle

**Programmer le prochain tour.** La première attaque jouée en Stealth laisse une ombre sur sa cible. Au début du tour suivant, elle répète les dégâts de base de cette attaque, sans coût, sans gain de Combo et sans copie supplémentaire.

- Sinister Strike → **Shadow Cut** marque la cible pour l’ombre. Feint → **Fade** donne Stealth si une ombre attend. Eviscerate → **Afterimage** enregistre les Combo réellement dépensés pour la répétition.
- **Shadow Recall** déclenche l’ombre immédiatement sur la cible choisie. Si l’on attend, l’ombre rend Stealth au tour suivant. Une cible morte est remplacée par la première cible vivante.
- Un boss s’apprête à lever son bouclier. Rappeler l’ombre avant le bouclier empêche de la perdre contre l’Absorb, au prix de l’ouverture gratuite du tour suivant.
- Quête *The Other Footsteps*. Suivre un deuxième jeu de traces, tendre une embuscade, affronter sa propre doublure.

### Assassinat · The Last Whisper · approfondissement

**Décider où se propagera le poison.** Les attaques de zone sèment, les ouvertures concentrent, les coups de grâce déplacent. Toutes les sources de DoT gardent le même compteur par ennemi.

- Pistol Shot → **Toxic Dart** déplace jusqu’à trois points de DoT depuis l’ennemi le plus atteint. Blade Flurry → **Contagion** diffuse une seule fois le prochain poison. Ambush → **Deep Injection** protège trois points de DoT sur sa cible jusqu’à la fin du tour.
- **Venom Burst** laisse les points protégés en place. Tuer avec une attaque ordinaire conserve la propagation intégrale. Une explosion anticipée peut empêcher le groupe de frapper.

## Chasseur

### Précision · One Perfect Shot · nouvelle

**Annoncer sa cible à l’avance.** Le familier reste en reconnaissance. Sa frappe automatique devient un cran de visée sur la cible marquée, jusqu’à trois. Changer de cible perd un cran. Les techniques qui faisaient attaquer le familier deviennent des préparations de tir. Lone Wolf améliore le premier cran.

- Arcane Shot → **Rangefinder** pose la marque. Disengage → **Steady Position** permet de garder sa visée lorsqu’on change de cible. Kill Command → **Spotter’s Call** révèle le seuil de létalité et ajoute un cran.
- **Deadeye** dépense la visée sur une cible. Au deuxième cran, le tir traverse l’Absorb. Au troisième, il interrompt aussi l’incantation si la cible peut être interrompue.
- Le tireur peut se débarrasser du renfort maintenant ou garder son troisième cran pour interrompre le boss.
- Quête *A Feather in the Wind*. Relever trois traces de passage, patienter pendant un leurre, débusquer le guetteur.

### Survie · The Last Snare · nouvelle

**Préparer une réaction à l’intention annoncée.** Deux pièges peuvent être armés dans un ordre choisi. Un coup direct déclenche le premier. Une incantation ou un renforcement déclenche le second. Un piège sans déclencheur attend le prochain tour.

- Arcane Shot → **Tripwire** blesse et prépare un piège de contact. Disengage → **False Trail** permute les deux pièges. Kill Command → **Flush Out** force le familier à déclencher le premier sans l’épuiser, une fois par tour.
- **Spring the Trap** déclenche manuellement le piège choisi et le consomme. Ce choix passe par les icônes des pièges déjà visibles. Avec Lone Wolf, Flush Out devient un leurre qui conserve le même effet.
- Contre une cible immunisée à l’étourdissement, la partie contrôle d’un piège devient une protection. On conserve ainsi un intérêt à piéger un boss.
- Quête *The Empty Cage*. Suivre les traces d’une bête qui échappe à chaque piège, anticiper sa fuite, la libérer du braconnier.

### Maîtrise des bêtes · Echo of the Pack · approfondissement

**Donner un rôle à chaque membre de la meute.** Les échos gardent leur plafond de trois. Chaque écho prend le symbole du dernier ordre donné, et les ordres se résolvent de gauche à droite.

- Growl → **Call the Bear** produit de l’Absorb. Barbed Shot → **Call the Lynx** ajoute un saignement. Counter Shot → **Call the Hawk** affaiblit la cible avant les frappes suivantes.
- **Pack Hunt** exécute les ordres et garde sa quatrième frappe à trois échos. Avec Lone Wolf, le Chasseur reproduit ces actions. À trois échos, un nouvel ordre peut remplacer le plus ancien. L’aperçu montre celui qui sera perdu.

## Druide

### Restauration · Druid of the Grove · jouable

[Galerie du client simulé](../build/revue/SlayTheDragon.html) · [Exercice interactif à Westfall](../build/revue/Bosquet.html) · [Résultats héroïques](feuille-de-route.md#le-bosquet)

**Tu es le soigneur du groupe.** À l’entrée de chaque zone, le Druide invoque un Ours, un Félin et un Sélénien. Ils occupent la première ligne et agissent automatiquement. Le Druide reste en Arbre de vie derrière eux. La victoire exige toujours de vaincre tous les ennemis. Seule la mort du Druide termine l’expédition.

#### Une équipe qui traverse la zone

| Compagnon | PV de départ | Action en fin de tour du joueur | Ce que sa perte change |
|---|---:|---|---|
| Ours | 16 | Gagne 1 Absorb et frappe la cible marquée pour 1. | Les attaques de mêlée atteignent les autres compagnons. L’interception devient indisponible. |
| Félin | 10 | Frappe la cible marquée pour 3, puis 2 de plus si elle a un DoT. | Les combats contre une cible unique durent plus longtemps. |
| Sélénien | 12 | Inflige 1 à chaque ennemi. | Les groupes deviennent plus difficiles à contenir. |

Chaque compagnon gagne 3 PV max à Stranglethorn, puis 2 au marais et 1 dans chacune des deux dernières zones. Ils atteignent 23, 17 et 19 PV à Blackrock. Le survol du portrait annonce la hausse suivante. Voir les [mesures de survie](equilibrage-voies.md#contre-épreuve-du-bosquet-et-du-voleur-combat).

Les compagnons attaquent dans cet ordre. Si la marque disparaît, ils visent le premier ennemi vivant.

**La mort d’un compagnon dure jusqu’à la prochaine zone**, y compris au camp, chez le marchand et contre le boss. Son portrait reste grisé avec « Returns next zone ». Rebirth protège uniquement le Druide. Un atterrissage, une déconnexion ou une reprise ne rendent aucun compagnon. À l’entrée de la zone suivante, les trois reviennent à pleine vie, sans coût.

Les survivants retrouvent leurs PV après la victoire. Seule la perte d’un compagnon persiste. Cela évite de prolonger chaque combat devant un dernier ennemi pour soigner gratuitement toute l’équipe. Le Druide conserve ses PV selon les règles actuelles.

#### Intentions et préférences

Une préférence appartient à une **action ennemie**. Le même boss peut alterner plusieurs comportements. Tout ennemi existant qui n’a pas reçu de règle particulière utilise la mêlée pour ses attaques directes. Les coûts en PV, les malédictions de deck et les mécaniques personnelles de boss continuent de viser le Druide.

| Comportement | Cible annoncée | Réponse possible |
|---|---|---|
| Mêlée | Ours, puis Félin, Sélénien, enfin Druide | Renforcer la protection de la première ligne. |
| Prédateur | Compagnon vivant au plus faible pourcentage de PV, puis Druide si tous sont morts | Soigner la cible ou faire intercepter l’attaque. |
| Tireur | Druide, même si les trois compagnons vivent | Protéger l’arrière ou éliminer le tireur. |
| Balayage | Tous les compagnons vivants, ou le Druide si la ligne est vide | Soigner plusieurs alliés. Pas d’interception. |

**La cible est fixée à l’annonce.** Le portrait de la cible et les dégâts prévus figurent sur l’intention. Soigner le Félin ne déplace pas une attaque déjà annoncée. Au survol d’une protection, les PV attendus changent sur chaque portrait concerné, avec un repère de danger mortel. Le survol de l’Ours avec Stand Guard sélectionné permet de vérifier les conséquences de l’interception avant de valider. Les égalités suivent l’ordre Ours, Félin, Sélénien.

La prévision résout les ennemis dans l’ordre réel. Si une cible tombe avant une autre action, celle-ci suit sa préférence sur les survivants. Les coups restants d’une même rafale se perdent à la mort de leur cible. Chaque impact de balayage est divisé par le nombre de cibles, arrondi au supérieur.

#### Un premier deck jouable dès Westfall

| Carte de départ | Variante | Effet de base |
|---|---|---|
| Wrath ×3 | **Briar Mark** | Inflige 4, pose un saignement et désigne la cible du groupe. |
| Thick Hide, exemplaires 1 et 3 | **Living Bark** | Donne 2 Absorb et soigne 1 PV à un allié, Druide compris. |
| Thick Hide, exemplaires 2 et 4 | **Wild Bond** | Renforce la prochaine action de la cible. L’Ours gagne 7 Absorb supplémentaires, le Félin frappe pour 7 de plus ou le Sélénien inflige 3 de plus à chaque ennemi. Cibler le Druide donne 1 Sève. |
| Maul, exemplaire 1 | **Stand Guard** | Donne 5 Absorb à un allié. Si la cible est l’Ours, il intercepte la prochaine attaque directe visant un autre allié ce tour. |
| Maul, exemplaire 2 | **Oak Ward** | Donne 2 Absorb immédiatement et 2 de plus au début du prochain tour. |
| Ferocious Bite ×1 | **Wild Hunt** | Frappe pour 3 + 1 par point de Sève dépensé. À partir de 2 Sèves, chaque compagnon vivant agit. |

L’ordre des exemplaires dans le deck avant mélange détermine les variantes. Une suppression peut donc modifier l’alternance. Les bonus de lien se cumulent jusqu’à la prochaine action. Déclencher Wild Hunt peut consommer le bonus avant la fin du tour. **Pack Roar**, la variante de Mark of the Wild, renforce les trois compagnons vivants et fait piocher une carte. Au premier palier, l’Ours gagne 4 Absorb supplémentaires, le Félin frappe pour 4 de plus et le Sélénien inflige 2 de plus à chaque ennemi. Le premier lien avant une action gagne aussi 2 points par zone après Westfall. Le lien et la protection différée s’affichent au-dessus des portraits.

Les soins ciblés et la régénération du Bosquet sont réduits avant les bonus de talent. Au premier palier, Healing Touch rend 6 PV, Regrowth rend 2 PV et donne 1 Regen, Rejuvenation donne 2 Regen et Swiftmend rend 1 PV par point de Regen de la cible. Tranquility rend 1 PV et donne 1 Regen à tout le groupe. Les soins de groupe ne déclenchent qu’une fois les talents qui donnent une ressource par carte.

**Lifeline** coûte 1 mana, une fois par tour. Il rend 2 PV à un compagnon vivant ou 1 PV au Druide en Arbre. Pendant le prêt de quête il rend toujours 5 PV. Une carte ou un sort de soin direct produit 1 Sève, même si plusieurs unités en bénéficient. Regen seul ne produit pas de Sève.

**Exemple de tour avec 2 manas.** Dans [l’exercice de Westfall](../build/revue/Bosquet.html), un prédateur de 11 PV vise le Félin pour 8 dégâts. Un second ennemi frappera l’Ours pour 9. Le groupe inflige 5 dégâts au prédateur avant sa riposte. Wild Bond sur le Félin suffit à le tuer. Stand Guard sur l’Ours protège ensuite ses 2 derniers PV. Une autre solution consiste à jouer Pack Roar pour éliminer le prédateur et renforcer l’Ours, puis Lifeline pour que l’Ours survive à la seconde frappe.

#### Quête et essais

*The Ones We Carry* prête successivement le Félin, la première ligne puis le groupe complet pour une rencontre. Le joueur apprend d’abord à soigner une cible, puis à intercepter, puis à lire les intentions combinées. Le chapitre final demande de garder deux compagnons en vie. Un échec laisse la quête rejouable.

Les trois épreuves, les combats à plusieurs cibles et le passage de zone sont couverts par les tests. Les vérifications dans WoW restent à faire, surtout à petite échelle et après un atterrissage. Le [document de suivi](feuille-de-route.md#le-bosquet) décrit les contrôles et les valeurs retenues.

## Suivi des essais

Les six classes ont été développées en parallèle puis vérifiées avec le même moteur de combat. Les tests de reprise et de rejeu sont dans `Sim/tests_paths.lua` et `Sim/tests_stories.lua`. Les contrôles par classe se trouvent dans `Sim/tests_paths_*.lua`. Le parcours à la souris est dans `Sim/ui_quests.lua`.

Les prochains essais en jeu doivent couvrir un boss seul, trois ennemis et un tour sous menace létale. Relever les utilisations du sort, les ressources perdues au plafond et les morts par zone. Comparer les mêmes départs avec et sans légendaire, avec et sans talents. Vérifier qu’une reprise après atterrissage restitue la cible, les coûts en attente et les cartes transformées.
