# GPU, Shader, and Runtime Performance Profile

Real hardware measurements collected on Godot `4.7.2` (`Forward+`, Vulkan
`1.4.312`) using the local **NVIDIA GeForce RTX 4060 Laptop GPU** at
`1280x720` (`xvfb-run` X11 capture, 60 warmup frames + 60 steady-state frames
per level).

## Test Hardware and Method

- **Engine:** Godot `4.7.2.stable` (`Forward+` renderer)
- **GPU:** NVIDIA GeForce RTX 4060 Laptop GPU (Vulkan `1.4.312`)
- **Resolution:** `1280x720` (`--audio-driver Dummy`)
- **Scenes profiled:** Level 1 (`17x17`, Set 1), Level 12 (`27x27`, Set 2),
  and Level 18 (`31x33`, Set 3 — largest maze and peak enemy density)
- **Measurements:** Corridor steady-state, Boss Arena peak view (boss + bone
  pillars + torches + ember particles), and `HeatHaze` post-process on vs. off

> Note: Xvfb lacks DRI3 hardware presentation, adding fixed X11 swap overhead
> to wall-clock FPS; draw calls, primitives, VRAM, physics step time, and
> shader deltas reflect live RTX 4060 Vulkan execution.

## Before vs. After Profiling Optimization

Initial profiling on the enlarged `27x27` and `31x33` mazes caught a real
runtime hotspot: patrolling enemies across the full maze ran 640-cell corridor
BFS and full-distance line-of-sight wall marches every 60 Hz physics tick.

Three targeted fixes were applied in `scripts/world/enemy_actor.gd` and
`scripts/world/level_controller.gd`:

1. **Cell-cached chase-only BFS:** `EnemyActor.step_actor()` runs corridor BFS
   only while chasing and caches `(from_cell, to_cell) -> next_cell` until
   either actor crosses a `4.0 m` cell boundary.
2. **Squared-distance LOS gating:** `LevelController` skips wall-stepped
   line-of-sight raycasts for enemies beyond `26 m` (`dist_sq > 676.0`).
3. **Actor LOD distance culling:** Set `visibility_range_end = 48.0 m` on
   articulated ghost/boss rig meshes and `52.0 m` on demon body meshes.

### Physics Step Time Impact (60 Hz Loop)

| Level | Maze | Enemies | Before (ms) | After (ms) | Speedup |
| --- | --- | --- | --- | --- | --- |
| S1L1 | 17x17 | 6 | 2.386 | 0.695 | 3.4x |
| S2L6 | 27x27 | 15 | 21.517 | 1.196 | 18.0x |
| S3L6 | 31x33 | 20 | 35.736 | 2.123 | 16.8x |

Even on the largest `31x33` arena with 20 demons and `Malakor`, physics stays
at `2.12 ms` (~12.7% of a `16.67 ms` 60 FPS frame budget).

## GPU Rendering, Batching, and VRAM Metrics

| Metric | S1L1 (17x17) | S2L6 (27x27) | S3L6 (31x33) |
| --- | --- | --- | --- |
| Level build time (ms) | 226.1 | 112.6 | 111.7 |
| Wall cells (1 MultiMesh draw) | 139 | 350 | 492 |
| Merged BoxShape3D colliders | 34 (-75.5%) | 99 (-71.7%) | 131 (-73.4%) |
| Scene tree nodes | 414 | 393 | 447 |
| Corridor draw calls | 29 | 29 | 30 |
| Corridor primitives | 88,978 | 91,508 | 93,266 |
| Boss arena draw calls | 79 | 57 | 57 |
| Boss arena primitives | 240,528 | 165,014 | 160,340 |
| GPU VRAM used (MB) | 76.24 | 76.53 | 76.58 |

Key GPU findings:

- **Constant corridor draw count:** Scaling from `139` to `492` walls adds
  only `+1` draw call (`29 -> 30`) because `WallMultiMesh` renders the entire
  labyrinth in a single instanced call.
- **LOD primitive savings:** Adding `visibility_range_end` to articulated rigs
  cut Boss Arena primitives by `26.8%` on S2L6 (`225,364 -> 165,014`) and
  `23.4%` on S3L6 (`209,216 -> 160,340`).
- **Flat VRAM footprint:** `HellMaterials` static mesh, material, and 128x128
  baked texture caches keep VRAM virtually constant (`76.24` to `76.58 MB`,
  `+0.34 MB` across the entire 18-level campaign).

## Shader and Audio Profiling

- **3D Surface Shaders (`hell_flame_wall`, `obsidian_floor`, `bone_pillar`):**
  Static skull relief, obsidian cracks, and bone grain are pre-baked once into
  cached `128x128` tileable `ImageTexture` masks in `HellMaterials`, leaving
  only lightweight UV scrolling and emissive flicker per fragment.
- **Screen-Space Heat Haze (`shaders/heat_haze.gdshader`):** Toggling the
  refractive `hint_screen_texture` pass on vs. off changed Boss Arena frame
  time by `<= 0.80 ms/frame` (`20.662 ms` vs `19.867 ms` on S2L6; `21.250 ms`
  vs `20.490 ms` on S3L6; `+1..2` draw calls).
- **Dynamic Lighting:** Capping arena `OmniLight3D` torches to
  `MAX_ARENA_LIGHTS = 3` with `shadow_enabled = false` and `24 m` distance fade
  eliminates dynamic shadow-map passes.
- **Procedural Audio (`SoundBank.prewarm`):** Full Set 1 LUT prewarm using the
  1024-entry sine table completes in `81.9 ms` at level load.
