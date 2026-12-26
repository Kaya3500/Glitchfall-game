# Enemy encounters

The existing enemy manager owns movement, damage, drawing and cleanup. Enemy Director
tracks spawn credit, live threat, encounter queues and role caps. It introduces roles
as elapsed time and floor increase. Rush windows accelerate credit generation.

The manager retains the crawler and duelist trial paths. Other roles share a wind,
strike and recovery cycle aligned to the existing silent rhythm grid. Bulwarks turn
their frontal protection gradually, Spitters fire visible projectiles, Wraiths orbit,
Conductors boost nearby movement, and elites and Strikers chain attacks. The Guardian
accelerates below half health, emits radial projectiles and calls a small reinforcement
group. Spawn locations favor the area outside the camera and leave the player's
direction of travel clear.

The director caps ranged units, chargers and support units. Three concurrent attack
slots and a population cap limit pressure. Existing sword arts and their equipment
limit remain unchanged.

Run the director simulation with Godot's headless script option using
`res://tests/test_enemy_director.gd`. The simulation checks role availability over
a seeded progression. Playtesting is still needed to tune timing and encounter feel.

## Enemy art

Ten editable Blender scenes are in `tools/blender/models`. Their rendered transparent
sprites live in `assets/enemies` and are loaded by the enemy manager. The game uses
these 2D renders with procedural movement and attack squash. The Blender generation
script is `tools/blender/render_enemies.py`. Run it in Blender's background mode
to regenerate the models and PNGs, then import the project in Godot.

The sprites use a single camera angle per role. Directional animation frames are
not included. The duelist trial retains its existing character art.
