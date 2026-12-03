---
name: animalworld-conventions
description: Conventions et structure du mod Luanti animalworld (90 animaux sauvages sur Mobs Redo) - arborescence, namespace global, modèle d'un fichier de mob, règles de spawn, spawn personnalisé, trophées et nourriture, dépendances optionnelles, traductions, suivi de l'amont Codeberg. À charger avant de modifier, relire, tester ou simuler le mod.
user-invocable: false
---

# Conventions d'animalworld

Mod **`animalworld`** (« Wilhelmines Animal World ») pour Luanti, jeu cible **Minetest Game** (VoxeLibre en partie prévu). 90 animaux sauvages construits sur **Mobs Redo** (seule dépendance obligatoire). Auteur d'origine Skandarella (licence MIT, `LICENSE.txt`), version de référence : le fork de tenplus1 sur Codeberg, suivi par amelaye.

## La racine EST le mod
Le dossier racine s'installe tel quel dans `mods/animalworld`. À la racine : uniquement des fichiers du mod. **Jamais** de `tests/`, de `CLAUDE.md`, de mod annexe ni de mod de test : tout l'outillage Claude vit dans `.claude/` (ignoré par Luanti).

## Amont et dépôts
- `origin` = GitHub amelaye/animalworld ; `codeberg` = https://codeberg.org/tenplus1/animalworld (amont actif).
- Mise à jour : `git fetch codeberg && git merge codeberg/main` (fast-forward tant qu'on n'a pas de commit propre), puis `lint.sh` et `load_test.sh`, et mettre à jour les références de `luanti-test-debug` si les chiffres changent.
- Garder les corrections petites et localisées (un mob = un fichier) pour qu'elles restent faciles à proposer en amont ou à fusionner. Ne pas reformater du code qu'on ne modifie pas (espaces en fin de ligne, indentation) : ça noie les diffs.

## Arborescence
```
mod.conf              depends = mobs · optional_depends = default, mcl_core, mcl_sounds, bucket, ethereal, xocean,
                      farming, fishing, hunger_ng, livingcaves
init.lua              globale `animalworld` (sounds, multiply_texture), détection de spawn.lua, dofile de chaque mob,
                      puis tundravegetation, trophies, hunger (si hunger_ng), concretecrafting (si default), spawn.lua
<animal>.lua ×88      un fichier par animal (spider.lua + spidermale.lua, parrot.lua + parrotflying.lua…)
trophies.lua          trophées, coussins, tapis… (3 000 lignes ; désactivable : animalworld.trophies = false)
tundravegetation.lua  arbustes de toundra + décorations (désactivable : animalworld.tundravegetation = false)
hunger.lua            valeurs de satiété hunger_ng
concretecrafting.lua  murs, escaliers, dalles en béton de termite (appelle walls.register et stairs.*)
settingtypes.txt      animalworld.trophies, animalworld.tundravegetation, animalworld.dangerous_animals (monster | animal)
models/ (Nom.b3d)  textures/ (textureX.png = mob, aX.png = œuf/objet)  sounds/ (animalworld_X.ogg, mono)
schematics/           animalworld_beavernest.mts (posé par le castor)
locale/               animalworld.de.tr, .fr.tr, .ru.tr (pas de template.txt)
```

