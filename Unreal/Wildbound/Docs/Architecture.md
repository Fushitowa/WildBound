# WILDBOUND codebase architecture

## Project boundary

This directory is the Unreal Engine 5 C++ project. The Godot project at the workspace root is left untouched. The project descriptor intentionally omits a minor engine association so it can be opened with an installed UE5 version; select the engine version in the Unreal launcher/editor.

## Module strategy

Start with one runtime module, `Wildbound`. The code is separated by responsibility under `Source/Wildbound/Public` and `Private`. Keep systems in this module while they are small and share types. Split into Unreal modules only when a real dependency or build isolation need appears. Public headers expose stable APIs; implementation details stay private.

## Source areas

- `Core`: game instance, game mode/state, player controller, shared configuration and cross-system interfaces.
- `Characters`: player/enemy character composition, movement, attributes and animation integration.
- `Survival`: independent needs, exposure and status components.
- `Inventory`: item definitions, inventory, equipment and stacking.
- `Combat`: health/damage contracts, weapons and hit handling.
- `AI`: enemy types, perception, AI controllers and behavior-tree integration.
- `World`: environmental hazards, resources, loot containers and world events.
- `Crafting`: recipes, stations and crafting orchestration.
- `Building`: placement, structural pieces and base management.
- `Interaction`: shared interactable interface and world interaction contracts.
- `SaveSystem`: save orchestration and versioned persistence data.
- `UI`: UMG-facing view models/controllers and widgets; gameplay state remains outside widgets.
- `Camera`: independent top-down camera rig/controller component and tuning data.
- `Audio`: gameplay audio routing and event integration.
- `Data`: shared data asset types and configuration definitions, not runtime feature logic.

## Content areas

`Content` is organized for authored Unreal assets: `Maps`, `Characters`, `Environments`, `UI`, `Audio`, and `Data` subfolders. Prefer primary data assets for authored item, enemy, weapon, recipe and gameplay definitions. Use data tables for bulk, consistently shaped records. Keep generated/intermediate files out of source control.

## Communication and dependencies

- Actors own composition; reusable behavior belongs in actor components or focused UObjects.
- Use interfaces for capabilities such as interaction or damage reception.
- Use delegates for local state changes and Gameplay Tags for extensible identifiers and event/status classification.
- The Enhanced Input plugin is enabled. Input is translated by the player controller and forwarded to character, interaction, and camera responsibilities through explicit APIs.
- The camera owns follow, zoom, rotation and bounds behavior; it does not move the player.
- Keep survival, inventory, combat and AI independent. Prefer direct references for required ownership relationships and events/interfaces for optional observers.
- Add Gameplay Ability System only if ability complexity, replication, or effect composition justifies its setup. It is not added to this foundation.

## Unreal conventions

Use `U`/`A`/`F`/`E` prefixes, `UCLASS`/`USTRUCT`/`UENUM` reflection only where needed, `UPROPERTY` for reflected ownership/configuration, and Unreal object references for UObject lifetime management. Avoid raw owning pointers. Expose designer tuning with `EditDefaultsOnly` or data assets; keep mutable runtime state private. Do not tick components unless continuous per-frame work is needed.

## Validation and development

The module and game/editor targets are intentionally minimal. Configure the project with an installed Unreal Engine 5 version, then generate IDE project files and build the `WildboundEditor` target. Put automation tests under `Tests` and Unreal automation test sources in the module when added. Use category-based `UE_LOG` declarations, Unreal Insights/stat commands for profiling, and this document for architecture changes.

No gameplay classes or placeholder systems are implemented yet. Add a system only with a clear owner, API, data source and test seam.
