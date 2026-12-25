# WILDBOUND world map design

## Purpose and status

This is the Phase 2 geographical plan for the initial explorable world. It is a design specification, not a generated Unreal level. The current scaffold has no authored landscape, meshes, materials, sounds, maps, or installed Unreal Editor available for level creation and validation.

The reference image points toward a realistic 3D world with overgrown residential streets, dense woodland, reclaimed structures, and a readable elevated view. Preserve that visual direction while keeping paths, buildings, hazards, and points of interest legible from the top-down camera.

## World footprint and layout

Plan a roughly 4.5 km by 4.5 km playable landscape for the first world. Treat this as a scale target to validate in-editor, not a final technical setting. Main roads should make a direct crossing possible in about 25–35 minutes at normal travel speed; exploration, detours, and dangerous crossings extend that time. Use hills and valleys to shape sightlines, with a river and floodplain forming a partial barrier on the eastern half.

```text
                                      NORTH
        WEST                                                   EAST
  +--------------------+-----------------------+---------------------+
  | Dense Forest       | Research Facility     | Military Facility   |
  | cabins, trails,    | surface campus,       | checkpoint, bunker, |
  | ponds, old camp    | sealed underground    | vehicle depot       |
  +---------+----------+------------+----------+----------+----------+
  | Rural   | Abandoned Town        | River and bridges | Industrial |
  | farms,  | homes, shops, clinic, |                    | chemical   |
  | fields  | police station        |                    | works      |
  +---------+-----------------------+--------------------+-----+------+
  |       Rural floodplain / southern approach             | Exclusion|
  | farms, rail spur, survivor site                        | Zone     |
  +---------------------------------------------------------+----------+
                                      SOUTH
```

The diagram is a relationship map, not a precise coordinate or final biome boundary. The river should meander through the east-center and divide the industrial and exclusion-zone approaches from the town. Keep two meaningful crossings: a damaged highway bridge on the central route and a narrower service crossing farther north. The southern exclusion-zone approach is a causeway through contaminated low ground.

## Region definitions

| Region | Position and identity | Major landmarks | Travel and hazard role |
|---|---|---|---|
| Abandoned Town | South-west/center; dense residential and commercial grid, visibly reclaimed by vegetation | Main intersection, grocery store, clinic, police station, apartment collapse, evacuation jam | Early exploration hub; tight streets, interiors and blocked routes create short sightlines |
| Dense Forest | North-west; mixed pine, deciduous stands, wetlands and old trails | Hunting cabin, ranger post, pond, fallen radio mast | Conceals movement and offers materials; trails provide safer navigation than dense undergrowth |
| Industrial Wasteland | East-center, downstream of the facility complex | Chemical works, tank farm, rail yard, broken pipeline, settling ponds | High contamination; open yards alternate with machinery cover and enclosed buildings |
| Military Facility | North-east, on higher ground beyond the river | Checkpoint, barracks, motor pool, watchtower, bunker entrance | Strong defensive geometry and high danger; controlled approaches and locked-down compounds |
| Research Facility | North-center, partly hidden by forest and ridgeline | Surface administration block, service yard, underground laboratory | Narrative destination; access routes connect to forest service roads and a restricted military tunnel |
| Rural Countryside | West and south; fields, farms, small clusters and connecting roads | Farmstead, water tower, grain store, bridge-side settlement | Long sightlines and dispersed supplies; a natural transition between town, forest, and road network |
| Chemical Exclusion Zone | South-east lowland around the contamination source and drainage basin | Emergency shelter, ruined treatment plant, contaminated lake shore | Late/high-risk destination; limited access routes, exposure management, poor visibility in chemical haze |

## Connections and traversal decisions

- The county road links the rural farmstead, town edge, forest trailhead, and northern service road. It is the clearest route and has the most exposed stretches.
- A broken rail spur runs from the town freight yard toward the industrial site. It offers cover and alternate entry points but passes through contaminated drainage.
- The central highway bridge connects the town-side road network to the industrial approach. Debris narrows the crossing and creates an exposed choke point.
- The northern service bridge connects the forest/research side to the military perimeter. It is a longer, less direct approach with better concealment.
- A drainage canal and floodplain separate the industrial site from the exclusion zone. The southern causeway is the only reliable vehicle route; footpaths allow risky, slower crossings.
- The research facility and military bunker are connected by a sealed underground service passage. It is a later discovery, not a required early-game shortcut.
- Place a possible survivor refuge at the rural settlement edge. Its safety is a gameplay state to implement later, not an assumed safe zone in the level.

Every major route should have a visible landmark and at least one alternate path. Avoid dead-end region placement unless a location is explicitly designed as a high-risk expedition.

## Environmental story beats

1. **Town evacuation:** cars converge on the highway, a makeshift checkpoint blocks the outbound lane, and personal items lead into houses that were hurriedly barricaded from within.
2. **Rural isolation:** farms show interrupted harvests and improvised water storage; a damaged radio mast explains why settlements lost contact.
3. **Forest spread:** wildlife trails and damaged camps move gradually from ordinary wilderness signs to evidence of mutation near drainage channels.
4. **Industrial failure:** warning placards, ruptured pipes, and a contaminated runoff path show how the chemical disaster spread downstream.
5. **Military containment:** layered checkpoints and abandoned field equipment imply an attempted perimeter, with supply records pointing toward the research site.
6. **Research breach:** emergency routes, sealed observation rooms, and partial records reveal cause and response without requiring a single exposition dump.
7. **Exclusion zone:** collapsed shelters and failed decontamination equipment show the cost of entering before the player reaches the most contaminated core.

Keep these as level-design goals. Props, documents, decals, effects and audio remain to be authored.

## Unreal implementation plan

- Create one persistent World Partition map after an Unreal Editor version is selected. Partition and streaming cell sizes must be tuned in the editor against the final landscape and asset scale.
- Use a Landscape for the broad terrain profile and sculpt region boundaries, drainage, ridgelines, and road grades before placing buildings.
- Use splines or authored modular road pieces for the connected road and rail network. Validate grade, collision, and top-down readability in play.
- Build key locations as reusable Level Instances. Keep hero interiors authored and navigable; use simpler shells or occlusion-aware roof handling for distant structures.
- Use PCG and foliage instancing for broad vegetation distribution, with authored exclusion masks around roads, combat spaces, landmarks, and sightlines.
- Store region and point-of-interest definitions in data assets when those runtime systems are implemented. Do not place gameplay logic in the landscape or environment actors.
- Evaluate Nanite, HLOD, collision complexity, and streaming behavior with representative assets and target hardware; the current project has no performance data to claim.

## First environment milestone

Build a contained vertical slice before populating all seven regions:

1. One town block with two accessible buildings and a visible road connection.
2. One forest edge with a trail that leads to a rural landmark.
3. One bridge approach communicating the future river barrier.
4. Placeholder-free authored terrain materials, vegetation, lighting, and top-down visibility behavior for that slice.
5. A playtest pass for navigation, camera occlusion, collision, landmark visibility, and frame-time before expanding the map.

This milestone does not count as a finished world. The remaining regions, interiors, assets, audio, weather, persistence, and streaming setup require Unreal Editor work and subsequent validation.
