# 1–2 · The Dead Letter Lift

**Production handoff.** Approved concept, shipping scene `Levels/DeadLetterLift.tscn`. Rook has the Night Seal. From a deserted harbor mail station he must send its impression to Kit before the watch finds him. An obsolete cable basket lets two people exchange a letter without meeting. The first sight of the open water explains their separation. The last sight of the same water resolves it.

## Story and play

The four panels in `Modules/Gameplay/LastBarrel/ending_comic.gd` give us the burning merchant, Rook’s glide and the watching red eyes. Keep every panel, including “YOU”. A fresh advance after the last panel starts 1–2. On direct launch Rook has already landed with the seal. The seal, Kit and the merchant are established. The disused postal lift and the rendezvous are new. Leave the watcher’s identity open.

The player moves from refuge through observation, trespass and a short exposed crossing to the quiet answer from the other bank. Target a roughly two-to-four-minute first exploration, including deciding when and where to cross. A practiced run can be much shorter. Set no countdown. Medium-low difficulty, one meaningful route choice, two changes in intensity, one mechanical checkpoint. Pressing or pulling hardware uses the existing contextual interact action.

## Ground plan

Coordinates are Godot metres, X east, negative Z inland. Values below are centers of usable space. Pad edges and openings for the actual player capsule. Camera looks inland from the positive-Z side, slightly from the east and above, with orthographic or restrained telephoto framing. Preserve camera-relative free movement, quiet walk and the existing Rook visual/controller. Keep Rook and the next route opening in ordinary shots. Let camera framing rise with the upper deck.

```text
                          inland (−Z)
             drying frames / sheltered lane      stamp room
             (−7,−3) ================= (2,−3) → (6,−3) press
                ↑            racks            ↘      │ checkpoint
landfall →   rope court ── exposed lane ──→ ramp     └── cable bridge
 (−16,3)       (−10,2)      (−3,2)        (4,1)         (12,−2)
                                                         │
                                                       dispatch
                                                        (17,0)
                  harbor water (+Z)                     ╲ mail line
     burned ship silhouette                              Kit’s far landing
```

| Place | Floor / volume | Purpose, staging and affordance |
| --- | --- | --- |
| Landfall | X −19 to −10, Z 0 to 5, Y 0 | Safe recovery. One broken mast in the mist, mail cable disappearing toward the far bank, a sheltered opening into the court. Give the player control immediately. |
| Rope court | X −10 to 3, Z −4 to 4, Y 0 | Hound patrol along the open lane, clearing it for visible intervals. Rope racks form occluding islands. The longer inland lane is quieter and can be reached from the entrance. Break up long cover at least once so observation and movement matter. Give the threat a readable direction and a safe view from the threshold. |
| Stamp room | X 3 to 9, Z −5 to 1, upper floor approximately Y 1.2 | Both court routes converge on a continuous ramp or short, smoothly collidable stair. A single hooded lamp picks out the working face. Interact to press the Night Seal into a dispatch for Kit. Its pressed state persists after capture. The camera-facing wall stays below the hands. |
| Cable bridge | X 9 to 15, centered near Z −2, Y 1.2 | Narrow, continuous worker’s service bridge, about two metres wide. Expose an interval of the crossing to the watch, using a second local watch if the first cannot plausibly see across. A solid pocket at the approach lets players wait, observe and retreat. Guard routes and recoveries must stay on their decks. |
| Dispatch landing | X 15 to 20, Z −4 to 2, Y 1.2 | Rook sends the impression with the windlass. Show basket motion across real water, the receiving lamp or Kit’s answer and a legible completion state. The original seal remains with Rook. A premature visit cannot dispatch blank paper. |
| Opposite shore | Beyond traversable bounds, offset across the water within the dispatch shot | A lit aperture and a physical cable destination. Orient the line so the basket and receiving signal remain on camera. This is a remote delivery, with no extra crossing required. |

## Image, sound and materials

Use a heavy capstan silhouette split by one pale opening, projecting roof timbers at the stamp room and the thin sag of the postal line over empty water. Change the silhouette and the relative width of the frame at each threshold. Roofs, upper jambs and foreground ropes must yield to the playable route. Use warm paper sky/water against receding ash buildings, charcoal load-bearing timber, worn pale plank tops and one amber working lamp. A very small ember mark can carry the merchant behind Rook. Spend texture on cut ends, raised edges and handling marks. Use a fading harbor sound, an audible press/latch, a brief crank or cable sound and a distant answer. Favor pauses between sounds.

**Production sources.** Reference the actual JPEG in `art/ArtDirection/`, the Rook sailing storyboard in `docs/`, and the project visual index in `docs/level-production/art-direction.md`. Use `scenes/Player_v2.tscn` with the exchange controller or a level-local camera adapter, `scripts/exchange_guard.gd`, `scripts/stealth_exposure_sensor.gd`, the established Hound/Mouse scenes, `Mesh/MidnightExchange/Crank.glb`, `UI/Fonts/QuayBlockPrint-Regular.ttf` and existing latch audio as appropriate. New assets are the distinct drying frames, postal press, lift basket and cable supports. Keep geometry, collision and markers editable in Godot.

## Gates and ownership

1. **Builder** owns the new level scene, colliders, real controls, guard behavior, interactables and objective script. Save a playable blockout and overview using the normal camera. The coordinator checks both routes, vertical transition, sightlines and camera coverage before environmental work.
2. **Environment artist** owns a separate instanced environment scene and local materials. Honor the agreed floor heights and camera clearances. Inspect ordinary travel as well as the landing, press and final dispatch from the active player camera.
3. **Technical engineer** owns launch/handoff, tests and observation tooling. Preserve the 1–1 ending input edge and the existing project startup behavior. Exercise early dispatch, both approaches, guard capture, retry after pressing, completed state, fresh restart, keyboard and controller bindings. Record any input or path not exercised.
4. **Coordinator and independent reviewers** compare the unchanged blockout and first dressed version with the finished level. Art compares directly with the source image. Design checks readable guard windows, physical cover, the difference between routes and a coherent dispatch. Technical review checks errors, regression, completion evidence and costs. The team closes findings in bounded passes and records residual issues.

Functional acceptance requires an uninterrupted successful route through physical input, a demonstrated failure and recovery, a visible causal result of each interaction and a true 1–1 handoff. Art acceptance requires recognizable Rook, a readable working press and mail lift, a distinct route edge against the harbor, and a playable guard crossing in both motion and still capture. Verify that the delivery is visible without switching to a review camera.

## Adjustable starting values

On a ten-point scale, set spatial complexity 4, exploration freedom 4, difficulty 4, intensity 3–6–2, environmental density 4, guidance 7, encounter frequency 3, atmosphere 8, architectural regularity 3 and movement rhythm 6. Test whether the low and high lines feel physically different, whether waiting offers information and whether the quiet last shot has time to land. Actual play takes precedence over these starting values.
