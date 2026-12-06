# Tidewatch

Tidewatch is a playable 2.5D Rook level set at a harbor floodgate. Open
`res://Levels/Tidewatch.tscn` in Godot and use **Run Current Scene** (F6), or
launch it directly from the project directory.

```sh
godot --path . res://Levels/Tidewatch.tscn
```

The expanded chapter continues past the floodgate into the tidal works.
Open `res://Levels/TidewatchEastQuay.tscn` for the two routes through the
sluice and the ferry crossing. [East Quay playthroughs](tidewatch-east-quay/README.md)

## Build in the 3D editor

Open `res://Levels/TidewatchEditable.tscn`. In the Scene tree, expand
**Drydock**, select **Service Step** or **Inspection Catwalk**, and press
**F** with the pointer over the 3D viewport to frame the selection. Use the
Move gizmo to drag a whole assembly. Red (X) runs along the quay, green (Y)
changes height, and blue (Z) changes depth. Rook walks on the X/Y plane at
Z = 0. Each platform's deck and collision move together.

- Duplicate steps, catwalks, lamps, shutters, railings, and props from the
  Scene tree. A duplicated lamp can be shot, and a duplicated shutter still
  supports peeking and opens with the interact input. Keep shutter panels across the walking lane.
- Move **Player** to change the starting point. Move the Hounds in **Guards**
  and their patrol markers in **Routes**. The two regions under **Guard
  Navigation** define where the Hounds can walk and investigate. Move or adjust
  those regions when you change the patrol floor.
- **Winch** opens **Floodgate**. Place the winch within reach of a platform and
  put **Escape Line** beyond the gate. For a longer or shorter level, update
  **Camera X Limits** on **Player** so the camera can follow the new route.
- Select **Run Current Scene** (F6) after a change to try the jumps and check
  patrols, lamp reach, and gate clearance. `Tidewatch.tscn` is the original
  runtime-built scene. Make level edits in `TidewatchEditable.tscn`.

## Walkthrough

Hold **Ctrl** while moving to sprint at 6.3 m/s. Hold **Shift** to move quietly
near a Hound. Quiet walk takes priority if both keys are held. Every fourth sprint footstep
shows a fading sound ring. Hounds still hear each audible step. Rook's rim
highlights when the exposure sensor reads deep shade.

1. Walk right from the service dock and keep pressing **D** into the first
   shutter. Rook plants his feet and leans while the camera looks ahead.
   Haze blurs the bay beyond a closed shutter and hides its Hounds. Leaning
   gradually clears the haze while the shutter still blocks the Hounds' view.
   Release movement for the haze to return, or press **E / Circle** to open
   the shutter and leave the bay clear. The east quay stays hazy until the
   floodgate is raised.
2. Click the first amber lamp or press **F / Square** to fire at the nearest
   clear target in front of Rook. The shot needs a clear path and has a limited range.
   Jump onto the low step, move to its right edge, then jump onto the
   inspection catwalk. If the far lamp is still on, take it out before
   crossing. From the dock beside the low step, **Q / Triangle** grapples
   up to the marked catwalk perch. Drop down after the catwalk and continue
   to the pump house.
3. Peek and open the second shutter. From the doorway, shoot the recessed pump
   house lamp with the mouse. Wait until the Hound moves toward the back wall
   to inspect the glass. Hold **Shift** to walk quietly past it along the foreground lane.
   Rook is still recognizable at close range, even in darkness. The brass
   bell is a separate slingshot target. The nearest Hound that hears it
   investigates and a second idle listener holds its lane briefly.
   At the drain, use **E / Circle** to peek, then press it again to emerge
   through the far grate. **Q / Triangle** backs out of the peek.
   At the alcove, use **E / Circle** to hide or leave cover. A Hound passing
   the alcove while Rook hides earns **Undetected +100** once per Hound per
   run. The top-left tracker resets on restart.
4. Jump right onto the raised winch deck. The final lamp can be shot if it
   is still on. Stand by the brass wheel and press **E** to lift the gate.
   Pass through it and keep right to finish at the east quay. **R** restarts
   the scene from either result screen or during play.

## Reference and adaptation

