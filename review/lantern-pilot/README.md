# Lantern pilot playtest

The route starts at the scene’s authored entrance and uses the shared Godot input map. It tries to operate the lantern out of reach, tries to move into the backdrop, and tries to pass the unlit lantern. It then lights the lantern, follows the reveal, backtracks, reaches the exit, restarts, and finishes a replay using the controller interaction binding.

Run from the project directory:

```sh
godot --path . --resolution 1280x720 --fixed-fps 60 --audio-driver Dummy \
  --script tools/level_review/observe.gd -- \
  res://tools/level_review/routes/lantern-pilot.json /tmp/lantern-review --record
```

The final route passed all 15 steps and 34 assertions. It uses synthetic keyboard and joypad input events and fixed 60 Hz game time. Every move, interaction, and camera change runs through the actual scene. The review harness does not set any player transform or gameplay state. The PNGs show the active gameplay camera. An earlier art pass in a 4:3 window preserved the 16:9 composition. The GPU was an Apple M1 Pro using Metal.

The art comparison pairs the supplied illustration with the arrival, lamp approach, and crossing. Sparse stars, ink and paper, and the held profile camera preserve the reference's graphic separation. The arrival frame shows Rook's paper eye in darkness. His ink silhouette becomes legible against the hard-edged light at the post. The second pool reveals the doorway. The three matching full-resolution gameplay PNGs contain 99.83–99.85% exact ink (`#2c2c2e`) or paper (`#d7d3cd`) pixels. The remaining mostly intermediate pixels occur around fine edges.

The controller input suite reported zero failures and the Rook motion suite passed all 63 checks. The movement tuning suite stopped at a pre-existing missing scene, `Levels/NocturneCity.tscn`. It passed its reusable Rook and first four level checks before reaching that missing fixture.
