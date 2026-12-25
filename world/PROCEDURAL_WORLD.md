# Procedural world streaming

`procedural_world.gd` keeps a square of terrain chunks around the player. It generates a new chunk when the player crosses a chunk edge and frees chunks outside the render radius. Each chunk uses a deterministic seed derived from its coordinates, so revisiting the same location recreates the same terrain and foliage.

- `world_seed` controls the generated world.
- `chunk_size` controls chunk width in world units.
- `render_radius` controls how many chunks are kept in each direction.
- `terrain_segments` controls terrain mesh detail and collision resolution.

The authored starting regions remain in the center. Generated terrain blends from their flat ground into seeded hills; generated trees and ground cover fill the wilderness beyond the authored map. Vegetation uses MultiMesh instances to avoid creating a separate Actor for every plant.

This is an effectively endless prototype. It does not yet generate roads, settlements, loot, enemies, or a persistent discovered-world map. Increase `render_radius` only after profiling the target hardware because each loaded chunk has terrain collision and foliage instances.
