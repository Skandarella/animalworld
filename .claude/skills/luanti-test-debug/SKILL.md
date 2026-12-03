---
name: luanti-test-debug
description: Teste, simule et débogue le mod animalworld dans le vrai moteur Luanti 5.18 en headless - lint (luacheck), test de chargement et de contenu (œufs, modèles, textures, sons, recettes, drops, règles de spawn), simulation de comportement de chaque mob dans un enclos (morts, sorties de l'eau, blessures), simulation des conditions de spawn sur un monde v7 généré, scénarios ad hoc, monde de dev pour le test en jeu, lecture du log. À utiliser après toute modification, pour reproduire un bug ou répondre à « que se passe-t-il si… ».
---

# Tester et simuler animalworld

On teste dans le **vrai moteur** (Luanti 5.18 headless), jamais avec un faux `core` réécrit à la main.
Ne rien installer ni télécharger sans accord explicite. Les mondes de test sont dans `$TMPDIR/animalworld_*`,
jamais dans le projet ; les mods d'aide y sont écrits à chaque lancement : **jamais de mod de test dans le dépôt**.

Scripts dans `.claude/skills/luanti-test-debug/scripts/`, utilisables depuis n'importe quel dossier :

| But | Commande | Durée |
|---|---|---|
| Lint, sons, traductions | `lint.sh [fichiers.lua...]` | 2 s |
| Chargement + contenu + règles de spawn | `[EXTRA_CONF="clé = valeur"] load_test.sh [secondes]` | ~10 s |
| Comportement de chaque mob dans un enclos | `sim.sh habitat [-o sim_mobs=wolf,fox] [-o sim_duration=60]` | ~1 min 20 (90 mobs) |
| Animaux aquatiques en aquarium (vide / décoré) | `sim.sh aquarium [-o sim_scare=1] [-o sim_duration=300]` | ~6 min (13 animaux, 5 min) |
| Marcheurs dans des enclos clôturés (évasions) | `sim.sh pen [-o sim_mobs=…] [-o sim_per_type=3]` | ~2 min 30 (68 marcheurs) |
| Marcheurs au fond d'une fosse d'1 bloc (grimpent-ils ?) | `sim.sh climb` | ~2 min |
| Volants dans des volières fermées (modèle à travers la vitre) | `sim.sh aviary [-o sim_wall=xpanes:pane_flat]` | ~2 min 30 |
| Où chaque mob peut apparaître (monde v7) | `sim.sh spawn [-o sim_grid=5] [-o sim_spacing=400] [-s 42]` | ~1 min (grille 5), ~5 min (7) |
| Scénario ad hoc | `sim.sh /chemin/scenario.lua [-m singlenode\|v7] [-o clé=val] [-t 300]` | |
| Monde de dev pour le test en jeu | `dev_world.sh [--new] [--launch]` | |

`lib.sh` regroupe le code commun (binaire Luanti, mods disponibles, monde temporaire, analyse du log).
Codes de sortie de tous les scripts : 0 OK, 1 échec ou problème du mod, 2 impossible de lancer (moteur ou mod requis absent, crash, délai dépassé).

## Environnement
- Luanti 5.18.0 : `~/Downloads/luanti.app/Contents/MacOS/luanti`, trouvé automatiquement (`LUANTI_BIN` pour en changer).
- Données utilisateur : `~/Library/Application Support/minetest/` (jeu `minetest_game` = gameid `minetest`).
- Seule dépendance obligatoire : **Mobs Redo** (`mobs`), clone local `~/Documents/Awards/.audit_src/mobs` (version 20261114), déclaré par son chemin dans `.claude/test_mods.txt`. Lecture seule : ne jamais modifier ce dossier.
- Les dépendances optionnelles (hunger_ng, ethereal, xocean, VoxeLibre…) ne sont **pas** chargées : on améliore ce mod avec Minetest Game + Mobs Redo. Pour un essai ponctuel : `EXTRA_WORLDMODS=chemin1:chemin2 <script>`.
- luacheck installé (`/usr/local/bin/luacheck`), LuaJIT, Python 3 (sans PIL).

## 1. Lint (`lint.sh`, toujours)
luacheck avec `scripts/luacheckrc` (fallback LuaJIT si luacheck disparaît).
- **Bloquant** : erreurs de syntaxe, globales (W1xx). Seule globale écrite : `animalworld` (plus le champ `mobs.custom_spawn_animalworld`). Une nouvelle globale légitime s'ajoute à `luacheckrc` **et** à `READ_OK` dans `lint.sh`.
- **Non bloquant**, comparé à la référence amont (commit 5a037b8) : W314 champs en double = 43 (ex. `stepheight` ou `runaway` écrits deux fois dans le même `register_mob` : seule la 2e valeur compte), W2xx = 11, W3xx = 2. Le script signale seulement les **nouveaux**. Les espaces en fin de ligne (61x) sont ignorés. Après une correction, baisser `REF_*` dans `lint.sh`.
- Sons : 87 `.ogg`, tous Vorbis mono (un son stéréo n'est pas spatialisé).
- Traductions (de, fr, ru ; pas de `template.txt`) : 290 chaînes `S()`, toutes traduites. Connu : 1 entrée inutile dans `animalworld.de.tr`.

## 2. Chargement et contenu (`load_test.sh`)
Serveur headless (mapgen v7, 127.0.0.1), arrêt après quelques secondes. Le mod d'aide vérifie dans `register_on_mods_loaded` : œuf de chaque mob, modèle `.b3d`, textures (y compris `child_texture`), sons (`nom.ogg` ou `nom.N.ogg`), drops, ingrédients de recettes, groupes, décorations, objets d'autres mods non déclarés (remarque), aliments `follow` dont aucun n'existe (remarque), et **règles de spawn** : mobs dont aucun nœud de spawn ou voisin requis n'existe dans le jeu (remarque).

Référence (Minetest Game + Mobs Redo) : `objets=336 noeuds=130 recettes=317 decorations=5 mobs=90 projectiles=4 spawnables=89 problemes=0 remarques=18`. Tout `PROBLÈME` est une régression.
Avec le serveur d'amelaye (ethereal + farming redo : `EXTRA_WORLDMODS=~/Documents/Awards/.audit_src/ethereal:~/Documents/Awards/.audit_src/farming`) : `recettes=318 spawnables=90 problemes=0 remarques=16`. everness y est aussi installé, mais pas de copie locale : non testé.
Corrigés le 03/12/2026 (amont 5a037b8 : 7 problèmes) : faute de frappe `elephantrophy` (trophies.lua), `dye:darkgreen` → `dye:dark_green` (termite.lua), recette des escargots seulement si `farming:garlic_clove` existe (snail.lua : farming redo ; d'où recettes=317 avec le farming de MTG), sons de l'orang-outan (jamais livrés : sons du singe avec `pitch` 0,6 à 0,7).
Remarques connues, **à ne pas corriger** : `dye`, `wool`, `stairs`, `walls` utilisés sans être déclarés (installés sur le serveur) ; orangutan sans aliment existant (avec le farming de MTG ; farming redo en a) ; panda sans spawn possible (pas de bambou dans MTG ; il apparaît avec ethereal, voir § 6).
Corrigé le 03/12/2026 (noms qui n'existent pas alors que leur mod est chargé, vérifiés avec ethereal + farming redo) : `default:dirt_with_conifrous_litter` (wolf, bear, wildboar : jamais d'apparition sur la litière de conifères de MTG), `default:river_water` → `default:river_water_source` dans le `fly_in` de seal, otter, leopardseal, polarbear (Mobs Redo divise la vitesse par viscosité + 1 dans un liquide absent de `fly_in` : rapport de vitesse eau de rivière / eau mesuré 0,50 à 0,52, après 0,97 à 1,00 ; l'ours polaire flotte et restait à 0,8-0,9 avant comme après), `default:dirt_withforest_litter` (anteater, indianrhino), `ethereal:grass_grove` → `ethereal:grove_dirt` (anteater), `"default_clay"` (squid), `farming:potato_omlet` (rat), `farming:cabbage6`/`carrot8` (snail), `"flowers_dandelion_yellow"` (blackbird, yak), `"livingdesert_pine_leaves*"` (yak). Fourmi : la règle de spawn part de la fourmilière elle-même (`nodes = {"animalworld:anthill"}`, toutes hauteurs), naturelle ou posée par un joueur ; avant, aucun de ses nœuds n'existait dans MTG.
Noms absents laissés tels quels (autre mod ou version, intention incertaine) : `default:coldsteppe_grass_1..6`, `default:dirt_gray`, `default:grass`, `default:kelp`, `default:softcoral_yellow`, `ethereal:banana_single`, `farming:strawberry_7`, `"heath_juniper_leaves"`, `"seaweed"`, les `mobs:*` de mobs_animal. Ponte, corrigée le 03/12/2026 : le nandou et le tétras lyre pondaient `mobs:egg`, qui n'existe qu'avec mobs_animal (sans lui, `add_item` d'un objet inconnu ne fait rien : seul le bruit de ponte). Le nandou pond `animalworld:egg` ; le tétras aussi, avec la métadonnée `hatch = "animalworld:blackgrouse"` et la description « Bird Egg (Black Grouse) » (chaînes déjà traduites). L'œuf lancé fait éclore l'oiseau de `hatch` (nandou par défaut, seulement un mob `animalworld:` enregistré) ; posé puis creusé, il garde `hatch` (`after_place_node`, `preserve_metadata`). Vérifié en rejouant ponte, lancer (vrai `on_use`, impact forcé) et pose/creusage. En headless, `mobs:add_mob` (éclosion) exige un joueur dans 128 nœuds : remplacer son upvalue `count_mobs` le temps du test.

## 3. Comportement dans un enclos (`sim.sh habitat`)
Monde singlenode, midi figé. Chaque mob a son enclos de 20 × 16 (murs et toit en verre) : bassin de 4 de profondeur, plage en pente, terre herbeuse. Placement selon le type déduit de la définition : **nageur** (fly + eau) au milieu du bassin, **fond** (marche, eau dans `fly_in`, `air_damage` > 0 : homard) au fond, **volant** au-dessus de la terre, **terrestre** et **amphibie** sur la terre, toujours à 3,5 nœuds au moins des murs. `PER_TYPE` (2) individus par mob, observés toutes les 0,25 s pendant `sim_duration` s (60) : morts (nœud et endroit), disparitions, PV perdus par individu, temps hors de l'eau et sorties (nageurs, fond), sorties de l'enclos, distance moyenne. Mobs Redo sans spawn naturel, sans expiration (`lifetimer` neutralisé comme si un joueur était proche).

Échec si un mob meurt. L'IA est aléatoire : comparer plusieurs lancements, ou cibler (`-o sim_mobs=ant,termite -o sim_per_type=6`).
Référence (90 mobs, 180 individus, 60 s) : **0 mort** (03/12/2026, après toutes les corrections) ; 5 à 15 mobs avec −1 à −4 PV (chutes) ; aucune évasion ; `nageurs_hors_eau=0`. `terrestres_mouilles` ≈ 30 à 40 : les grands mammifères (ours, éléphant, loup, zèbre…) traversent l'eau, c'est normal (`water_damage = 0`) ; ant, termite, mosquito ne doivent **jamais** y être.
Oiseaux à `water_damage` > 0 (toucan…) : quelques PV perdus s'ils tombent à l'eau, comme le veut l'amont.
La présence dans l'eau est lue là où Mobs Redo lit `standing_in` (bas de la collisionbox + 0,1) : un arrondi de la position tombait dans le sable pour l'hippocampe (boîte qui part de 0), d'où de faux « hors de l'eau » avant le 03/12/2026. Chaque tracker note aussi la **cause** de chaque PV perdu (`t.causes`, relevé dans `check_for_death`).

Insectes, corrigé le 03/12/2026 : avec `water_damage` > 0 et une collisionbox de 0,2 (trop petite pour la sonde anti-danger de Mobs Redo), ant, termite, locust, mosquito, wasp et dragonfly se noyaient sur les plages. Désormais `water_damage = 0` et `do_custom = animalworld.avoid_water` (init.lua) : demi-tour avant l'eau, montée pour le moustique, retour vers la berge s'ils y tombent. Mesures (8 de chaque, 90 s) : avant 11/24 dans l'eau (365 s cumulées) et 1 mort, après 0/24 sur 2 lancements. Lâchés au milieu d'un étang (scénario ad hoc) : sortis en 13 s en moyenne au lieu de 22.

Animaux aquatiques, corrigé le 03/12/2026 : Mobs Redo garde la vitesse verticale d'un nageur sans l'arrêter à la surface, et ne l'arrête pas au bord de son eau ; avec `stepheight = 1` (béluga, dytique, nymphe), le moteur les hisse sur un rebord ou une plage. Ils sortaient, perdaient `air_damage` PV par seconde, et Mobs Redo ne rend jamais les PV. Désormais `do_custom = animalworld.keep_in_water` (init.lua) sur les 13 (beluga, carp, divingbeetle, goby, lobster, manatee, nymph, olm, seahorse, shark, squid, stingray, trout) et `stepheight = 0` pour les 3 nageurs qui avaient 1 (le homard, qui marche sur le fond, garde 1). Mesures : plage (5 mobs × 6, 90 s) avant 4 morts (3 homards, 1 dytique) et 7 sorties, après 0 et 0 ; aquarium (13 × 4, 5 min) avant 1 dytique mort à chaque lancement (−24 à −25 PV, « environment:air »), après 0 PV perdu.

## 4. Aquariums (`sim.sh aquarium`)
Chaque animal aquatique (nageur et fond) dans deux aquariums côte à côte de `sim_size` × `sim_size` (6), `sim_depth` (4) de profondeur, pleins d'eau, murs de verre, rebord, ouverts au-dessus : A **vide** (sable), B **décoré** (varech `default:sand_with_kelp`, coraux enracinés et blocs de corail de MTG). Mesures : morts, PV perdus **par cause**, temps hors de l'eau. `-o sim_scare=1` imite un joueur devant la vitre (les animaux dont `runaway_from` contient `"player"` le fuient, comme `do_runaway_from`). `EXTRA_WORLDMODS=~/Documents/xocean` pour décorer avec les coraux de xocean (il redéfinit ceux de MTG).
Constat du 03/12/2026 (plainte : « les animaux aquatiques meurent progressivement, même dans un aquarium plein ») : ni les coraux, ni le varech (MTG ou xocean), ni le temps qui passe, ni la fuite devant un joueur ne blessent dans l'eau (0 PV en 5 et 10 min). Seule cause mesurée : sortir de l'eau (« environment:air »), corrigée par `keep_in_water`. Si la plainte persiste en jeu, chercher une différence du serveur (version de Mobs Redo, autre mod, type d'eau ou de verre).
Référence après correction : `morts_vide=0 morts_decore=0`, « causes des PV perdus : aucune ».

## 5. Enclos clôturés et fosse (`sim.sh pen`, `sim.sh climb`)
**pen** : chaque marcheur (terrestre, amphibie, oiseaux qui planent compris) dans un enclos de 8 × 8 en `default:fence_wood` (1 nœud de haut pour les collisions sans `enable_fence_tall`), marche d'1 bloc au milieu, herbe puis mur de verre autour. Mesures : évadés (avec l'historique des 2 dernières secondes : état Mobs Redo, hauteur, vitesse verticale, nœud sous les pieds), temps perché sur une clôture, « bonds » (montée de plus de 1,4 nœud en 0,25 s), individus montés sur la marche. Échec si un animal s'évade.
**climb** : chaque marcheur au fond d'une fosse de 4 × 4 d'1 nœud de profondeur ; échec (`coinces`) si un mob n'en sort jamais. À lancer après toute modification de `stepheight` ou `jump_height` : un animal qui ne grimpe plus un bloc reste coincé dans le moindre trou.

Corrigé le 03/12/2026 (plainte : « les animaux, même clôturés, glitchent ») :
- **stepheight** : l'amont avait 1 à 8 pour la plupart des marcheurs ; le moteur les hissait d'un coup sur les clôtures (1 nœud), murs et arbres. Avant : **43 mobs sur 68 évadés** en 120 s (3 par mob), 43 perchés, 18 avec des bonds. Désormais `stepheight = 0.6` pour les 68 marcheurs (comme les animaux de ferme de tenplus1) ; le homard (dans l'eau) garde 1.
- **jump_height** : les 14 marcheurs qui ne sautaient pas (`jump_height` 0 ou 0,5 : ant, crocodile, hippo, iguana, kobra, monitor, otter, scorpion, seal, spider, spidermale, termite, tortoise, viper) ont `jump_height = 4` (défaut de Mobs Redo) pour grimper un bloc. Mobs Redo ignore `jump = false` et ne saute jamais vers une clôture.
- **collisions entre mobs** : Mobs Redo laisse les objets solides entre eux ; dans un enclos ils se montaient sur le dos puis passaient sur la clôture. `animalworld.respect_fences` (init.lua, `do_custom` des 64 marcheurs, appelé aussi par `avoid_water` et par les `do_custom` de blackgrouse et nandu) met `collide_with_objects = false` une fois par activation (`self.temp`, jamais sauvegardé) : ils se traversent, Mobs Redo les écarte toujours des joueurs.
- **en l'air près d'une clôture** : la même fonction fait faire demi-tour à un animal en l'air face à une clôture, un portillon ou un muret (groupes `fence`, `wall`), ou au-dessus (jusqu'à 4 nœuds plus bas). Demi-tour et pas freinage : Mobs Redo remet la vitesse le long de l'orientation juste après `do_custom`.
Après (68 marcheurs) : 0 à 2 évadés par lancement, surtout des oiseaux qui planent (toucan, roadrunner, robin, parrot : `fall_speed = -1`, leurs sauts les montent à 3-4 nœuds) et parfois le kangourou (`jump_height = 8`). La règle anti-clôture s'applique aussi aux oiseaux qui planent : ne pas la retirer (demande de l'utilisatrice). climb : 204/204 individus sortis, `coinces=0`.

## 5 bis. Volières (`sim.sh aviary`)
Chaque volant (kind « volant ») et chaque oiseau qui plane dans une volière **fermée** de 5 × 5 × 4 (murs et toit en `default:glass`, ou murs en vitres `-o sim_wall=xpanes:pane_flat` posées une à une, toit en verre). Mesures : **dépassement du modèle 3D à travers la paroi** (demi-largeur du modèle mesurée dans les `.b3d` moins la distance du centre au plan de la paroi ; pour une vitre, le plan est au milieu de son nœud), part du temps où il dépasse de plus de 0,1, évadés avec historique.
Constat du 03/12/2026 (plainte : « les oiseaux traversent les volières fermées en verre ») : **aucun** oiseau ne sort physiquement, ni en verre ni en vitres (0/45 sur 2 min). Mais les modèles sont bien plus larges que la boîte de collision (perroquets 1,41 contre 0,3 ; vautour, pygargue 0,9 contre 0,3 ; coucou, cacatoès, toucan, chauve-souris 0,5 à 0,7), et Mobs Redo laisse les volants collés aux parois : le modèle dépassait de 0,1 à 1,1 nœud **90 à 99 % du temps**. Correction : `animalworld.keep_clear` (init.lua, table `animalworld.model_reach`, perroquets plafonnés à 1) fait pivoter vers l'espace libre un volant dont le centre est à moins de la demi-largeur de son modèle d'un nœud solide ; `do_custom` des 6 oiseaux volants, appelée par `avoid_water` (guêpe, libellule) et par `respect_fences` pour les oiseaux qui planent (qui gardent aussi la règle anti-clôture). Pour ces derniers, `keep_clear` **ignore les clôtures et murets** : sinon, dans un enclos, il les relançait sans cesse, ils sautaient davantage et passaient au-dessus (mesuré : toucan 6/6 évadés, 130 à 230 nœuds parcourus ; après : 1 évadé sur 36 oiseaux, 7 à 38 nœuds). Après : 1 à 6 % du temps (verre), 0 à 7 % (vitres) ; perroquets ~35 % mais de 0,4 au plus (plafond). Autres causes possibles en jeu, non simulées : oiseau apprivoisé en mode « suivre » (Mobs Redo le téléporte vers son maître), moitié haute d'une porte de MTG (presque sans collision).

## 5 ter. Animaux dangereux apprivoisables (`sim.sh tame`)
Réglage `animalworld.dangerous_animals` (voir `animalworld-conventions`). Sans option, mode `monster` : vérifie que les 28 dangereux sont des « monster » sans `follow` ni `on_rightclick`, comme l'amont, et qu'aucun autre mob n'est « monster ». Avec `-o animalworld.dangerous_animals=animal` : un individu de chaque espèce, nourri 4 fois par un faux joueur (vraie fonction `on_rightclick`) avec un aliment de son régime qui existe dans le jeu, doit être apprivoisé et appartenir au joueur ; un autre, nourri hors régime (blé pour un carnivore, viande pour un végétarien), ne doit pas l'être.
Référence (03/12/2026) :
- mode `monster` : `dangereux=28 echecs=0` ;
- mode `animal` : `apprivoises=28 refus_hors_regime=27 echecs=0` (l'ours mange de tout, pas de test de refus) ;
- habitat des 28 en mode `animal` : 0 mort, 0 évasion ;
- `load_test` en mode `animal` (`EXTRA_CONF="animalworld.dangerous_animals = animal"`) : `problemes=0`, avec 28 objets de plus, les œufs « apprivoisés » que Mobs Redo réserve aux non-monstres.

Limites : le faux joueur ne teste ni l'attaque des joueurs ni le suivi d'un joueur qui tient la nourriture.

## 6. Conditions de spawn (`sim.sh spawn`)
Mobs Redo ne fait apparaître un mob que près d'un **joueur** : impossible en headless. Le scénario rejoue donc les conditions de `spawn_action` sur le terrain réellement généré (v7, graine 42), région par région (grille `sim_grid` × `sim_grid`, espacement `sim_spacing`, 80 × 80, y −40..120) : nœud de spawn → hauteur → place libre (hauteur de la collisionbox) → voisin requis (cube 3×3×3) → lumière à midi et/ou minuit selon `day_toggle` → biomes. Lumière et `day_toggle` sont lus dans la fermeture de Mobs Redo (`debug.getupvalue`) : `sim.sh` met le mod d'aide dans `secure.trusted_mods` (monde de test uniquement). Le hasard (`chance`, `interval`) et `active_object_count` sont affichés, pas simulés.

Classement : **possible** (biomes donnés), **IMPOSSIBLE** (aucun nœud de spawn ou voisin requis n'existe dans le jeu : certain), **non trouvé** (rien dans les régions explorées, avec l'étape qui élimine tout ; peut venir de l'échantillon : agrandir la grille avant de conclure).
Référence, graine 42 (03/12/2026, après l'ajout de nœuds MTG et ethereal aux 17 mobs impossibles) :
- grille 5 × 400 (1 min) : possibles 63, impossibles 1, non trouvés 26 ;
- grille 7 × 700 (5 min, `-t 600`) : possibles 78, impossibles 1, non trouvés 11 (beaver, beluga, crab, divingbeetle, iguana, leopardseal, polarbear, puffin, roadrunner, seal, snowleopard) ;
- grille 7 × 700 avec ethereal + farming redo : possibles 74, impossibles 0, non trouvés 16 (ant, beaver, beluga, dragonfly, iguana, leopardseal, notoptera, nymph, otter, owl, polarbear, puffin, reindeer, roadrunner, seal, wasp). ethereal remplace tous les biomes de MTG (`clear_registered_biomes`) mais garde la plupart de ses sols.
Impossible dans MTG : panda (bambou d'ethereal seulement). Avant le 03/12/2026, 20 mobs l'étaient (ant, blackgrouse, clamydosaurus, cockatoo, cockroach, giraffe, hermitcrab, ibex, indianrhino, koala, marmot, mosquito, panda, parrot, robin, stingray, viper, wildboar, wolf, zebra) : leurs règles ne citaient que des nœuds de mods absents ou mal écrits. Ajouts (sans rien retirer) : sol du biome dans `nodes`, plantes ou arbres denses de ce biome dans `neighbors` (herbes, herbes sèches, fougères, herbes de jungle, oyats, acacias, bambous d'ethereal…), sols MTG dans les listes de troupeau de `on_spawn` (giraffe, zebra, marmot, ibex : troupeaux de 3 à 4 vérifiés en rejouant l'ABM), feuilles dans `follow` du koala.
Deux simulations `spawn` ne doivent pas tourner en même temps : elles partagent le monde `animalworld_sim_spawn`.
Seal, polarbear, leopardseal, puffin : de la neige et de la glace sont trouvées, mais hors de leur plage de hauteur (−10..10).
Les chiffres dépendent de la graine et de la grille : comparer seulement à configuration égale.

## 7. Scénarios ad hoc (`sim.sh <fichier.lua>`)
Pour reproduire un bug ou mesurer l'effet d'une modification. Écrire le fichier dans le scratchpad (jamais dans le dépôt). Il reçoit la bibliothèque `sim/simlib.lua` et doit finir par `SIM.finish()` :
```lua
local SIM = ...
local P1, P2 = vector.new(-8, -2, -8), vector.new(8, 6, 8)
core.after(1, function()
	SIM.prepare(P1, P2, function()                       -- génère, charge de force, active
		SIM.build(P1, P2, function(x, y, z)                -- VoxelManip
			return y < 0 and "default:dirt" or y == 0 and "default:dirt_with_grass" or "air"
		end)
		local t = SIM.spawn("animalworld:wolf", vector.new(0, 1, 0))
		SIM.watch({t}, 20, nil, function()                 -- 0,25 s par pas : dist, minhp, dead, gone
			SIM.log("distance %.1f, PV mini %s", t.dist, t.minhp)
			SIM.check(not t.dead, "le loup est mort %s", t.dead or "")
			SIM.finish("bilan : …")
		end)
	end)
end)
```
API complète en tête de `sim/simlib.lua` (`SIM.mobs(filtre)` donne `{name, short, kind, def}` pour chaque mob). Options du scénario : `-o sim_X=valeur` → `SIM.setting("X", défaut)`. Autres réglages : `-o clé=valeur` (ex. `-o mobs_spawn=true`). Le monde reste dans `$TMPDIR/animalworld_sim_<nom>` jusqu'au lancement suivant.
Limites à dire quand elles comptent : pas de joueur (pas de spawn naturel, pas d'attaque de joueur, pas d'apprivoisement réel), pas de rendu (animations, textures et sons seulement vérifiés à l'enregistrement), temps réel (tolérances larges), Minetest Game seulement.

## 8. En jeu (`dev_world.sh`, puis l'utilisatrice joue)
Lie le mod dans `<données>/mods/animalworld` (code lu en direct) et crée le monde créatif `animalworld_dev` avec Mobs Redo dans `worldmods/`. `--new` le recrée (nécessaire après une modification de `tundravegetation.lua` : les chunks générés ne changent plus). `--launch` ouvre une fenêtre Luanti : seulement à la demande. Aucun autre monde n'est touché. Après la session : `grep -n "ERROR\|animalworld" ~/Library/Application\ Support/minetest/debug.txt | tail -50`.
Checklist type : `/grantme all`, œufs dans l'inventaire créatif ; faire apparaître les mobs modifiés à terre et dans l'eau ; nourrir et apprivoiser (`follow`), capturer au lasso ou au filet, drops à la mort, sons, animations (marche, nage, mort) ; trophées et nourriture dans le guide de craft ; arbustes de toundra.

## Lire une erreur
`Runtime error from mod 'x'` donne le mod, la pile `stack traceback` donne `fichier:ligne` : remonter au premier fichier d'animalworld. Une erreur dans `on_rightclick`, `do_custom`, `on_spawn` ou une flèche n'apparaît qu'à l'exécution : la reproduire avec `sim.sh` (scénario ad hoc), sinon en jeu.

## Compte rendu
Dire exactement ce qui a tourné (lint ? chargement ? habitat ? spawn ? ad hoc ? en jeu ?), en recopiant les vraies sorties et les bilans comparés aux références ci-dessus, et ce qui reste à tester en jeu.