| Evidence | What it establishes |
| --- | --- |
| Installed `Contents/Resources/data/campaigns.lua` and `data-pc/bootstrap/localization/english.str` | The default campaign starts at `0-1`. The English localization contains the title **Ink & Dreams**. |
| Installed `data-pc/levels/0_1_tutorialtest/0_1_tutorialtest.lua` | The level declares hiding, grappling, light, and dart tutorials. Its scripted flow includes hostage rescue and named checkpoints for saving Azai. The file is readable as text. |
| Installed `data/movies/World0/0-1_` clips and `data-pc/levels/0_1_tutorialtest/` | The bundle contains intro, mid-level, and outro movies alongside compiled level files and packaged data. These files establish what shipped. The executable is an i386 Mach-O, so the reference evidence here is static. |
| [Klei's game description](https://support.klei.com/hc/en-us/articles/360029879991-MOTN-Classic-What-is-Mark-of-the-Ninja) and the [lead designer's interview on 2D stealth](https://www.destructoid.com/interview-defining-2d-stealth-in-mark-of-the-ninja/) | The original uses bamboo darts to break lights and makes sound from a break visible to the player. |
| [Earlier REA study](mark-of-the-ninja-study.md) | The stored artifact inventory supports the installation identification. The research also records the shipped peek states and lighting-dependent perception. REA's inventory does not establish a runtime route or exact peek behavior. |

Tidewatch uses an original floor plan, two Hound patrols, a service catwalk,
and a winch escape. The shutter and Rook's lean timing are designed for this
scene. The slingshot borrows the role of the bamboo dart. Each lamp's physical
light also feeds the existing exposure sensor, so a break changes what guards
can see and makes a sound at the lamp's location. Tidewatch offers Rook's normal
jump and a marked grapple perch for the vertical route and the existing layered Hound senses for patrol,
suspicion, investigation, and pursuit.

## Visual continuity

Tidewatch is a standalone scene. Its route runs from the service dock to the
warehouse shutter at x1.2, up the step at y0.68 and the catwalk at y1.82, past
the pump shutter at x17.4, and onto the winch deck at y1.04. The winch at x26.9
raises the gate at x32. Rook clears the level beyond x35.6. The shutters allow
the player to observe the next bay before entering. The pump lamp lets the
player draw the second Hound behind the foreground walking lane.

The Last Barrel's charcoal and warm-cream grade runs on the world behind the
HUD. The shared shader separates practical lamp pools, route midtones, and
dark building silhouettes. The same fixtures provide light and stealth
exposure. The rooflines, dock cranes, and stone arches frame the openings and
carry the layered depth of the original Rook art into the side-on camera.
[Source and gameplay comparison](../review/tidewatch/art-and-barrel-comparison.png)

The first render review found bright wall panels that looked lit after the
lamps went out, a wide gate jamb that obscured Rook, and a partially hidden
exit sign. The revised pass limits cream in the bays to the lamps and
interaction cues. Matte backing gives Rook an outline on the dark catwalk
and winch platform. A thin ink contour separates the Hound from the matte
pump-house wall after its lamp goes out. The narrowed jamb, moving gate edge,
rotating wheel and indicator, and repositioned sign show when the route is
open. The HUD reports the watch in the active bay and shows the winch input
at the wheel.
[Matched before and after views](../review/tidewatch/before-and-after.png)

## Verification

```sh
godot --headless --fixed-fps 60 --script res://tests/test_tidewatch.gd
godot --headless --fixed-fps 60 --script res://tests/test_tidewatch.gd -- --editable
```

The route test drives movement, jumps, leaning, keyboard and mouse firing, the
winch, and restart through Godot input. Both scene variants also cover shutter
occlusion, every-fourth-step sprint rings, grapple landing, drain entry and
exit, drain cancellation, bell investigation and sentry behavior, and a Hound pass that awards points
only once. The [score playtest](../review/tidewatch/monotone-score/21-undetected-score.png)
shows the award during a real Hound pass.

The native Forward+ escape run uses both shutters, the grapple, the bell,
and the drain before raising the floodgate and restarting.
[Stealth escape and restart](../review/tidewatch/ink-fog-escape/run.json)
The pump house views show the haze with the shutter
[closed](../review/tidewatch/haze-review/pump-01-closed.png), [during the reveal](../review/tidewatch/haze-review/pump-03-early.png),
and [fully cleared by the peek](../review/tidewatch/haze-review/pump-06-peek.png).
The capture route deliberately enters the lit patrol lane and checks restart.
[Earlier capture review](../review/tidewatch/final/capture/run.json)
