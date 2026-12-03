# animalworld

Mod Luanti de 90 animaux sauvages sur Mobs Redo. La racine du dépôt **est** le mod (installée telle quelle dans `mods/animalworld`) : tout l'outillage Claude reste dans `.claude/`, jamais de fichier de test ou de doc ajouté à la racine.

- Conventions, structure, amont Codeberg : skill `animalworld-conventions`.
- Tests et simulations dans le vrai moteur Luanti 5.18 headless : skill `luanti-test-debug`. Résumé :

| | |
|---|---|
| Lint | `.claude/skills/luanti-test-debug/scripts/lint.sh` |
| Chargement + contenu + règles de spawn | `.claude/skills/luanti-test-debug/scripts/load_test.sh` |
| Comportement de chaque mob (enclos) | `.claude/skills/luanti-test-debug/scripts/sim.sh habitat [-o sim_mobs=wolf,fox]` |
| Animaux aquatiques en aquarium | `.claude/skills/luanti-test-debug/scripts/sim.sh aquarium [-o sim_scare=1]` |
| Enclos clôturés / fosse d'1 bloc | `.claude/skills/luanti-test-debug/scripts/sim.sh pen` · `sim.sh climb` |
| Volières fermées (oiseaux) | `.claude/skills/luanti-test-debug/scripts/sim.sh aviary [-o sim_wall=xpanes:pane_flat]` |
| Animaux dangereux : type monster / animal, apprivoisement | `.claude/skills/luanti-test-debug/scripts/sim.sh tame [-o animalworld.dangerous_animals=animal]` |
| Où chaque mob peut apparaître (monde v7) | `.claude/skills/luanti-test-debug/scripts/sim.sh spawn` |
| Scénario ad hoc (fichier dans le scratchpad) | `.claude/skills/luanti-test-debug/scripts/sim.sh /chemin/scenario.lua` |
| Monde de dev pour jouer | `.claude/skills/luanti-test-debug/scripts/dev_world.sh [--new] [--launch]` |

- Agents : `luanti-reviewer` (relecture en lecture seule), `luanti-tester` (lance les tests, diagnostique, ne corrige pas), `luanti-simulator` (applique une modification et mesure avant/après, de préférence dans un worktree).
- Seule dépendance chargée par les tests : Mobs Redo (`~/Documents/Awards/.audit_src/mobs`, lecture seule). Ne rien installer ni télécharger sans accord.
- Après une modification : lint + load_test au minimum, et le scénario de simulation qui couvre ce qui a changé. Comparer aux références du skill, ne jamais annoncer un test qui n'a pas tourné.
