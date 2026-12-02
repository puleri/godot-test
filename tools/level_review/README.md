# Level observation

Run the actual level in a Godot window from the project directory. The review script uses the authored player, collisions, guards, UI, interactions, cameras and level progression.

```sh
godot --path . --resolution 1120x700 --fixed-fps 60 \
  --script tools/level_review/observe.gd -- \
  res://tools/level_review/routes/last-barrel-ship.json res://review/last-barrel/ship
```

For a quick functional rerun, add `--headless`. That mode produces assertions and a trajectory, with no captures or performance sample. Use distinct output directories for consecutive versions. A failed check ends the route, writes the observation at the point of failure and, in a rendered run, saves `route-failure.png`.

A route declares a scene path, an optional player NodePath (default `Player`), a list of state properties to watch, and ordered steps.

| Step field | Operation |
| --- | --- |
| `name` | Identifies the intent of the step in the run report. |
| `keys`, `buttons` | Physical key names or Godot joypad button indices. Sends press and release through `Input.parse_input_event`. Hold for `frames` physics ticks (default 1). |
| `move` | Walk toward `[x,y,z]` or a scene-relative Node3D path. Sends two virtual left-stick axes through the live input map. Coordinates are steering targets. No position, velocity, or gameplay state is assigned. |
| Movement options | `quiet` holds the quiet-walk binding and `sprint` holds the run binding. `strength` gives virtual stick intensity. `radius` is the X/Z arrival tolerance in metres, `height_tolerance` optionally verifies arrival Y, and `timeout` caps steering in ticks. `stop_when` can stop an intentional failure attempt as soon as a live state changes. |
| `wait`, `until`, `expect` | Wait a tick count, wait for property values until a timeout, or assert values immediately. Properties use `path/to/Child:property` or properties on the current scene. Dots read nested properties. Examples include `Player:global_position.y`, `seal.collected` and `phase`. |
| `capture` | Save a named PNG after the scene's actual viewport has rendered. The active gameplay camera and HUD remain in use. |
| `overview` | Save a paused orthographic view using the supplied `eye`, `look` and `size`. Optional `top_down`, `layers`, `far`, `name` and `hide` configure camera and visible layers. The route resumes from the same state with the active gameplay camera restored. |
| `profile` | Sample a specified count of rendered frames. Reports median and p95 frame interval, available CPU/GPU render times, draw calls and primitives, viewport size and VSync mode. |

Each route starts from its actual authored scene. For repeatable gameplay state, use an existing boot scene or play to a checkpoint. The Last Barrel has authored quarters and ship starts. Preserve a full-scene route whenever verification depends on how the player reaches a checkpoint. The harness follows only the supplied routes, so other positions, alternate timing and hardware controller behavior need separate checks. Record where a route repeatedly stalls or runs out of bounds before assuming the area is reachable.

For reproducible traversal and images, use `--fixed-fps 60`. Use normal time without `--fixed-fps` or movie mode for performance. Report renderer, hardware, window resolution and VSync with results so readings can be compared. Use Godot's desktop display for pixels. On the macOS test host, the native renderer needed WindowServer access outside the restricted shell sandbox, while headless checks ran in the sandbox.

## Chapter 1-2 capture set

Run the chapter's overview, two successful approaches, recovery and watch capture in sequence. The overview runs in real time for its performance sample. The four gameplay routes run at a fixed 60 FPS and use physical input events.

```sh
bash tools/level_review/capture_dead_letter.sh round1
bash tools/level_review/capture_dead_letter.sh final --movie
```

The optional movie records the covered route and settles on the delivered dispatch for another 1.5 seconds in the actual game. The developer harness samples the normal viewport at 15 fps and limits the JPEG staging data to 900 frames and 24 MiB. The helper uses FFmpeg when installed or macOS AVFoundation through Swift and saves an H.264 MP4. The recording contains the game view and HUD. Audio is outside this frame-capture path. Its route report is saved with it. A capped or interrupted recording fails the route and keeps its staging directory for diagnosis.

For other levels, pass `--record` as the third user argument to the harness with fixed 60 FPS and a fresh output directory. Encode the resulting `frames/` sequence at 15 fps. Use separate logs and output paths for each stage. Leave review scripts and recorded files under their respective `.gdignore` directories.

After generating the first dressed and final captures, create the visual comparisons from the unchanged source images and same gameplay viewpoints. Use a Python interpreter with Pillow installed.

```sh
python3 tools/level_review/compare_dead_letter.py round1
python3 tools/level_review/compare_dead_letter.py final
```
