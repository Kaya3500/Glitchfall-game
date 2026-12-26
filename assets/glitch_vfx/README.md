# Glitchfall holographic effects

Open `preview.tscn` in Godot and run the current scene to view the cyan and violet studies. The preview loops automatically.

`pulse.tscn` is a reusable Node2D visual effect. Set its `tint`, `radius`, and `duration` in the Inspector. It plays on entering the scene tree. Call `play()` to restart it. Position it in the scene at the desired visual origin. It has no collision or gameplay logic.

`holographic_study.blend` contains editable abstract ribbon and fragment meshes in separate cyan and violet collections. `build_holograms.py` regenerates the study in Blender. The Godot preview uses native 2D drawing and does not require importing the Blender file.

The player now carries a decorative cyan and violet aura in the main game. Its settings live in `player_aura.gd`. It pulses periodically behind the character and has no collision or gameplay logic. The preview remains available independently for visual review.

The character's existing attack frames also drive the ribbon overlay in
`duelist_visuals.gd`. The cyan and violet ribbon textures were rendered from
`ribbon_art.blend`. Run `build_ribbon_art.py` in Blender to regenerate them.
The overlay adds a soft halo, pixel motes and segmented pulses. It leaves
the original character sprites and gameplay unchanged.
