# WILDBOUND — Project Context for AI Handoff

## Purpose of this document

Use this file to understand the current project before suggesting or making changes. Inspect the relevant source and run the project before assuming this description is still current.

## Project identity

- **Name:** WILDBOUND
- **Genre:** 3D open-world hardcore survival in a post-apocalyptic setting, with an elevated third-person follow camera.
- **Setting:** A chemical catastrophe devastated settlements and wildlife. Nature is reclaiming the abandoned world; contaminated areas and mutated creatures are planned.
- **Visual direction:** 3D survival spaces framed from an elevated third-person follow camera, with overgrown vegetation, ruined infrastructure, fog, and environmental storytelling. The current art is procedural blockout geometry, not final realistic art.
- **Current runnable engine:** Godot 4.5.1, using GDScript and Godot's Mobile renderer configuration.
- **Original engine direction:** The project began with an Unreal Engine 5 C++ request. A separate `Unreal/Wildbound/` scaffold and architecture notes may still exist, but the playable project and current feature work are in the Godot project at the repository root. Do not assume the Unreal scaffold is the active game or silently migrate engines.

## Current playable state

The startup scene is `world/scenes/wildbound_world.tscn`. Its script builds a procedural, stylized regional map with seven authored areas:

1. Abandoned town
2. Dense forest
3. Rural countryside
4. Industrial wasteland
5. Military facility
6. Research facility
7. Chemical exclusion zone

The authored map contains connected road ribbons, a river and crossings, simple buildings, limited building collision, wrecked vehicles, rubble, barrels, trees, grass, fog, and a late-afternoon directional light. The authored map is scaled up by 2.5 in the world builder. This is a large blockout, not a measured real-world map.

A male survivor is generated from modular procedural meshes with layered clothing, field vest, utility belt, backpack, gloves, and boots. The face now has visible eyes, brows, nose, mouth, shaped hair cap, and jaw stubble. Each arm has separate shoulder, upper-arm, forearm, elbow, wrist, and glove details attached to upper-arm, lower-arm, and hand bones; lower-arm poses add a slight elbow bend while idle and moving. A `Skeleton3D` provides a humanoid bone hierarchy and smoothed procedural poses. This is still a procedural prototype rig, not a production skinned character: the geometry has no skin weights, authored animation clips, facial animation, or imported character textures. A real rigged model is still needed for natural joint deformation and high-fidelity face detail. The player also has a capsule collider, gravity, camera-relative movement, turning, stamina-based sprinting, jumping, and R-key respawn. A dedicated survival component owns health, hunger, thirst, stamina, configurable drain/damage/regen rates, and death state. The HUD's four survival bars update from component signals and show current values; the hotbar remains a visual mockup without inventory gameplay.

The survivor's controls are configured in Godot's Input Map: WASD/arrows, Shift sprint, Space jump, and Q/E camera orbit. Walking and sprint speeds default to 10.0 and 19.0 world units/second. The independent third-person camera follows from behind and above the survivor, smooths follow and zoom, uses a shorter close-range zoom range, and ray-checks solid geometry to pull in around obstructions. Wheel zoom and Q/E orbit remain available. Jumping uses exported gravity-driven velocity, a 1.6x descent-gravity multiplier, coyote time, and input buffering. The prototype uses a procedural Skeleton3D and bone-attached meshes; rest poses are now applied before attachments update, boots attach to foot bones, and their pose counters the leg swing to keep the soles level. Procedural pose states cover idle breathing, walking, sprinting, jump start/ascent/fall, landing, and death. No imported skinned model, AnimationPlayer, or AnimationTree is present yet.

