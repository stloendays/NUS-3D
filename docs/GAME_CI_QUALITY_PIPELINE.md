# NUS-3D Game CI Quality Pipeline

## What this pipeline checks

The `game-quality` job is the pull-request quality gate. It runs against the integrated M30/M31 game scene and includes:

1. **Functional regression** — M30 pigeon interaction, M31 physics props, M29 comedy copy, and M28 campus events/rewards.
2. **Real viewport rendering** — captures the live Godot viewport under Xvfb/software OpenGL for the idle/startled pigeon flock and campus props/kick reaction.
3. **Visual regression** — compares 32x18 RGB fingerprints of the four captures against reviewed reference artifacts. This is a tolerant composition/layout check, not a pixel-perfect test.
4. **Performance benchmark** — samples 180 frames after 45 warm-up frames and records average FPS, p50/p95/max frame time, peak static memory, node count, and render-object count.
5. **Artifact retention** — uploads captures, visual-diff previews, and the performance JSON report for 30 days.

The downstream **game-build** job exports Windows x64 and Linux x64 packages after the quality job succeeds.

## Visual baseline provenance

M35: the active fingerprints come from the [reviewed daylight pass](https://github.com/stloendays/NUS-3D/actions/runs/49939016303/artifacts/17063712363) at `8f76986`. In both M30 flock views and both M31 prop views the path now shows paver joints, the lawn is deeper green and the facade shadow returns. The camera layout, flock and kick remain visible. This intentional change exceeded the original color tolerance; the thresholds below have not changed. The subsequent sky trim is tested against these images. The dean review also independently samples the middle two thirds of the viewport every fourth pixel: fail above 6% near-white samples (all channels at least 250) or below 0.20 mean display luma for nap, night or storm.

The initial fingerprints were derived from successful, real Godot viewport artifacts:

- M30 artifact from workflow run [46238295088](https://github.com/stloendays/NUS-3D/actions/runs/46238295088), commit `4db3ccc6b7b1504015f4f84927b56a14b2876774` (captured on the integrated M31 scene).
- M31 artifact from workflow run [46238290753](https://github.com/stloendays/NUS-3D/actions/runs/46238290753), the same integrated commit.

The comparison downsamples each 1280x720 screenshot to 32x18 RGB samples. Current tolerances are mean absolute channel error <= 0.115 and changed-pixel ratio <= 0.42 (channel delta >= 48). The tolerance is designed to absorb small timing/animation differences while flagging major missing objects, composition changes, and UI/layout shifts.

After an intentional visual redesign, regenerate the fingerprints from newly reviewed captures:

```bash
python tools/visual_regression.py \
  --baseline godot/tests/visual_baselines.json \
  --image-dir godot/review_previews \
  --report build/visual-regression.json \
  --refresh-baseline
```

Review the updated fingerprints and source captures in the same PR. Do not refresh baselines just to silence an unexplained regression.

## Performance budgets

The CI benchmark uses the software renderer, so its FPS is a stability signal for this runner rather than a substitute for a Windows GPU benchmark. Current hard limits:

- Average FPS >= 4
- p95 frame time <= 1000 ms
- Peak static memory <= 3072 MB
- Peak scene node count <= 50,000

The full measurements are written to `godot/review_previews/performance.json`.

## Making the gate required for merges

The workflow publishes two stable check names: `game-quality` and `game-build`. In GitHub repository settings, add both as required status checks to the branch/ruleset that receives these PRs. The workflow itself creates the checks; GitHub branch protection determines whether merging is blocked until they pass.
