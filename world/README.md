# WILDBOUND world files

- `scenes/` contains the playable world scene.
- `scripts/` contains the seven-region world builder, the authored abandoned-city builder, survivor controller, top-down camera, seeded wilderness chunk streamer, and survival component.
- `scripts/survival/survival_component.gd` owns health, hunger, thirst, stamina, configurable tuning values, and death state. The world HUD listens to its signals.
- `tests/survival/survival_smoke_test.tscn` runs a headless regression check for stat limits, damage/healing, starvation/dehydration, stamina, and death reset.
- `tests/stability/world_stability_test.tscn` exercises scene wiring, visible HUD attachment, chunk streaming/cleanup, death/fall respawn, and camera zoom.
- `docs/PROCEDURAL_WORLD.md` explains chunk generation and the remaining world systems.

The authored map keeps its seven regions and adds a connected abandoned city core across the town-to-industry transition. The city has downtown towers, homes and a school, storefronts and a bus depot, a hospital campus, industrial warehouses, public services, parking, abandoned traffic, sidewalks, and overgrown structures. Building shells, garages, major vehicles, containers, and tanks have collision. Facade windows, ivy, and urban tree canopies use MultiMesh batches. City shells are exterior-only; no building interior is currently explorable. The authored map is enlarged 2.5 times, and seeded wilderness streams beyond it. A visible modular male survivor uses WASD or arrow keys, sprints with Shift, rotates the camera with Q/E, zooms with the mouse wheel, and respawns with R. The survivor currently has procedural clothing and equipment meshes without skeletal animations. Health, hunger, and thirst are shown in the live HUD; hunger and thirst drain over time, zero needs damage health, and sprinting consumes regenerating stamina. Death opens a respawn interface. Pressing R while alive or falling below the world retains the existing ordinary respawn behavior; death respawn restores all four stats.

Run the focused checks from a terminal with `godot --headless --path . res://world/tests/survival/survival_smoke_test.tscn` and `godot --headless --path . res://world/tests/stability/world_stability_test.tscn`.
