# Sword arts

At the start of a run, choose one art for each sword and confirm. Selecting an art already equipped on the other sword swaps the slots. The confirmed pair stays locked for the entire run. Press K during a run to open the tree and purchase upgrades.

The run starts with Fire and Frost equipped and 2 skill points. Each level grants one additional point. Unlock Force for 25% more art damage or Control for 25% more range. Either branch opens the advanced technique for 2 points. Both branches and the technique open the ultimate for 3 points. Only the two selected arts can be upgraded. Progress lasts for the current run.

## Combat

Manual swings alternate sword arts across the three-hit chain. Automatic swings alternate on successful hits. Fire burns, Frost slows, Lightning relays damage, and Void pulls ordinary enemies inward.

Q and E activate the left and right sword arts. The starting cuts cost 25 gauge. Once unlocked, the advanced technique replaces the starting cut and costs 35 gauge. Z and X activate unlocked ultimates for 60 gauge. Each slot has a shared cooldown for its active techniques.

C activates the equipped pair's resonance for 50 gauge on a separate six-second cooldown. Steam Fracture favors the inner ring, Plasma Surge favors the aimed cone, Ash Eclipse pulls and burns, Stormglass rewards slowing targets, Frozen Rift favors the outer ring, and Singularity Arc favors the aimed cone.

Hits and parries replenish gauge. General level-up upgrades remain available. Elemental enchantments have been removed from that pool so only the selected pair supplies elemental effects.

## Verification

Run the headless test with Godot 4.8 using `--headless --path . --script res://scripts/test_art_tree.gd`. It checks prerequisites, costs, slot swaps, all ordered pairings, active casts, persistent fields, and menu construction.


## Rhythm combat

Glitchfall uses a silent 174 BPM timing grid. The HUD shows the four-beat pulse and your sync streak.

Timed hits, parries and arts earn bonus gauge. Four synced actions trigger a short Surge with faster swings and a shorter dash cooldown. Timed sword hits briefly stagger ordinary enemies. Bosses and the duelist resist stagger.

Sword swings are scored at the predicted impact time. Aim to land on a beat or eighth note. Enemy windups land on the same grid. Advanced arts and ultimates add delayed elemental hits, with Lightning using sixteenth-note repeats. Resonance adds a response from each selected art.