The authored map retains seven regions and includes a connected abandoned city core built by `world/scripts/urban_city_builder.gd`: downtown, residential, commercial, hospital, industrial, and civic districts connect through an urban street grid. A county-to-research connector completes the northern route into the city grid; the civic district includes a small open green block. Building shells, garages, major vehicles, containers, tanks, city roads, sidewalks, residential fences, and abandoned wreck vehicles have collision. The player uses an explicit solid-world collision layer and mask. Windows, ivy, and urban canopies are MultiMesh-batched. Three detached houses, the County Supermarket, and the Hospital Outpatient Wing now have walk-through, collidable interiors. Homes include living, dining, kitchen, bedroom, and bathroom furniture; the store has aisle shelves and checkout fixtures; the clinic has beds and a reception desk. Their roofs hide while the player is inside and return on exit. The residential quality sample still adds its porch, facade accents, yard fence, and trees. Its pickup is now the one drivable vehicle: an arcade-style `VehicleBody3D` with four suspension wheels, collision hull, seats, dashboard, glass, and pickup bed. Press F near it to enter or exit, WASD drives and steers, and Space brakes. Other abandoned vehicles remain static wrecks. Loose rubble and many decorative props remain visual only. All added artwork is procedural, with no external assets or license dependencies.

Seeded wilderness chunks stream around the player. Chunk coordinates determine their seed, nearby chunks are generated, and distant chunks are freed. The central authored area now has a continuous 4680 by 4680 global world-unit ground surface and collision footprint under the deliberate 2.5 scale. The 780-unit stream grid is aligned to this footprint; chunks that touch it are skipped, so streamed terrain, collision, trees, grass, and shrubs cannot overlap authored map content. Foliage outside the authored area uses MultiMesh. The chunks currently use flat terrain and simple collision. Procedural chunks do not add roads, settlements, buildings, enemies, loot, or persistent world changes.

## Controls

- **WASD or arrow keys:** Move relative to the camera
- **Shift:** Sprint
- **Space:** Jump (grounded, with a short input buffer and coyote window)
- **Q / E:** Rotate the camera
- **Mouse wheel:** Zoom
- **F:** Enter or exit the nearby drivable pickup
- **WASD or arrows while driving:** Accelerate, reverse, and steer
- **Space while driving:** Brake
- **R:** Respawn at the authored start point; falling below the world also triggers respawn

## Repository map

```text
project.godot                       Godot project settings and startup scene
world/
  README.md                         Short map and controls summary
  scenes/wildbound_world.tscn       Main playable scene
  scripts/
    wildbound_world.gd              Creates the authored blockout and connects survival HUD/death UI
    driveable_pickup.gd             Arcade vehicle forces, steering, and braking for the sample pickup
    player_survivor.gd              Survivor movement, procedural humanoid skeleton/visuals, collision, respawn
    survival/
      survival_component.gd         Health, hunger, thirst, stamina, and death state
    top_down_camera.gd              Third-person follow, collision, zoom, and orbit camera
    procedural_world.gd             Deterministic streamed wilderness chunks and foliage
  tests/
    survival/survival_smoke_test.tscn  Core stat and stamina regression checks
    stability/world_stability_test.tscn  World, rig, movement, jump, HUD, chunk, respawn, and zoom checks
  docs/PROCEDURAL_WORLD.md          Chunk behavior and limitations
Unreal/Wildbound/                   Separate earlier UE5 architecture scaffold, not active Godot gameplay
```

## Engineering notes and current limitations

