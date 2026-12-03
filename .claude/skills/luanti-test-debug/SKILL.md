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

Référence (Minetest Game + Mobs Redo) : `objets=336 noeuds=130 recettes=317 decorations=5 mobs=90 projectiles=4 spawnables=70 problemes=0 remarques=19`. Tout `PROBLÈME` est une régression.
Corrigés le 03/12/2026 (amont 5a037b8 : 7 problèmes) : faute de frappe `elephantrophy` (trophies.lua), `dye:darkgreen` → `dye:dark_green` (termite.lua), recette des escargots seulement si `farming:garlic_clove` existe (snail.lua : farming redo ; d'où recettes=317 avec le farming de MTG), sons de l'orang-outan (jamais livrés : sons du singe avec `pitch` 0,6 à 0,7).
Remarques connues, **à ne pas corriger** : `dye`, `wool`, `stairs`, `walls` utilisés sans être déclarés (installés sur le serveur) ; koala et orangutan sans aliment existant ; 20 mobs sans spawn possible (voir § 4).

## 3. Comportement dans un enclos (`sim.sh habitat`)
Monde singlenode, midi figé. Chaque mob a son enclos de 20 × 16 (murs et toit en verre) : bassin de 4 de profondeur, plage en pente, terre herbeuse. Placement selon le type déduit de la définition : **nageur** (fly + eau) au milieu du bassin, **fond** (marche, eau dans `fly_in`, `air_damage` > 0 : homard) au fond, **volant** au-dessus de la terre, **terrestre** et **amphibie** sur la terre, toujours à 3,5 nœuds au moins des murs. `PER_TYPE` (2) individus par mob, observés toutes les 0,25 s pendant `sim_duration` s (60) : morts (nœud et endroit), disparitions, PV perdus par individu, temps hors de l'eau et sorties (nageurs, fond), sorties de l'enclos, distance moyenne. Mobs Redo sans spawn naturel, sans expiration (`lifetimer` neutralisé comme si un joueur était proche).

Échec si un mob meurt. L'IA est aléatoire : comparer plusieurs lancements, ou cibler (`-o sim_mobs=ant,termite -o sim_per_type=6`).
Référence (90 mobs, 180 individus, 60 s) : 0 mort attendu ; 10 à 15 mobs avec −1 à −4 PV (chutes) ; aucun nageur hors de l'eau, aucune évasion. Corrigé le 03/12/2026 : ant, termite et mosquito (`water_damage = 1`, collisionbox de 0,2 trop petite pour que la sonde anti-danger de Mobs Redo les arrête) se noyaient sur les plages (1 à 3 morts par lancement) ; désormais `water_damage = 0`, ils flottent et ressortent (0 mort sur 2 × 24 individus × 90 s).
Artefact corrigé dans le scénario, à ne pas reprendre pour un défaut du mod : un mob de 2 nœuds de large (éléphant, girafe) posé contre un mur y est poussé ou y étouffe.

## 4. Conditions de spawn (`sim.sh spawn`)
Mobs Redo ne fait apparaître un mob que près d'un **joueur** : impossible en headless. Le scénario rejoue donc les conditions de `spawn_action` sur le terrain réellement généré (v7, graine 42), région par région (grille `sim_grid` × `sim_grid`, espacement `sim_spacing`, 80 × 80, y −40..120) : nœud de spawn → hauteur → place libre (hauteur de la collisionbox) → voisin requis (cube 3×3×3) → lumière à midi et/ou minuit selon `day_toggle` → biomes. Lumière et `day_toggle` sont lus dans la fermeture de Mobs Redo (`debug.getupvalue`) : `sim.sh` met le mod d'aide dans `secure.trusted_mods` (monde de test uniquement). Le hasard (`chance`, `interval`) et `active_object_count` sont affichés, pas simulés.

Classement : **possible** (biomes donnés), **IMPOSSIBLE** (aucun nœud de spawn ou voisin requis n'existe dans le jeu : certain), **non trouvé** (rien dans les régions explorées, avec l'étape qui élimine tout ; peut venir de l'échantillon : agrandir la grille avant de conclure).
Référence, graine 42 :
- grille 5 × 400 (1 min) : possibles 47, impossibles 20, non trouvés 23 ;
- grille 7 × 700 (5 min) : possibles 59, impossibles 20, non trouvés 11 (beaver, beluga, crab, divingbeetle, iguana, leopardseal, polarbear, puffin, roadrunner, seal, snowleopard).
Impossibles (les mêmes 20 que `load_test.sh`) : ant, blackgrouse, clamydosaurus, cockatoo, cockroach, giraffe, hermitcrab, ibex, indianrhino, koala, marmot, mosquito, panda, parrot, robin, stingray, viper, wildboar, wolf, zebra. Leurs règles ne citent que des nœuds de mods absents (naturalbiomes, livingdesert, mcl_*…).
Seal, polarbear, leopardseal, puffin : de la neige et de la glace sont trouvées, mais hors de leur plage de hauteur (−10..10).
Les chiffres dépendent de la graine et de la grille : comparer seulement à configuration égale.

## 5. Scénarios ad hoc (`sim.sh <fichier.lua>`)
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

## 6. En jeu (`dev_world.sh`, puis l'utilisatrice joue)
Lie le mod dans `<données>/mods/animalworld` (code lu en direct) et crée le monde créatif `animalworld_dev` avec Mobs Redo dans `worldmods/`. `--new` le recrée (nécessaire après une modification de `tundravegetation.lua` : les chunks générés ne changent plus). `--launch` ouvre une fenêtre Luanti : seulement à la demande. Aucun autre monde n'est touché. Après la session : `grep -n "ERROR\|animalworld" ~/Library/Application\ Support/minetest/debug.txt | tail -50`.
Checklist type : `/grantme all`, œufs dans l'inventaire créatif ; faire apparaître les mobs modifiés à terre et dans l'eau ; nourrir et apprivoiser (`follow`), capturer au lasso ou au filet, drops à la mort, sons, animations (marche, nage, mort) ; trophées et nourriture dans le guide de craft ; arbustes de toundra.

## Lire une erreur
`Runtime error from mod 'x'` donne le mod, la pile `stack traceback` donne `fichier:ligne` : remonter au premier fichier d'animalworld. Une erreur dans `on_rightclick`, `do_custom`, `on_spawn` ou une flèche n'apparaît qu'à l'exécution : la reproduire avec `sim.sh` (scénario ad hoc), sinon en jeu.

## Compte rendu
Dire exactement ce qui a tourné (lint ? chargement ? habitat ? spawn ? ad hoc ? en jeu ?), en recopiant les vraies sorties et les bilans comparés aux références ci-dessus, et ce qui reste à tester en jeu.
