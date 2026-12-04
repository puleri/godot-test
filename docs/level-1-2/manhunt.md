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

The first playable revision’s [night material](../../Levels/MidnightManhunt/night_print.gdshader) has two discrete bands per architectural material. It reserves pale surfaces for local lamps and the porch, preserving shadow edges through the stair and market. The backdrop reserves orange for the ship and its broken reflection. Independent art review asked for darker architecture and water and separation between the first stair and market lamp pools. The then-current views show a continuous dark route around the central barrel. A muted strip now marks the rooftop threshold where the critic saw Rook’s feet disappear into the roof. [Market composition](../../review/level-1-2-manhunt/final/market-failure/02-market-search.png) · [Family’s doorway](../../review/level-1-2-manhunt/final/ridge/09-tide-warning.png)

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


## Moonlight and painted city

The current lighting pass copies the moon’s transform, blue tint, and 0.045 energy from The Last Barrel, along with its ambient tint and 0.035 energy. The architecture now receives that lighting and the existing local pools through matte spatial materials. The shared block-print pass grades the rendered world before the HUD draws. The stealth inputs and sensor light settings are the same. [Current market](../../review/level-1-2-manhunt/moon-and-city/market-failure/02-market-search.png)

The previous ship’s authored hull bounds measured 36.80 × 4.26 × 8.80 m (length, height, beam). The resized distant hull measures 36.81 × 4.26 × 8.80 m. The opening camera widens to include the hull and then follows Rook back to street scale. A single matte painting outside the route carries the surrounding roofs, terraces, canals and sparse windows. The backdrop adds no playable surfaces. [Painted source](../../Levels/MidnightManhunt/HarborArt/HillCityNight.png) · [Opening frame](../../review/level-1-2-manhunt/moon-and-city/market-failure/01-burning-merchant.png)

Native reruns passed the market capture and quay retry, and completed the laundry ridge through supper. Headless checks passed the lower gutter, the seaward market and the rooftop capture with checkpoint recovery. The independent review found the ship, painted gables and route pools legible in the inspected frames. The first steps beyond the rooftop threshold are still hard to see in a static frame. [Market retry](../../review/level-1-2-manhunt/moon-and-city/market-failure/run.json) · [Rooftop run](../../review/level-1-2-manhunt/moon-and-city/ridge/run.json)

## Wall and floor readability

The freight deck and hatch in The Last Barrel use material joints, dark risers and small pools of light to identify the floor and steps. Midnight Manhunt’s previous local surface shader flattened walls and floors into the same bands before the shared print grade. The first material pass let actual light fall across matte surfaces and gave the walkable paving and roof seams distinct patterns. The next pass softened the joints, added visible tops to the wall and chimney caps, and edged the two stair flights. The independent review confirmed the floor, cover and stairs could be distinguished from the gameplay camera. A final short highlight follows the outside of the switchback where the reviewer still had to look twice. [Last Barrel deck](../../review/level-1-2-manhunt/readability/last-barrel-reference/01-freight-deck.png) · [Matched passes](../../review/level-1-2-manhunt/readability/visual-comparison.jpg)

The final rendered ridge run reached supper. Market capture and roof checkpoint recovery passed in the edge pass. Separate headless runs passed on the seaward market and lower gutter. The surface changes leave the shared print grade, moon settings and guard sensing in place. [Ridge run](../../review/level-1-2-manhunt/readability/ridge/run.json) · [Market retry](../../review/level-1-2-manhunt/readability/market-failure/run.json) · [Roof retry](../../review/level-1-2-manhunt/readability/roof-failure/run.json)

The paving, roof courses, and treads now use reflected light for their brightness and joints. The earlier self-lit fill flattened the shadowed side of the floor. Midnight Manhunt’s local print grade preserves a dark midtone, and only narrow architectural trim retains a fixed highlight. The matched market frames hold the camera and scene fixed while toggling a single lamp. The paving beneath it goes from pale to charcoal, and the barrel’s cast shadow disappears with that light. [Lamp comparison](../../review/level-1-2-manhunt/floor-light/market-lamp/lighting-comparison.jpg)
