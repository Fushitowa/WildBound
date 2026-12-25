# WILDBOUND world files

- `scenes/` contains the playable world scene.
- `scripts/` contains the seven-region world builder, survivor controller, top-down camera, seeded wilderness chunk streamer, and survival component.
- `scripts/survival/survival_component.gd` owns health, hunger, thirst, stamina, configurable tuning values, and death state. The world HUD listens to its signals.
- `tests/survival/survival_smoke_test.tscn` runs a headless regression check for stat limits, damage/healing, starvation/dehydration, stamina, and death reset.
- `tests/stability/world_stability_test.tscn` exercises scene wiring, visible HUD attachment, chunk streaming/cleanup, death/fall respawn, and camera zoom.
- `docs/PROCEDURAL_WORLD.md` explains chunk generation and the remaining world systems.

The playable map starts on a road at the edge of an abandoned town. The authored town, forest, rural, industrial, research, military, and exclusion-zone regions are enlarged 2.5 times. Seeded wilderness streams beyond the authored map. A visible modular male survivor uses WASD or arrow keys, sprints with Shift, rotates the camera with Q/E, zooms with the mouse wheel, and respawns with R. The default camera framing is close enough to read the survivor immediately while still showing the surrounding road. The survivor currently has procedural clothing and equipment meshes without skeletal animations. Health, hunger, and thirst are shown in the live HUD; hunger and thirst drain over time, zero needs damage health, and sprinting consumes regenerating stamina. Death opens a respawn interface. Pressing R while alive or falling below the world retains the existing ordinary respawn behavior; death respawn restores all four stats.

Run the focused checks from a terminal with `godot --headless --path . res://world/tests/survival/survival_smoke_test.tscn` and `godot --headless --path . res://world/tests/stability/world_stability_test.tscn`.
