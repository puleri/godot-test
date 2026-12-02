# The Dead Letter Lift · Level 1-2

Open [the chapter scene](../../Levels/DeadLetterLift.tscn) in Godot 4.7.2 and press F6. From [The Last Barrel](../../Levels/TheLastBarrel.tscn), advance once after the fourth comic panel. Both routes start Rook at the mail station with the Night Seal. Keep the project’s usual F5 demo entry point.

## From a stolen seal to a letter

The burning merchant and the watcher’s “YOU” belong to the previous chapter. Rook’s next problem is how to let Kit know he survived without giving up the seal. The dead-letter station answers that with a physical action at either end of the playable space. Rook presses the seal into wax at the stamp room and sends the impression across the harbor. Kit’s lamp acknowledges receipt.

The longer inland line uses the drying racks to break contact. The open lane trades cover for distance. The ramp brings both paths onto the working floor. The service bridge makes the last few steps more exposed before the windlass turns and the camera follows the letter. The working press is the checkpoint. A deliberate restart begins from landfall. The [production contract](contract.md) records the original layout and intentions.

## Authoring

Edit the [chapter scene](../../Levels/DeadLetterLift.tscn) in Godot. `Walkable` contains the deck, slope, cover collision and navigation region. `Routes` and `Points` hold patrol and progression markers. Keep the render shell aligned with these surfaces, especially the inland dogleg, bridge lip and watched gallery. `Machinery` contains the articulated press, crank, cable, basket and receiving aperture. The [chapter script](../../Levels/DeadLetterLift/lift.gd) owns interaction, checkpoints and delivery, and [Rook’s camera adapter](../../Levels/DeadLetterLift/rook.gd) follows the character into the raised room and widens for the letter’s crossing.

The chapter reuses [Rook’s scene](../../scenes/Player_v2.tscn), the quay Hound and Mouse rigs, the shared movement and layered stealth behavior, the exposure sensor and alert eye, the Quay Block Print face and Midnight Exchange’s crank. The [new sound cues](../../Music/FX/DeadLetterLift/) accompany the press, cable and reply. The separate harbor wash loops beneath the action.

The [art direction index](../level-production/art-direction.md) separates the one readable primary study from the production storyboard, poster, charts and building studies. There are no pixels or motion frames in the 22 empty reference entries. The [Mosquito reference study](../level-production/external-references/README.md) identifies the three publicly viewable examples used for composition research.

## Gameplay and recovery

The two physical-input routes reached the receiving lamp in 1,242 and 1,363 physics ticks at 60 Hz, about 21 and 23 seconds for scripted routes with known waypoints and guard timing. They stamp at approximately 13 and 15 seconds. The windlass runs a 4.6-second delivery. The lamp stays visible after acknowledgement, and the completion frame offers a replay. [Open route](../../tools/level_review/routes/dead-letter-open.json) · [Inland route](../../tools/level_review/routes/dead-letter-covered.json)

The windlass rejects blank paper. A capture before stamping returns Rook to landfall with the seal. After stamping, either a capture or a fall returns him to the raised room with the dispatch ready. A fresh restart clears the checkpoint, the count, and the completion state. The checkpoint lasts for the current play session. [Blank dispatch, bridge fall and restart route](../../tools/level_review/routes/dead-letter-recovery.json)

## Reuse on the next chapter

Start with the [level-design skill](../../.agents/skills/level-design/SKILL.md), [six agent roles](../../.codex/agents/) and [observation harness](../../tools/level_review/). Choose a new route driven by the next story handoff. Verify the new chapter from its preceding ending as well as from F6. Put the initial playable overview, ordinary camera frames, functional proof and independent critiques beside the new chapter’s own report.

## Revisiting The Last Barrel

The [actual merchant playthrough](../../review/last-barrel/ship/) shows that isolated ledger and crate lights work well: the correct mark and the open strongbox stay legible in their pools. On the [quay approach](../../review/last-barrel/quay/03-quay-gate.png) the sentry, floor and Rook frequently merge into one near-black band. Preserve the isolated light vocabulary and recover a middle value at the gate, around feet and along the walkable lip. For a separate 1–1 pass, investigate the original office watchdog regression and the spotted-on-exit timing before redesigning those rooms. [Pre-change regression results](../../review/level-1-2/validation/baseline.md)
