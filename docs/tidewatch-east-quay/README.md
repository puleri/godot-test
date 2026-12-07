# Tidewatch · East Quay

Open [TidewatchEastQuay.tscn](../../Levels/TidewatchEastQuay.tscn) in Godot and run the current scene with **F6**. This standalone expansion starts at the service dock and continues past the floodgate to the outer quay.

The shuttered warehouse has a timber loading front. The pump house is masonry with exposed pipework. Both exteriors use Tidewatch's print grade, with torchlight picking out the loading doors and stone intake. Lean into either shutter or open it to fade the façade over 0.16 seconds, then clear the interior haze over 0.30 seconds. Backing away from a closed shutter restores its façade.

The east quay splits after the checkpoint. Walk off the old deck into the tidewalk to draw the Hound away with the slingshot and time the sluice crossing. Jump from the deck to take the gantry. The brake above the sluice makes it possible to drop back to the lower route and cross dry. The routes meet at a chain ferry. Board and press **E / Circle** at its capstan, then walk onto the outer quay. After a capture or fall, **R / Circle** retries from the checkpoint. Press **R** during play for a full restart.

## Playthroughs

| Route | Evidence |
| --- | --- |
| Gantry and ferry | [Gameplay recording](../../review/tidewatch/expanded/high/final/playthrough.mp4) · [Input report](../../review/tidewatch/expanded/high/final/run.json) |
| Tidewalk, lamp distraction and live surge | [Input report](../../review/tidewatch/expanded/low/final/run.json) |
| Washout, checkpoint retry and crossing with the brake set | [Input report](../../review/tidewatch/expanded/failure/final/run.json) |
| Original escape | [Input report](../../review/tidewatch/expanded/baseline/run.json) |

The scene uses the same A/D or stick movement, Space/Cross jump, Ctrl/R1 sprint and F/Square slingshot as the first dock. On the lower line, the two pale sills mark the sluice span. Its water rises on a cycle, and the dry ledge just beyond the patrol gives Rook a place to observe it. A ferry that leaves while Rook stays ashore can be recalled from the west landing.

## Review ledger

| Pass | Result |
| --- | --- |
| Baseline | The original escape passed from spawn, with the raised floodgate leading straight to its finish. The active camera left Rook's footing nearly black at the east edge. |
| Blockout | Physical input reached both deck elevations, traversed six gantry jumps, dropped into the tidewalk, climbed the lower stairs, rode the moving deck and disembarked. |
| Gameplay | The finished level uses three continuous routes. The tidewalk captures a real lamp distraction, the gantry tests the brake, and the recovery route sets the brake then drops to the tidewalk. |
| Independent technical check | Tightened the Hound's navigation so it can catch Rook in the lit lane, and provided a safe bank for three observed sluice cycles. Verified ferry recall and a finish crossed in midair that resolves on landing. [Technical reports](../../review/tidewatch/expanded/technical) |
| Independent art check | Added a visible deck edge and midtone behind Rook at the fork, separated the ferry hull and water, and kept the wheel and sluice readable from the gameplay camera. [Source comparison](../../review/tidewatch/expanded/art-comparison.png) |
| Regressions | The original runtime and editable Tidewatch suites passed. The wider movement suite stops at the missing `Levels/NocturneCity.tscn` fixture. |
| Shutter exteriors | Native input checks verified the staged reveal at both buildings, restoration after releasing a peek, and blur staying inside the room during moving entry. The full gantry route and editable Tidewatch suite also passed. [Reveal captures](../../review/tidewatch/facade-reveal) · [Source comparison](../../review/tidewatch/facade-reveal/art-comparison.png) |
| Exterior lighting | Applied the same print shader and settings to the façade render. Native captures verified local torch pools and the staged reveal at both entrances. [Before and after](../../review/tidewatch/facade-lighting/before-and-after.png) |
| East quay asset continuity | Reused the opening dock's cargo barrels and carved stone rails. Rough timber, masonry and iron catch local lantern light along both routes and aboard the ferry. Played both routes in the native gameplay camera and verified surge recovery headlessly. [Source and gameplay comparison](../../review/tidewatch/asset-continuity/source-and-gameplay.png) |

The routes send input events at 60 physics ticks per second. Captures use the active gameplay camera except for the explicitly labeled overview and the observer studies. The capture set uses native Forward+ at 1120 × 700. Circle is exercised with a simulated button event. A physical controller, first-time player pacing and audio balance remain untested.

[Chapter contract](contract.md) · [Editable geometry](../../Levels/Tidewatch/EastQuay.tscn) · [Editable environment](../../Levels/Tidewatch/EastQuayEnvironment.tscn)
