# Procedural world streaming

`procedural_world.gd` keeps a square of terrain chunks around the player. It generates a new chunk when the player crosses a chunk edge and frees chunks outside the render radius. Each chunk uses a deterministic seed derived from its coordinates, so revisiting the same location recreates the same terrain and foliage.

- `world_seed` controls the generated world.
- `chunk_size` controls chunk width in world units.
- `render_radius` controls how many chunks are kept in each direction.
- `terrain_segments` controls terrain mesh detail and collision resolution.

The authored seven-region map remains in the center. Its continuous central ground footprint is 4680 by 4680 global world units after the existing 2.5 world transform. `procedural_world.gd` omits any chunk tile that touches that footprint, so streamed terrain, trees, grass, shrubs, and collision do not overlap authored areas. The footprint edges align to the configured 780-unit chunk grid. The authored city has a connected street grid, a county-to-research connector, and downtown, residential, commercial, hospital, industrial, and civic landmarks, including a civic green space. Buildings and major obstacles have collision; windows, facade ivy, and urban canopies are batched with MultiMesh. The city uses reusable building/road/prop helpers and is intentionally exterior-only until interior scenes are authored. Generated terrain is deterministic and flat with contiguous collision tiles. Flat collision tiles keep the player stable at chunk boundaries. Wilderness vegetation uses MultiMesh instances to avoid creating a separate node for every plant.

The survivor controller uses project Input Map actions and retains the existing camera-relative velocity and stamina component. It provides coyote time and jump buffering. The current procedural mesh uses pose-based limb motion driven by controller states; replace the visual root with a rigged scene to use skeletal clips.

This is an effectively endless prototype. It does not yet generate roads, settlements, loot, enemies, or a persistent discovered-world map. Increase `render_radius` only after profiling the target hardware because each loaded chunk has terrain collision and foliage instances.

