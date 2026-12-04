# Bridge timing and windlass input

Godot 4.7.2 rendered the frozen build at commit `a3d4e87` with Metal Forward+ at 1120 × 700. The harness sent the mapped movement and action inputs from the authored landfall.

## Gallery watch

| Input route | Result |
|---|---|
| Advance from the bridge pocket and walk through the service span | Sampled gallery awareness peaked at 0.0. Rook reached the dispatch side with zero captures. [Route and trace](bridge-safe/run.json) · [View from the pocket](bridge-safe/09-watch-from-bridge-pocket.png) |
| Wait 144 physics ticks in the pocket, follow the same line and stop on the exposed span | At X 14.337, Y 1.678, Z −1.963 the gallery watch reached 1.0 awareness and entered CHASE. It took 450 ticks on the span to confirm Rook. Rook escaped to the dispatch side with zero captures. [Route and trace](bridge-exposed/run.json) · [Confirmation frame](bridge-exposed/10-gallery-watch-confirmed.png) |

A first rendered late trial timed out after 360 ticks on the span with no confirmed detection. The longer trial retained the same movement and waited up to 540 ticks. [Short trial](bridge-exposed-360-ticks/run.json)

An earlier headless timing sweep ran 66 variants through the span. Twelve trial traces registered nonzero awareness and seven reached full awareness. All reached the dispatch side and none recorded a capture. The sweep preceded the last camera and visual freeze. [Timing sweep](bridge-timing-sweep.json)

## Airborne windlass interaction

Pressing E while airborne at Y 2.122 kept Rook in the pending dispatch phase with movement unlocked. Rook landed at Y 1.679 and a new E press started the basket. Kit’s receiving lamp appeared in the completed phase. [Airborne E frame](airborne-dispatch/14-airborne-interaction.png) · [Grounded E frame](airborne-dispatch/16-grounded-send.png) · [Route and trace](airborne-dispatch/run.json)

The saved assertions include the ground contact, phase, input lock and delivery states. [Validation assertions](bridge-and-windlass-checks.json)
