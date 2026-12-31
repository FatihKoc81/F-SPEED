# F-SPEED 8.9.0 / 106 — original car quality pass

Dedicated branch `chatgpt/f-speed-araba-kalite`. Base was the requested Claude correction
`e3c8ca4d5d3939d3709d5f204b623d8413f39c01`, then its one home-only successor
`9c29b86d4f9188ed80e87a4da0baaecfd0905a14` was used as the parent to preserve
the newest home image and exact matching hitboxes. Its image blob
`b5ea1400f051ff5b98417b8e8ec86e869e5f2471` remains byte-identical. No change to
the home image or opening layout in the new branch. All 22 car IDs, classes,
stats, costs, saved ownership and selection remain; package
`com.fatihkoc.fspeed`, version 8.9.0/code 106 unchanged.

## Implemented

- Twenty-two individually authored original body profiles (cab position, cabin rise
  and width, roof, waist, nose and tail taper, shoulder). More substantial closed
  bumper caps, rim arches following actual axle offsets, including three-axle
  models. All cars now render using this own continuous loft instead of legacy
  contracted/CC-BY import files based on recognizable real cars. Legacy files are
  retained in the source tree; no car entry is deleted.
- Twelve GT rivals retain their physical AI and grid sponsors, six original base
  families with two different trim/shape variants each. Player's selected saved
  vehicle/controls and all career modes remain.
- Three selectable per-car paint finishes **PARLAK / METALİK / SEDEFLİ** with
  separate lacquer roughness, metallic, micro-flake, view-angle pearlescent
  tint and per-car persistence; existing colors/liveries are undisturbed.
- PBR paint reflects the existing environment and studio HDR sky lights; GT forest
  canopy effect remains approximate and High-only static track probes remain.
  No real-time ray tracing promise.
- Semi-transparent tinted cabin glass, full driver seat/dash geometry for player
  and garage, reduced seat/helmet silhouette on near AI Medium/High. Existing
  emissive light paths now have distinct inset headlamp housings and smooth rear
  brake response; shader adds subtle bonnet, door, boot and handle joints and AO.
- All rims are original generated 3D spoke families with configurable metallic
  color; sidewall band/lettering ("KELVION") is generated via an authored 5x7
  bitmap ring, visible Medium/High. Brake disc has procedural brushed/drilled
  metal pattern and colored caliper, new detailed rim fasteners.
- Three actual near/medium/far meshes for each AI car; distances by quality,
  lower far tessellation and shader detail, near-only extra geometry, simpler
  distant wheel faces. Bounded 48-entry body mesh cache reduces repeated lofts.
- Garage-only soft studio backdrop, highlight strips, floor rings and closer
  camera framing with slow rotation; no change to the separate home drawing.
  Existing studio environment and control interactions retained. Original
  generated card silhouettes are shown rather than the old identifiable thumbnails.
- Controlled race effects: near-only drift smoke on Medium/High, dry verge dust
  from rear tyres, existing tyre marks, existing nitro flames capped by nearby
  view/quality, and water spray distance-gated. Existing engine audio retained.
- Same package, version, permissions and export signing setting. Recognizable
  legacy imported vehicle GLBs, rim files and catalog car cards are excluded from
  new exported resources; archived sources remain. No main, keys, Secrets,
  Play Console, advertisements, IAP, payments or deletion operations.

## Assets and provenance

| Type | Source |
|------|--------|
| New 22 body profiles, 12 GT variants, shape generator, wheel/rim geometry, tire pattern and lettering, paint/brake/studio shaders, catalog illustrations, headlights/cabin/driver geometry | Own FK GAME procedural assets; no extracted real-car model, logo or decal |
| Existing world textures, HDR sky, trees, rock | Original project source records, Poly Haven/ambientCG CC0, see `godot/assets/dunya/KAYNAKLAR.md` |
| Existing engine/rain/wind/tyre effects, existing music | Project authored synthesis (`araclar/ses/ses.py`, `godot/tools/make_music.py`), no borrowed recordings or new music |
| Existing fonts | Barlow Condensed, SIL OFL |
| Legacy model/rim/card GLBs and images | Their original licenses remain recorded in `godot/assets/cars/CREDITS.md`; not used for new active model/thumbnail path or packed |
| Original owner's homepage image and other pre-existing identity artwork | Preserved at specific user direction; no new art or ownership claim on any inherited artwork |

## Verification

Godot 4.8 headless editor source import succeeded. Normal actual MainMenu
and Race scenes, isolated local save directories. Low: 41 successful assertions,
including actual garage selection/render-node creation for **all 22** cars,
4/6-wheel axes, 22 distinct authored geometry forms, actual metallic/pearlescent
selection and save read-back, garage backdrop entry/exit, and 12 real GT opponents.
Medium and High: 18 successful assertions each. All three runs passed with
**77 successful assertions, zero failed**; six-second physics simulations moved
all twelve rivals and the player, with genuine three-LOD mesh swaps configured,
detailed wheels/driver silhouette/tinted cabin/paint and brake emissive bound.
Some Low runs emitted pre-existing style shutdown warnings (four ObjectDB
instances / two resources); test exit 0. Headless mode is not GPU rendering.

```sh
XDG_DATA_HOME=/tmp/fspeed-quality-low QA_FULL=1 QA_QUALITY=0 godot --headless --fixed-fps 60 --path godot res://tools/car_quality_validation.tscn
# Repeat with QA_FULL=0 and QA_QUALITY=1/2 for Medium/High.
godot --headless --path godot --export-pack "Google Play" /tmp/FSPEED-890-original-cars.pck
```

There is no physical Android, emulator, SDK/export template or available
GPU/Xvfb on the local workspace. No APK/AAB, real-device FPS or GPU visual
claim is made. The independent branch-restricted read-only free standard
public CI job renders actual before/after garage and race (same scene, selected
car and weather), using software Vulkan, without signing, credentials, uploading
to Play or storing charged artifacts. Its genuine four screenshots are
transferred only as checked JPEG byte chunks in job logs. Software rendering
results do not establish Android performance. No racing pose screenshots are
manufactured from SVG or mockups, and no 30/60 FPS promise is made.

Unsigned local resource export result: 187,142,616 bytes, SHA-256
`23c6107c6d8497c2acfb9e7a143c24e2733041d0b719244b6df3f042fbade443`.
Export entries inspected: 492, nine required world JSON files, home image and
new brake/tire shaders present; no legacy car/rim/card assets or tools.

The inherited long `--script res://scripts/validate_scenes.gd` standalone
entry still reports autoload compile errors (`GameState` in track/car) on the
local Godot 4.8 executable. Its old GLB-specific assertions were updated to
the original model criterion, but no successful full legacy suite is claimed.
Use the successful normal-scene `car_quality_validation.tscn` entry above.
