# Godot world files

- `scenes/` contains the playable world scene.
- `scripts/` contains the world builder, survivor controller, camera rig, and chunk streamer.
- `docs/` contains world implementation notes.

The survivor starts on an open road at the town edge. Press `R` to return there if the character falls or becomes wedged. The procedural wilderness keeps terrain and vegetation chunks around the player and frees distant chunks.
