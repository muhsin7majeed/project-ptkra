# Working on PTKR

PTKR is a Godot 4.7.2 / GDScript taxi game for Android and desktop. Use the Compatibility renderer and keep the game playable offline. Read the [direction and open requests](docs/direction.md), the [roadmap and V1 acceptance criteria](docs/roadmap.md) and [Alappuzha world guide](docs/alappuzha-world.md) before changing scope, art, or the map.

The [README](README.md) covers how to run the career, free drive, and checks. `tools/run_checks.sh` runs them all. Keep `config/name` in `project.godot`: Godot finds players' saves by it. Use a focused regression test for changes to driving, fare payment, or saves, and say which keyboard, gamepad, and rendering checks were actually run.

For scenery and world building, reuse existing 3D assets first. Check the project and local asset library, then look online for suitable models with clear redistribution rights. Adapt those assets to the route. Use sourced models from any tropical setting. Ask the owner before modelling anything in code, except terrain, roads and water that must follow the map.

Keep map provenance and asset attribution with the files they cover, and list every source in `CREDITS.md`. `tests/credits.gd` checks both. `.scratch/` holds local comparisons, research and plans. Do not commit third-party street imagery, temporary research media, or assets that are licensed for game use but not public source redistribution. Base roads, rivers and coastline on the mapped data. The loop is the playable area; main roads continue past it behind road blocks. Preserve the original road data and keep deliberate design changes distinct from facts about real roads.
