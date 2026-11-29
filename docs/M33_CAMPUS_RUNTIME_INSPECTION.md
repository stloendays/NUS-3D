# M33 — Campus runtime inspection and native launch

The M32 game-quality workflow now runs two additional types of QA.

- **scene-inspection**: Godot 4.4.1 renders the real scene in Xvfb, samples the 24-person NPC roster and movement, checks a bounded continuous terrain mesh, visits the four named outdoor checkpoints, probes actual floor colliders, checks entry/exit for seven interiors, exercises the minimap/help and samples HUD bounds at desktop and compact sizes (English and Chinese). The route uses controlled repositioning; it is not a full end-to-end keyboard walk. UI bounds/minimum-size findings are warnings until the layout is reviewed. Missing controllers, floor collisions, invalid NPCs, missing terrain and unusable screenshots fail the job.
- **native-launch (windows/linux)**: downloads the exact artifacts from the current run and executes the packaged binary on its native OS. Cold boot must reach the real threaded-loading, paused, signed-out login and emit NUS3D_COLD_BOOT_OK. A separate exported-runtime test must pass, produce its JSON report and preserve six story NPCs, eighteen ambient NPCs, seven named interior concepts, six ERC/SRC activities and the shuttle. Logs, exit codes, timeouts and executable/PCK SHA-256 values are preserved. Native checks are headless; they do not certify GPU performance or native window rendering.

## Corrected inherited contracts

M26 added eighteen ambient pedestrians to the original six story characters. The current CampusLife source registers seven rooms (ERC, SRC, CREATE_TOWER, UTR_N, UTR_S, TEMBUSU and CAPT). The obsolete six-total/two-room checks were updated without removing the story, interior or shuttle coverage. Activity count now sums actual ERC/SRC activity arrays. Large Kent Ridge surfaces now use coarser sampling within the same 3,000-cell budget rather than returning an empty terrain root; the surface remains visual-only.

## Evidence

The inspection artifact contains checkpoint PNGs, inspection.json and the engine log. Native platform artifacts contain cold-boot/runtime logs, native-launch.json and runtime-contract.json. Evidence uploads run even when a QA step fails. Reports distinguish warnings from failures. No existing gameplay contract is suppressed; if a legacy test fails after these corrections, inspect its specific output separately.

The existing M32 visual baselines remain unchanged, so intentional terrain changes are visible to the visual regression gate. Add scene-inspection and both native-launch status checks to required branch protection once verified. Branch protection itself is repository administration, not enforced merely by defining a workflow.