## Modèle d'un fichier de mob
```lua
local S = minetest.get_translator("animalworld")
mobs:register_mob("animalworld:seal", { type = "animal" | "monster", ... ,
	textures = animalworld.multiply_texture("textureseal.png", 6),  -- 6 = nombre de meshes du .b3d
	sounds = {random = "animalworld_seal", ...}, drops = {...}, fly_in = {...}, follow = {...},
	on_rightclick = function(self, clicker) mobs:feed_tame(...) ... end })
if not mobs.custom_spawn_animalworld then
	mobs:spawn({name = "animalworld:seal", nodes = {...}, neighbors = {...}, min_light, interval, chance,
		active_object_count, min_height, max_height, day_toggle, on_spawn = ...})
end
mobs:register_egg("animalworld:seal", S("Seal"), "aseal.png")
```
- Les listes `nodes`, `neighbors`, `follow`, `runaway_from` citent volontairement des objets de mods absents (naturalbiomes, livingdesert, livingfloatlands, marinaramobs, mcl_*…) : Mobs Redo ignore les noms inconnus. Mais un mob dont **aucun** nœud de spawn ou voisin n'existe dans Minetest Game n'y apparaît **jamais** (aujourd'hui seulement le panda, faute de bambou ; avec ethereal, les 90 peuvent apparaître : voir `luanti-test-debug`). Pour qu'un mob apparaisse dans MTG, ajouter au moins un nœud `default:*` à `nodes` **et** à `neighbors`. Un nom faux d'un mod chargé (faute de frappe, `default:river_water` au lieu de `default:river_water_source`) est ignoré tout aussi silencieusement : vérifier les noms dans le moteur (scénario qui compare chaque `"mod:objet"` cité à `core.registered_items`).
- Fourmi : la règle de spawn a pour nœud la fourmilière (`animalworld:anthill`, voisin `air`, toutes hauteurs) : des fourmis sortent de toute fourmilière, générée (litière de conifères, podzol) ou posée par un joueur. Creuser une fourmilière donne des œufs de fourmi, pas la fourmilière, et il n'y a pas de recette.
- **Animaux dangereux** (les 28 qui sont « monster » dans l'amont : ant, bear, beaver, crocodile, divingbeetle, elephant, hippo, hyena, kobra, leopardseal, monitor, mosquito, owl, panda, polarbear, scorpion, shark, snowleopard, spider, spidermale, stellerseagle, stingray, termite, tiger, viper, volverine, wasp, wolf). Le réglage `animalworld.dangerous_animals` choisit leur type :
  - `monster` (défaut), comme l'amont depuis 50f60dc : ni nourriture, ni apprivoisement, ni lasso, ni `follow` ;
  - `animal` : ils s'apprivoisent comme les autres animaux, nourris 4 fois (sans reproduction), puis protection et capture au filet ou au lasso (25 %).
  Dans leur fichier : `type = animalworld.dangerous_type`, `follow = animalworld.diet("meat", …)` et `on_rightclick = animalworld.tame` (init.lua). En mode `monster`, `diet` et `tame` valent nil : le mob est identique à celui de l'amont.
  Régimes (listes dans init.lua) : `plants` (nourriture de farming, équivalents mcl_farming), `meat` (viandes crues de Mobs Redo, mobs_animal, animalworld, mcl), `fish` (`group:food_fish_raw` pour tous les poissons d'ethereal, poisson, mollusque et baleine d'animalworld, xocean, mcl).
  Répartition : végétariens elephant, hippo, panda, beaver, termite, ant, wasp ; carnivores wolf, tiger, snowleopard, hyena, volverine, monitor, kobra, viper, scorpion, spider, spidermale, owl, mosquito ; viande + poisson crocodile, polarbear, leopardseal, shark ; poisson stellerseagle, stingray, divingbeetle ; les trois bear.
  Un nouveau mob dangereux suit le même modèle. Vérifier avec `sim.sh tame`, dans les deux modes.
  Ce que change le type « animal » dans Mobs Redo :
  - restent avec `only_peaceful_mobs` ;
  - sauvegardés quand la zone se décharge (plus de `remove_far_mobs`) ;
  - apparaissent aussi en zone protégée ;
  - œufs apprivoisés ;
  - les autres prédateurs à `attack_animals` les attaquent ;
  - sauvages et non passifs, ils **attaquent toujours les joueurs**, comme le renard ou le sanglier ; apprivoisés, seulement si on les frappe.
- Types de déplacement (Mobs Redo) : `fly = true` + eau dans `fly_in` = nageur (avec `air_damage` : meurt hors de l'eau) ; `fly = true` + `"air"` = volant ; sans `fly`, eau dans `fly_in` = amphibie (ou marcheur du fond si `air_damage` > 0, comme le homard).
- Champs en double dans une même table (`stepheight`, `runaway`…) : la **dernière** valeur gagne. luacheck les signale (W314) ; en corriger un, c'est garder la valeur effective, sauf si l'intention était clairement l'autre.
- **Oiseaux** : les volants (`fly = true`) et les oiseaux qui planent (`fall_speed = -1` : blackbird, blackgrouse, parrot, roadrunner, robin, toucan). Les oiseaux qui planent gardent la règle anti-clôture de `respect_fences` (ne pas la retirer) ; `keep_clear` ignore pour eux clôtures et murets. Leur modèle 3D est bien plus large que leur boîte de collision : `animalworld.keep_clear` (init.lua) les tient à distance des parois selon `animalworld.model_reach` (demi-largeur du modèle). Un nouvel oiseau ou un modèle changé : mesurer le `.b3d` et compléter la table ; vérifier avec `sim.sh aviary`.
- Marcheurs (sans `fly`) : `stepheight = 0.6` au plus (au-delà, le moteur les hisse sur les clôtures d'1 nœud et ils s'échappent des enclos), `jump_height` ≥ 3 pour qu'ils grimpent un bloc en sautant (Mobs Redo ignore `jump = false` ; 0 = ne saute jamais), et `do_custom = animalworld.respect_fences` (init.lua : se traversent entre eux, demi-tour en l'air devant une clôture ; pour les oiseaux qui planent, elle appelle aussi `keep_clear`). S'il a déjà un `do_custom`, y appeler `animalworld.respect_fences(self)`. Vérifier avec `sim.sh pen` et `sim.sh climb`.
- Animaux aquatiques (nageurs et homard) : `do_custom = animalworld.keep_in_water` (init.lua) pour ne pas percer la surface ni quitter l'eau, et `stepheight = 0` pour les nageurs (sinon le moteur les hisse sur un rebord d'aquarium ou une plage). Un nouvel animal aquatique doit avoir les deux ; s'il a déjà un `do_custom`, y appeler `animalworld.keep_in_water(self, dtime)`.
- Insectes terrestres ou volants qui doivent rester au sec : `water_damage = 0` + `do_custom = animalworld.avoid_water` (défini dans init.lua, utilisé par ant, termite, locust, mosquito, wasp, dragonfly). Un mob qui a déjà un `do_custom` doit appeler `animalworld.avoid_water(self, dtime)` depuis le sien.
- `on_spawn` qui fait apparaître un troupeau : utiliser `mobs:add_mob(pos, {name = …, child = …})`, et des noms de nœuds exacts (`"default:ice"`, pas `"default_ice"`).

## Règles
- **Fins de ligne** : presque tous les fichiers de mobs sont en **CRLF** (Windows), `init.lua` est en LF. Garder le format du fichier : un remplacement avec `sed`/`perl` qui avale `\r` ou ajoute `\n` mélange les deux et pollue les diffs. Contrôle : `grep -c $'\r$' f.lua` doit valoir le nombre de lignes (CRLF) ou 0 (LF).
- **Une seule globale écrite** : `animalworld`. Exception : `mobs.custom_spawn_animalworld` (vrai si `spawn.lua` existe). Le code utilise `minetest.*` ; garder le style du fichier (`core.*` accepté dans du code neuf).
- Noms : `animalworld:<objet>`. Chaînes joueur dans `S()` (`S"…"` ou `S("…")`), présentes dans les 3 `.tr`.
- Sons : Ogg Vorbis **mono** (sinon pas de spatialisation), `animalworld_<nom>.ogg`.
- Dépendances optionnelles : tout objet ou fonction d'un autre mod derrière `minetest.get_modpath("x")` (ou une recette qui l'utilise). Objets de Minetest Game utilisés sans être déclarés aujourd'hui : `dye`, `wool`, `walls`, `stairs` (via concretecrafting, chargé si `default`) : installés sur le serveur, ne pas les déclarer ni les « corriger ».
- **Spawn personnalisé** : si `spawn.lua` existe à la racine, tous les `mobs:spawn` par défaut sont sautés et `spawn.lua` est exécuté à la fin. Ne pas versionner de `spawn.lua` (c'est un réglage de serveur).
- Compatibilité : Luanti ≥ 5.0 (`mod.conf`), Mobs Redo récent (tenplus1). Le serveur de production d'amelaye (Minerland) tourne en Luanti 5.15.1 : un comportement vu seulement en 5.18 n'y est pas garanti.

## Tests
Voir le skill `luanti-test-debug` (lint, chargement, simulation d'habitat, simulation de spawn, scénarios ad hoc, monde de dev).