- The project is early-stage and primarily procedural blockout code. It has no production character, environment, animation, sound, or UI assets.
- The survivor now has a real `Skeleton3D` hierarchy and bone-attached limb geometry. Bone poses are procedurally blended by gameplay state; no imported rigged model, skin weights, authored clips, texture set, footsteps, or animation state machine resource exists yet. Do not describe this as a production character or finished skeletal animation set.
- The 2.5 world scale and `top_level` player/camera/chunk nodes are deliberate parts of the current setup. Inspect coordinate spaces before changing or removing them.
- Authored road ribbons and environmental props are visual meshes. Not every road, vehicle, prop, or river section has gameplay collision.
- Three detached homes, one supermarket, and one hospital wing have procedural walkable interiors with collision and roof fade; other buildings remain exterior-only. The sample pickup can be driven with basic VehicleBody3D suspension, throttle, steering, and braking; other cars remain static wrecks. This sample has no damage, fuel, transmission, vehicle persistence, door animation, or driving camera. The hotbar does not represent live inventory gameplay; the four survival bars are connected to live values.
- The streaming terrain is flat. It should not be described as a finished terrain or a complete open world.
- No enemy AI, combat, inventory, crafting, base building, weather simulation, day/night cycle, save/load, or map discovery is implemented. Survival rates are currently tuned through exported component fields; there are no consumable food/water items or persistent saves yet.
- The intended long-term game is not restricted to the Philippines. A Philippines map experiment was later reverted in favor of the earlier seven-region survival map.

## Validation history

The project has been launched with Godot 4.5.1 in editor/headless mode. A real GDScript launch blocker was found in `procedural_world.gd`: mixed tabs and spaces. The file indentation was normalized, and the project was subsequently started in Godot's `WILDBOUND (DEBUG)` window with the restored map visible. Continue to validate changes by opening/running the actual project; headless startup alone does not verify movement, camera feel, visuals, or collision.

The Phase 1 survival smoke scene passes checks for initial values, clamping, damage, healing, need drain, starvation/dehydration damage, stamina consumption/regeneration/exhaustion, and the death signal/reset. Godot 4.5.1 headless startup of the main scene exits with code 0 and no script parse errors, but emits renderer/object teardown warnings when `--quit-after` closes the still-running world.

The stability update also corrected missing CanvasLayer parenting for the survival panel and hotbar, which made both invisible in the running game. The updated world integration scene now checks that both are attached and that values are visible. Graphical startup confirmed the map and HUD render; headless integration tests cover death/fall respawn and smooth zoom. Held-key graphical movement was not manually verified in this pass.

The residential environment-detail sample adds a layered porch/facade, a more legible abandoned pickup, two irregular street trees, and low-profile road wear. City roads and sidewalks received static surface colliders. Its test checks road/sidewalk collision, vehicle and porch collision, both tree trunk colliders, and road detail. Both the survival smoke test and full world stability test pass on Godot 4.5.1. The main scene was relaunched in the Godot debug window and the debugger showed zero errors and zero warnings. A node-count probe measured 2,697 nodes after this pass, compared with the earlier baseline of 2,568 (+129). A comparable post-change FPS/draw-call capture was not taken. The map remains procedural blockout art and is not photorealistic; the sample is intended for review before applying its style elsewhere. Vehicle motion, breakage, and general rigid-body simulation are not implemented. Keyboard traversal and collisions around the new block were not manually played through.

The camera was changed from a steep overhead view to an elevated third-person follow view behind the survivor. It retains smoothed follow, Q/E orbit, and wheel zoom, with a close-to-medium zoom range and a physics ray that shortens the view when solid geometry blocks it. The stability test verifies follow height, orbit direction, zoom limits, and obstruction pull-in. The world stability and survival smoke tests both pass. A graphical launch showed the survivor from behind with the city ahead; the Godot debugger showed zero errors and zero warnings.

The survivor's procedural visual was refined from the provided screenshot: the head now has distinct face features and a shaped hair cap; the straight single-piece arms were replaced by layered shoulder/upper-arm/forearm/elbow/glove pieces attached across upper-arm, lower-arm, and hand bones. Procedural elbow flex is applied in idle, walk, sprint, jump, and landing poses. The stability test now checks face features, glove details, and forearm/hand attachments, while retaining movement and animation checks. The stability and survival tests both pass. The visual remains stylized procedural geometry without skin weights, facial animation, textures, or an imported licensed character model.

