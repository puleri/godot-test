---
name: level-design
description: Design, build, observe and independently refine an authored chapter of Rook & the Starlight Lantern in Godot, from its story handoff through a verified playable ending.
---

## Establish the chapter

Open actual images in art/ArtDirection/ and the corresponding editable assets named in docs/level-production/art-direction.md. Check the bytes of reference media before describing them. Use the original art and creative direction first, Mosquito for visual economy, the project's production assets for continuity and The Last Barrel for mechanics. Read docs/movement-tuning.md and the preceding chapter’s ending. Launch the preceding scene explicitly. Observe its ordinary gameplay camera, movement, available actions and narrative state.

Create a short chapter contract and ledger alongside the new chapter docs. Use docs/level-1-2/contract.md as a worked example. Specify a player motive, arrival and exit, a plan with coordinates and elevations, safe observation points, a change in pressure and its release. Specify what the player can perceive and decide before each commitment. Tune exploration freedom, movement rhythm, visual density, encounter frequency, difficulty, navigation cues and atmospheric intensity for this chapter. Dimension gaps, slopes, cover and turns with the actual controller in a playable scene.

## Produce and observe

Assign one owner per scene or subsystem. Give each worker the contract, reference paths, file scope, dependencies and required evidence. Use Astra for the spatial contract, blockout approval and independent artistic/gameplay judgment. Use Sol for construction, rendering, gameplay tooling and technical checks. Specify model and reasoning effort at dispatch, and record the reported execution metadata. Critic roles return their findings to the coordinator and make no edits.

Build the whole route in the editor-visible scene first. Mark the objective, recovery location, interaction distance and end condition. Use the developer harness in tools/level_review to move with real input from spawn to the ending. Save a complete overview and an ordinary camera frame before dressing. Approve topology by walking it. Test a mistake, recovery, restart, and the preceding chapter handoff. Develop materials, silhouettes, focal light, environmental sound and the surrounding occupied world only after the route works. Make a resolved, reachable endpoint and a clear replay decision.

## Review and refine

Save an overview, arrival, ordinary transition, encounter, objective and ending from the running build under review/. Keep the same camera/input landmarks between passes. Include side-by-side comparisons with actual source artwork. Distinguish observer cameras, debug setup, continuous player-input runs and measured performance. Preserve a complete recording when practical. Check engine logs and relevant regression suites.

Send the images, route evidence, contract and source artwork to independent art, level design and technical critics. Ask each to identify what should survive, then list consequential issues by severity with a location, evidence, player impact and correction. Resolve conflicting directions against the hierarchy and chapter motive. Delegate localized fixes. Recapture and retest. Stop when functional gates pass and no major issues remain, or after five rounds. List any remaining blockers explicitly. Keep the ledger current at each gate and link the final scene, routes, captures, findings and untested behavior in the chapter report.
