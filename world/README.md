# WILDBOUND world files

- `scenes/` contains the playable world scene.
- `scripts/` contains the seven-region world builder, abandoned-city builder, survivor controller, third-person camera, streamed wilderness, survival component, and drivable pickup controller.
- `scripts/survival/survival_component.gd` owns health, hunger, thirst, stamina, tuning values, and death state.
- `scripts/driveable_pickup.gd` applies throttle, steering, engine braking, and service braking to the residential sample VehicleBody3D.
- `tests/survival/survival_smoke_test.tscn` checks stat limits, damage/healing, need drain, stamina, and death reset.
- `tests/stability/world_stability_test.tscn` checks world wiring, collisions, interiors, roof visibility, vehicle controls, streaming, movement, respawn, and camera behavior.
- `docs/PROCEDURAL_WORLD.md` explains chunk behavior and remaining world systems.

The authored map contains seven connected regions and a procedural abandoned city. Solid collision covers the player, roads, sidewalks, buildings, residential fences, tanks, containers, and vehicles. Three detached homes, the County Supermarket, and the Hospital Outpatient Wing have walk-through interiors. House rooms include living, dining, kitchen, bedroom, and bathroom furnishings; the market has aisles and a checkout; the clinic has beds and a reception desk. Interior props have collision, and roofs hide while the survivor is inside.

The residential sample pickup is a drivable `VehicleBody3D` with four `VehicleWheel3D` suspension wheels and interior cabin details. Press **F** nearby to enter or exit, use **WASD or arrows** to drive and steer, and press **Space** to brake. Other abandoned cars remain static scenery; damage, fuel, persistence, and a driving camera are not implemented. Loose rubble and some decorative props remain visual-only.

The world keeps its deliberate 2.5 scale and continuous authored ground. Seeded wilderness chunks stream outside that footprint. The survivor uses the independent elevated third-person camera, WASD/arrows, Shift sprint, Space jump, Q/E camera orbit, mouse-wheel zoom, F vehicle enter/exit, and R respawn. Walk and sprint speeds are 20.0 and 35.0 world units per second, jump launches at 25.0 units per second, and downward speed is capped at 40.0 units per second with faster descent gravity. The character and environment remain procedural blockout art rather than final realistic assets.

Run focused checks with:

```powershell
godot --headless --path . res://world/tests/survival/survival_smoke_test.tscn
godot --headless --path . res://world/tests/stability/world_stability_test.tscn
```
