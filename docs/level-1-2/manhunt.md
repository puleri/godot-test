# Level 1–2 · Midnight Manhunt

The player can move immediately after the flight from the burning merchant. An on-screen lookout spots Rook, calls for the sheriff and runs inland. Rook's remark about Gobs establishes a debt and a destination. The patrols gathering in the market interrupt the evening walk. The recognition in the alley sends Rook onto the fire escape and brings the search to the roof. The family opens their door when the high tide takes away his plan to wait in the sewer.

## Layout

Y is elevation and +X is inland. The near quay faces the burning merchant across water to the south (+Z). Show the hull, masts and fire in the actual opening view.

| Area | Approximate bounds | Player decisions |
|---|---|---|
| Landing and rise | X −33 to −21, Z 4 to 12, rises from Y 0 to Y 2 | The lookout raises the alarm in world. Follow his route or take the lee of the wall. |
| Market | X −22 to 10, Z −9 to 11, Y 2 | Ten guards cover aisles and barrel corners. The direct arcade trades a shorter trip for overlapping lamps. A rear service lane trades time and distance for deep cover. Both feed into the alley. |
| Alley and fire escape | X 10 to 24, Z −2 to 11, Y 2 to 8 | Thugs recognize Rook and give chase. A cart and corner break sight. The fire escape rises in two flights with a switchback. The thugs call the watch when Rook starts climbing. |
| Roofs | X 22 to 51, Z −6 to 12, Y 8 and 9 | Chimneys, a lit ridge crossing and a lower gutter offer different timing and noise costs. The watch can catch Rook. A roof checkpoint prevents replaying the market after a late mistake. |
| Far gutter, hatch and door | X 48 to 58, Z −4 to 11 | The family warns Rook about high tide. A visible door and contextual interaction lead to the dinner comic. |

## Acceptance and prompt lessons

A successful route alone proves connectivity. Show a careless attempt that actually gets caught, a successful escape under pressure, and two recognizable choices with different threats. Use actual gameplay images to compare the landing and streets with The Last Barrel. The lighting gate is two flat value bands on architecture, with deliberate cast-shadow edges and fire as a small accent. Review roof seams from the chase camera and an orbit around the buildings. Windows belong below the eaves, and wall/gable profiles must meet only their own roof planes. The old postal level remains an archived experiment beside the new scene; preserve authored edits.

## Production review

Sol built the playable district and integrated the two chapter endings. Separate Sol assignments supplied the source-derived merchant backdrop and the four-panel supper comic. The coordinator owns gameplay and route evidence. The independent art reviewer will compare the night threshold and foreground shapes with The Last Barrel and the readable source study. The technical reviewer will check the reported former ropeworks roof intersection against the edited geometry and an actual orbit. Both review assignments are read-only for the game sources.

## Playable revision

At the story handoff, the original final panel leads directly into the playable night landing. F6 on MidnightManhunt gives the same opening. The lookout and Rook speak over live movement. The merchant silhouette uses the original ship's recognizable mast, crow’s nest, raised stern and three stern lights. In the market, stall aisles and barrel inspections interrupt the walk home. The long route goes behind the service walls. The short route follows the outward parapet and commits through two search gaps. Both reach the alley. Passing the cart into the fire escape brings the watch to the roofs. The sloped keeper's gutter and open laundry ridge give different places to wait and different guard windows. The roof checkpoint holds after a later capture.

The playable district climbs from the low wharf through the market, turns through the two-flight fire escape and meets a high street between the upper houses. The setting accounts for the sewer hatch at that elevation. At the hatch and family door, the high tide closes Rook’s planned refuge. The comic ends at the supper table after Rook sets out the Night Seal and explains the forgery and fire. ROOK-BLOCK is the project’s default HUD font and the explicit face for the new bubbles and comic.

The new [night material](../../Levels/MidnightManhunt/night_print.gdshader) has two discrete bands per architectural material. It reserves pale surfaces for local lamps and the porch, preserving shadow edges through the stair and market. The backdrop reserves orange for the ship and its broken reflection. Independent art review asked for darker architecture and water and separation between the first stair and market lamp pools. The final views show a continuous dark route around the central barrel. A muted strip now marks the rooftop threshold where the critic saw Rook’s feet disappear into the roof. [Market composition](../../review/level-1-2-manhunt/final/market-failure/02-market-search.png) · [Family’s doorway](../../review/level-1-2-manhunt/final/ridge/09-tide-warning.png)

The postal level remains playable as an earlier experiment. Its FormerRopeworks window came from a single imported bay containing the blue pane and long timber. Its top now sits below the fascia. A native gameplay view and five independent views checked both roof pitches. Oblique editor-like views still show the open ends under the roof. [Old roof verification](../../review/level-1-2-manhunt/legacy-roof/)

## Acceptance wording for future prompts

Specify the player decisions and the evidence they must survive. “At the market entrance, I can see the search and find two exits. Crossing carelessly gets me caught. Show two complete paths, and repeat a rooftop crossing with different timing until the capture and checkpoint are visible.” Ask for ordinary camera captures at the transitions where the player chooses. Specify a matched night frame from The Last Barrel and a close orbit of every new roof seam. Mark a practiced automated time as such. First-time navigation, discovery and pacing need a human playthrough.

## Native validation

The routes below ran on Godot 4.7.2 with Forward+ on Metal at 1120 × 700. They use mapped movement events, real collisions and sight, in-world interaction and the actual comic advance. Times are simulated seconds on known routes.

| Route | Observed result |
|---|---|
| Seaward market and gutter | Passed both lit market gaps, fled the thugs and completed the supper scene in 41.5 seconds. [Run](../../review/level-1-2-manhunt/final/market-front/run.json) |
| Market service lane and laundry ridge | Crossed the rear lane and used the chimney, hearth and parapet on the upper route. Completed in 51.5 seconds. [Run](../../review/level-1-2-manhunt/final/ridge/run.json) |
| Market service lane and lower gutter | Waited at the rooftop bulkhead and used the deeper covered line. Completed in 58.4 seconds. [Run](../../review/level-1-2-manhunt/final/gutter/run.json) |
| Last Barrel ship | Played 27 steps from the authored ship checkpoint through the strongbox, Night Seal and fourth comic panel into grounded landfall. All 24 assertions passed. [Run](../../review/level-1-2-manhunt/final/ship-handoff/run.json) |
| Exposed market | A watch guard caught Rook before the alley. The retry returned him to the quay. [Run](../../review/level-1-2-manhunt/final/market-failure/run.json) |
| Early gutter commitment | Moving before the patrol turned provoked a real catch. The chapter retried from the roof above the fire escape. [Run](../../review/level-1-2-manhunt/final/roof-failure/run.json) |

The archived postal chapter’s covered route still passes 12 assertions. Keyboard and controller events passed the ten provided transition assertions from the final comic through the new scene load. The automated routes do not measure first-time route discovery or physical gamepad behavior. Godot logs an exit-time resource warning after several successful observation runs. The route results preserve the failure, grounded retry position and the guards responsible.

Shared movement passed all 24 checks, the controller suite reported zero failures and the keyboard/controller handoff fixture passed. The 1–1 handoff validation begins on the merchant. Whole-chapter 1–1 traversal and physical gamepad hardware were outside this pass. First-player difficulty and pacing are still unmeasured.