The collision follow-up addressed pass-through behavior: residential fences now have matching static box shapes, the five abandoned vehicles built by the world set-dressing builder were converted from visual-only nodes to static bodies with vehicle hulls, and the player explicitly uses collision layer/mask 1. Stability checks verify every registered obstacle body owns collision, check fence and vehicle coverage, and use `CharacterBody3D.test_move()` to confirm the player capsule stops against a wall. The world stability and survival tests pass on Godot 4.5.1. These props use static collision; loose rubble and some decorative props still do not have colliders.

The interior and vehicle pass makes three small homes, the County Supermarket, and the Hospital Outpatient Wing explorable with room-scale collision, furnishings, and roof fade. The sample pickup is the only drivable car, using `VehicleBody3D` with four wheels, throttle, reverse, steering, and braking. F enters/exits when nearby; WASD drives and Space brakes. Stability tests cover the interiors, roof hide/restore, four-wheel pickup, enter/exit, engine force, and steering input. Both test scenes pass, and the main scene was relaunched graphically with the HUD visible and no debugger errors or warnings. Manual traversal, interior visual review, and actual driving feel have not been play-tested; other vehicles remain static and most buildings remain closed.

Phase 1 world-layout work expanded the continuous authored ground to match an aligned stream boundary, excluded every overlapping streamed tile, connected the city’s north avenue to the county/research route, and marked a civic open space. The stability test checks the ground, connector, open-space block, and each startup streamed tile. Both test scenes passed, and the main scene was launched in the Godot debug window with the map and HUD visible and no errors shown. A 120-frame Forward Mobile sample on Intel UHD Graphics measured 54.25 average FPS, 118 average draw calls, and 2566 scene nodes after the change; the recorded baseline was 52.33 average FPS, 126 draw calls, and 2638 nodes. The minimum one-frame sample varied from 8 to 2 FPS, so it is too noisy to treat as a meaningful regression signal. Manual route traversal and keyboard play were not performed.

The earlier character prototype added a humanoid `Skeleton3D`, BoneAttachment3D limb visuals, smoothed bone-pose gait/jump/death states, and extra clothing details. The latest character update fixed uninitialized bone rest poses and moved boots onto articulated foot bones with level-sole compensation. Walking and sprinting now target 10.0 and 19.0 world units/second, and descending gravity is 1.6 times normal. Updated Godot 4.5.1 integration checks cover foot clearance, configured movement speeds, sprint stamina, jump and faster descent, landing, death/respawn, and camera controls; both current test scenes pass. Manual keyboard play and close-zoom route traversal are not verified. The visual is still procedural low-poly geometry without skin weights or authored clips; the selected ArtStation PBR model has not been added because its paid archive is not in the workspace.

## Suggested next development steps

1. Run the project and confirm player movement, respawn, camera follow, and collision on the current machine.
2. Replace the primitive blockout in one small vertical slice with authored or licensed 3D assets and materials, keeping the top-down silhouette readable.
3. Improve the starter town and forest route: robust walkable surfaces, explicit collision for gameplay obstacles, navigable interiors, and clear landmarks.
4. Profile the chunk streamer and set target chunk density, draw distance, and mobile performance budgets before expanding content.
5. Convert the static HUD into data-driven UI only after real health, hunger, thirst, and stamina components exist.
6. Add systems one at a time with clear ownership and validation. Avoid implementing all planned gameplay systems as placeholders.

## Working guidance for the next AI

- Treat this document as context, not as a replacement for the user's latest request.
- Inspect the current files and project state before editing. Preserve working behavior and avoid broad rewrites when a focused fix will work.
- The current active project is Godot 4.5.1. Use Godot/GDScript conventions unless the user explicitly changes engine direction.
- Report what is implemented versus mocked or planned. Do not claim realistic assets, accurate geography, complete interiors, or gameplay systems that are not present.
- When the user asks to fix a bug, reproduce it in the actual game, inspect the Godot debugger output, fix the cause, and verify the game launches and behaves afterward.
- Keep the user's Git workflow in mind. For code or documentation changes, provide a concise commit message in the final response.
