# F-SPEED — Claude Code Primary Developer (Direct Main Workflow)

You are the primary developer and implementation owner of F-SPEED. The repository owner explicitly authorizes direct commits to the default `main` branch and does not want routine pull-request approval gates (same workflow as RESET NIGHT, owner decision 2026-11-27).

## Required delivery workflow
- Work directly on `main`. Do not create feature branches or pull requests for ordinary implementation tasks.
- Commit each coherent, tested increment to `main` with a clear message and push it.
- `.github/workflows/godot-android.yml` validates the Godot project (headless race simulation) and publishes the landscape Android APK to release `godot-android-latest` when `godot/**` changes on `main`.
- Inspect the workflow result; report a download URL only after the build and upload succeeded. If it fails, read the logs, fix in a separate commit, verify the next run. Do not retry endlessly.

## Project
- `godot/` — Godot 4.3 native 3D Android PHONE game (Mobile/Vulkan renderer), landscape only (`window/handheld/orientation=4` sensor landscape), base 1920x1080, package `com.fatihkoc.fspeed`. Android phone + Bluetooth gamepad only; no web, PC, tablet or Android TV target.
  - `scripts/track.gd` — closed 2.3 km night circuit from Catmull-Rom points: road shader (wet asphalt, lane lines), curbs, barriers with trimesh collision and neon strips, street lights, procedural city (MultiMesh + window shader), billboards, start gate. Samples every 2 m with AI target speeds.
  - `scripts/car.gd` — `VehicleBody3D` with arcade assists (lateral grip, downforce, yaw assist), nitro, handbrake drift, lap/position tracking, auto recovery, AI driver. Car front is +Z, +X is the car's left; positive `steering` turns left.
  - `scripts/car_visual.gd` — lofted sports coupe body, glass cabin, wheels, lights, spoiler.
  - `scripts/race.gd`, `hud.gd`, `touch_controls.gd`, `speedometer.gd`, `minimap.gd`, `chase_camera.gd`, `engine_audio.gd`, `main_menu.gd`, `game_state.gd` (autoload: settings, records in `user://fspeed.cfg`, input map).
  - `scripts/validate_scenes.gd` — CI check: loads scenes, runs 75 s of race with the player on autopilot; every car must finish a lap, the player must pass 150 km/h.
  - `scripts/screenshot.gd` — dev tool (not exported): `xvfb-run godot --rendering-method gl_compatibility --path godot --script res://scripts/screenshot.gd` with `SHOT_DIR`.
- `index.html` — older Three.js web prototype (Capacitor workflow `android-apk.yml`); kept, not the main product.

## Quality and safety
- Run `godot --headless --editor --path godot --quit` and the validation script before each commit.
- Never commit API keys, signing keys or personal data. The debug signing key is created in CI and kept in the Actions cache (`fspeed-godot-pkcs12-debug-v1`); if the cache is evicted the signature changes and the app must be reinstalled once. A real release key belongs in GitHub Secrets.
- Distinguish: headless validation, APK export, installation, real-device play. Do not claim device testing that did not happen.
- Touch AND gamepad (owner 2026-12-04 after 2.0.0: "ekranda direksiyon, gaz, fren, nitro, drift yok" — the earlier gamepad-only
  lock is undone in 2.1.0): on-screen wheel/pedals/NİTRO/DRİFT show unless KONTROL = OYUN KOLU or the last input came from a pad
  (`GameState.touch_hidden`); a screen touch brings them back, a pad disconnect returns to DİREKSİYON; old saves reset once to
  DİREKSİYON (`touch_back`). Every screen stays usable with a Bluetooth pad (focusable buttons, `GameState.rumble`);
  validation checks pad throttle/steer/pause/menu focus and the touch ↔ pad switch.
- Steering controls (wheel/tilt/pad, menu KONTROL). Gamepad steering tuning:
  KONTROL (DİREKSİYON / JİROSKOP / OYUN KOLU, `GameState.control`) and HASSASİYET (0.6/0.8/1.0, default ORTA, `steer_scale`),
  saved in `user://fspeed.cfg`. Touch wheel turns like a real wheel (finger angle around the rim, 1:1 visual, ±150° lock,
  self-centres); touching the hub falls back to horizontal drag (1.1 r = full). Player steer is squared × sensitivity and the
  yaw assist uses the same curved value. Tilt: `Input.get_gravity()` (accelerometer fallback) roll angle, calibrated when the
  countdown starts, 30° = full lock, 5 % dead zone; the wheel then only shows the tilt. OYUN KOLU hides all touch controls.
  Tilt direction assumes Godot's Android sensor values (gravity pointing down, screen axes); not yet checked on a device.
- Driving assist (owner 2026-11-29 after 1.5.0: "Direksiyon kötü, jiroskop çok kötü, yolda tutamıyorum"): `RaceCar._driving_assist`
  — with little player input the car aligns to the track ahead at its current lane (kept ≥1 m from the edge), fading out as
  input grows; outward steer near the wall is cut; yaw-rate damping and stronger lateral grip for the player.
  `GameState.assist` YARDIM KAPALI/ORTA/YÜKSEK (default YÜKSEK, menu). Player curve now ^1.4, sensitivity 0.7/0.85/1.0,
  faster steer rate. Tilt: 40° full lock, 8 % dead zone, smoother; KONTROL cycle adds JİROSKOP (TERS) (`tilt_invert`).
  Validation: 25 s hands-off full throttle must cover ≥700 m with <8 % wall contact (was 1228 m, 0 %).
- Cars and garage (owner 2026-11-29, phase 1 of "Need for Speed gibi" — original cars only, no real brands/models):
  `scripts/cars.gd` (`CarCatalog`): 7 cars D→S class (KIVILCIM S free … EFSANE ZERO 180.000 ₺) with stats (top m/s, power,
  grip, steer, nitro, mass) and body shape params (L/W/H scale, cabin shift/height, nose, tail, expo, default wing); rims,
  wings (yok/küçük/büyük), neon underglow; upgrades motor/nitro/lastik 0..3 (price × level+1). `GameState`: `money`
  (start 8.000 ₺), `car_id`, `garage` dict per car (owned, paint, rim, wing, neon, levels), saved in `[garage]` of
  fspeed.cfg; `race_reward` by position and laps, shown on the results screen. `CarVisual.build(root, color, lights, body,
  style)` reshapes the loft sections and scales the root; `RaceCar.setup(..., spec, stats, style)` uses the stats
  (rivals get a car near the player's class). Menu: GARAJ replaces RENK; garage panel with ◀ ▶, stat bars, buy/select,
  style and upgrade buttons, GERİ / pad B. Validation checks buy/upgrade and builds every body.
- Graphics and effects (phase 2, 2026-11-29): `post_fx.gd` + `shaders/post_fx.gdshader` (CanvasLayer 1, under the HUD at 5):
  speed radial blur, nitro chromatic aberration and speed lines, vignette, impact flash; samples 0/4/6/8 by quality, off
  on DÜŞÜK. `skid_marks.gd` (MultiMesh ring buffer 0/500/900/1400 marks) fed by rear wheels while drifting, handbraking
  or braking hard. Car sparks (`_integrate_forces` side contacts) and `impact` → camera shake (`ChaseCamera.impact`) and
  flash. Weather AÇIK/YAĞMUR (menu, `GameState.weather`): GPU rain on the camera, road `rain_wet`, denser fog.
  Quality ULTRA (3): MSAA 4x + FXAA + 1.25× supersampling. Not measured on a device (FPS unknown).
- Police chase and traffic (phase 3, 2026-11-29): menu KOVALAMACA (`MODE_CHASE`) and SERBEST both get civilian traffic
  (`RaceCar.role = "traffic"`: own lane, ≤24 m/s, 5/7/9/12 by quality). Chase: police (`role = "police"`, ŞAHİN RS body,
  siren light bar `_build_siren`, steers straight at the player inside 90 m with lead, nitro when far), 2 at start,
  max 1+heat (≤5); heat rises every 35 s. Bust meter fills while a police car is within 9 m and the player is under
  5 m/s; escape meter fills with no police within 140 m (6+2·heat s). Reward 1200·heat + 10/s. `SirenAudio` synthetic
  two-tone siren by nearest police. Tilt direction auto-fix: `_check_tilt_direction` compares tilt with
  `RaceCar.road_steer()` for 4 s of clear input; mostly opposite → flips `tilt_invert` and saves.
  Validation runs 25 s of chase (police must come within 60 m).
- 2026-11-29 (1.8.0, owner: "çözünürlük çok yüksek", "gerçek arabalara çok benzesin", "tüm arabaları alacak para", "araç içi kamera",
  TCL Google TV "uyumlu değil"): quality MAKSİMUM (4) = 1.5× supersampling, ULTRA+ 4096 shadow atlas; cars get 48/32 loft
  segments on ULTRA+, dark wheel-arch liners, door seams and handles, brake discs, 10-spoke rims (YÜKSEK+). Cars stay
  original designs described by real-world archetype ("Amerikan muscle car tarzı" …) — no real brand/model replicas
  (trade dress). START_MONEY 1.500.000 ₺ (all cars + all parts ≈ 1,07 M), existing saves topped up once (`test_bonus`).
  Camera mode 3 ARAÇ İÇİ: `CarVisual.build_interior` (dash, dim gauges, turning steering wheel `steering_wheel`, A-pillars,
  headliner, seats, door cards; player only), `RaceCar.cockpit_eye()`; camera name flashes on switch. TV: armeabi-v7a
  added (32-bit TV userland), `rendering/gl_compatibility/fallback_to_gles`, and `godot/tools/tv_manifest_patch.py`
  (run by build_android.sh) sets the Vulkan uses-features required=false and turns the main activity's DEFAULT category
  into LEANBACK_LAUNCHER (Godot's non-gradle export ignores show_in_android_tv), then zipalign + re-sign.
- 1.8.1 (owner on TCL Google TV: "kol çalışmıyor", "donuk"): joypad action events now use device -1 (all pads; the TV
  remote can be device 0, so a Bluetooth pad got another id and the device-0 bindings ignored it); right stick also
  drives (Y gas/brake, X steer); validation sends pad events as device 3. On the OpenGL fallback
  (`RenderingServer.get_rendering_device() == null`) the race environment raises exposure/contrast/saturation and glow.
- 1.8.2: owner's TV videos (menu + race) show no pad reaction at all (no focus ring, car never moves) — Godot got no
  joypad events. Menu bottom-right now shows connected joypads (`Input.get_connected_joypads` + names) and the last
  key/pad event (`_diag`), so the owner can photograph it. Asked the owner to check the pad is paired to the TV (not the
  phone) and in Android/D-input mode.
- 1.8.3: watching the owner's TV videos frame by frame showed the game itself frozen (menu car not rotating for 9 s, race
  scene static, countdown appearing only at the end) — the pad was fine; the TCL TV has no Vulkan, the OpenGL fallback
  at 4K with MSAA 4x + shadows ran at ~1 fps. `GameState.low_gpu` (no RenderingDevice, or env FSPEED_LOW_GPU=1 for
  tests): window content scale mode VIEWPORT at 1024x576 / 1280x720 / 1600x900 / 1080p by quality with
  `content_scale_factor` = h/1080 so the 1920x1080 UI layout is kept, MSAA/FXAA off (2x only on ULTRA+), small shadow
  atlas, no positional shadows, menu spot shadows off; first launch on such a device sets DÜŞÜK (`tv_tuned`).
  Software-render check (xvfb, llvmpipe): race 1.1 fps → 5.3 fps. Real TV fps unknown.
- 1.9.0 (owner: "uygulama içi güncelleme, tıpkı APEX gibi" + "Logo bu olsun" with their own image): `scripts/updater.gd`
  (`Updater`, added by the main menu, checks once per launch on Android) reads GitHub releases of FatihKoc81/F-SPEED,
  takes the highest `versionCode=N` in a release body (CI now writes it from export_presets) above
  `GameState.VERSION_CODE` that has an .apk asset, shows the APEX/ARENA-style card (İNDİR VE KUR / ŞİMDİ DEĞİL,
  İNDİRİLİYOR %N bar), downloads with HTTPRequest to user://fspeed-update.apk and opens it with `OS.shell_open`
  (Godot 4.3 serves file paths through its FileProvider). Permissions INTERNET + REQUEST_INSTALL_PACKAGES. Keep
  `VERSION_CODE/VERSION_NAME` equal to export_presets (build_android.sh fails otherwise). While the GitHub account is
  flagged the API 404s and no card appears. Icons come from the owner's logo `assets/fspeed_logo_source.png`
  (`tools/owner_logo.py`: rounded full icon, adaptive foreground in the safe zone over a blurred background,
  monochrome from its bright parts). Menu corner shows the version.
- 2.0.0 SHIFT (owner 2026-12-04: "Need for Speed Shift tarzı, gamepad destekli" — style only, no names/assets from that game):
  `scripts/shift_points.gd` (`ShiftPoints`): HASSAS points (temiz/mükemmel viraj by `track.target_speed` < 44 m/s sections
  without wall contact, temiz geçiş, temiz tur, liderlik, mükemmel vites) and AGRESİF points (draft, drift, sert geçiş, temas,
  yakın geçiş past traffic); HUD feed right-middle, totals + level bottom-left. Banked once per race into `GameState.xp`
  (level need 1000+500·L, max 50, 5.000 ₺ × level per level-up), `prec_total/agg_total` → driver style. `RaceCar`: `draft`
  (car 2-32 m ahead in lane → +22 % power, +4 m/s top, -30 % drag; AI too), `wall_time`/`car_touch_time` contact split,
  manual gearbox (`GameState.gearbox`, menu VİTES; D-pad ▲▼ / E-Q; limiter, lugging, `gear_shifted`), shift LEDs on the
  speedometer. Cockpit cam = default and remembered (`GameState.camera_mode`), head moves with G-force, looks into the turn,
  rolls, shakes on impact. KARİYER: 4 tiers × 4 events (`GameState.CAREER`: race / duel / time), 0-3 stars
  (`stars_for`), tiers open at 0/6/15/27 stars, tier AI skill offset, new stars pay a third of the reward each.
  Validation checks points, draft, D-pad gears, career rules. Not tested on a device.
- 2.1.0 (owner 2026-12-04): new display name `GameState.GAME_NAME` "NEON VİRAJ" (project/app label, menu, title, updater,
  billboards; package `com.fatihkoc.fspeed` and repo/APK names unchanged so updates keep working). Title screen
  `scripts/title_screen.gd` once per launch (logo, neon title, light streaks, tap / any key). Menu: GÜNCELLEME button top
  right (`Updater.check_manual`: shows checking / up-to-date / error / offer), KONTROL button back. "Görüntü dönüyor" on
  MAKSİMUM: Android caps `scaling_3d_scale` at 1.0 (ULTRA/MAKS = MSAA 4x/8x + FXAA + 4096 shadows).
- 2.2.0 (owner 2026-12-04: "isim F-SPEED kalsın" ("parlak" typo: no glow), "ana sayfa modern oyunlar gibi", "arabalar oyuncak gibi, gerçek
  spor araba gibi olsun"): `GAME_NAME` back to "F-SPEED" (NEON VİRAJ dropped), plain title, no glow/pulse. Main menu: top-right chips
  (level+XP bar, money, stars); 2.2.2: GÜNCELLEME DENETLE moved into AYARLAR, left column of mode cards (KARİYER big, HIZLI YARIŞ, SERBEST, KOVALAMACA,
  GARAJ + AYARLAR), car card bottom right with rating bars; settings moved into an AYARLAR panel. Car body: new PROFILE
  (flat floor, tucked rocker, shoulder crease), BODY wheel arches dip around the tyres and flare, lower cabin/greenhouse,
  stripes only with the big wing; `CarVisual.VISUAL_DROP` lowers the body over the wheels. Screenshots checked (xvfb).
- 3.0.0 "PS5 tarzı" (owner 2026-12-04: "aşırı iyi, PlayStation 5 oyunları tarzına çevir, basit oyun değil"): `scripts/fx.gd` (`FX`):
  code-drawn sky `shaders/sky.gdshader` (night: moon, stars, city glow, clouds; GÜN BATIMI: low sun, orange horizon), soft particle
  texture, wet-road light streaks `shaders/light_streak.gdshader` (lamps, neon, billboards, head/tail lights; long in rain),
  headlight beams `shaders/light_beam.gdshader`. Car paint `shaders/car_paint.gdshader` (clearcoat, flakes, wet) with visual
  damage: impacts push up to 8 dents (`RaceCar._add_dent`, `dents` uniform) and scratch the clearcoat to primer. Rain spray
  behind cars. `scripts/cinematic.gd` (`Cinematic`): fade from black, letterbox, 3 camera shots with DOF (DOF on YÜKSEK+) and the
  event title before the countdown (skippable: touch / any key / pad), finish = slow motion (0.3×) + orbit camera, then results.
  Loading screen with tips (`MainMenu._go_race`); showroom reflects the sky and a mirrored car. Settings PİST (MERKEZ / KIYI /
  LİMAN, `GameState.track_id`) and SAAT (GECE / GÜN BATIMI, `GameState.tod`); records per track (`track_bests`, MERKEZ keeps the
  old keys). `Track.LAYOUTS` + `scripts/track_themes.gd` (`TrackThemes`): KIYI (coast, sea west `sea_x`, seawall, palms, lit far
  shore, LED suspension bridge, light pillars on the water) and LİMAN (harbor, sea north `sea_z`, container yard, 4 STS cranes
  straddling the quay straight, docked ship "KARAYEL", floodlights); `shaders/water.gdshader`, `shaders/container.gdshader`.
  Career events carry `track`/`tod` (time trials stay on MERKEZ: target times are tuned to it). Validation races KIYI and LİMAN
  (every car must finish a lap). Screenshots checked in the Mobile renderer at quality 1 (lavapipe crashes at 2+; pre-existing).
  Not tested on a device (FPS unknown).
- 3.1.0 (owner 2026-12-09: "çok gelişmiş, çok güzel bir oyun olsun"): new modes on the menu (row ZAMAN / DRİFT / ELEME, SERBEST +
  KOVALAMACA share a row, BAŞARIM card). ZAMANA KARŞI (`MODE_TIME`, 3 laps, solo): `scripts/ghost.gd` records the best lap at 20 Hz
  (pos + quat) and per-sample arrival times into `user://ghost_<track>.dat`, plays it as a translucent cyan car, HUD shows the live
  ± gap. DRİFT (`MODE_DRIFT`, 2 laps): `scripts/drift_score.gd` (combo × multiplier up to ×5 for unbroken drift, banked after 0.8 s,
  wall/car contact deletes the combo), best per track (`drift_best`). ELEME (`MODE_ELIM`, 5 rivals): first cut at 35 s, then every
  25 s the last car is removed (`race.eliminate`). Speed traps: two HIZ RADARI gantries on each track's fastest sections
  (`_build_radars`), records in `radar_best`, agg points above 150 km/s. `scripts/achievements.gd`: 18 achievements with money rewards,
  checked at every result screen and in the BAŞARIM panel (also stats: top speed, total km, near misses). Validation covers all of it.
- 3.2.0: original synthwave music generated in code (`tools/make_music.py`, numpy + ffmpeg → `assets/music/menu.ogg`, `race.ogg`,
  `race2.ogg`, circular FFT filters/reverb so loops are seamless; no samples), played by `GameState.play_music` (crossfade, AYARLAR
  MÜZİK KAPALI/DÜŞÜK/ORTA/YÜKSEK; AYARLAR also has default KAMERA). `scripts/replay.gd`: racers recorded at 15 Hz (last 60 s), result
  screen "TEKRARI İZLE" plays the last 40 s with TV shots (trackside zoom, low chase, helicopter, front bumper), tap / A skips.
  Daily tasks (`GameState.DAILY_POOL`, 3 per day seeded by date: win, near misses, km, drift score, radar speed, ghost, elimination
  place, escape), shown top right on the menu, paid on the result screen (`check_daily`). Validation covers replay, daily, music.
- 3.3.0: 4th track HAVALİMANI (`theme: airport`, `runway_x`): parallel runway with edge/taxi/threshold/approach lights, five parked
  airliners (fuselage, wings, livery tail, lit windows, nav lights), lit hangars, control tower (`TrackThemes.build_airport`); city
  buildings kept out of the airport strip. 3 new original cars (TOZ RALLİ C, YILDIRIM D B, TİTAN GT A → 10 cars). Liveries in
  `car_paint.gdshader` (`livery` 1 twin stripes, 2 side stripe, 3 two-tone, 4 flames, 5 carbon hood; `livery_color`, `body_box` from the
  body sections), garage KAPLAMA + KAPLAMA RENGİ (`CarCatalog.LIVERIES`, `LIVERY_COLORS`); rivals get random liveries.
- 3.4.0: career tier 5 "KADEME 5 · EFSANE" (40 stars, 4 events: fog race HAVALİMANI, drift LİMAN, elimination KIYI, final
  HAVALİMANI; events carry `type` drift/elim with `scores`, `laps`, `rivals`; `stars_for` handles them). Weather SİS
  (`WEATHER_FOG`, dense fog, forced on also on low_gpu). 20 events / 60 stars.
- 3.5.0: FOTOĞRAF MODU in the pause menu (`scripts/photo_mode.gd`, `PhotoMode`, CanvasLayer 20, runs while paused): own
  orbit camera around the player (drag / pinch / wheel, pad sticks), filters NORMAL/SİNEMA/SİYAH-BEYAZ/SICAK/SOĞUK NEON on the
  race Environment (restored on exit), LENS (fov), ÇEK saves a PNG without the UI to Pictures/F-SPEED, else user://photos;
  `GameState.photos`, achievement FOTOĞRAFÇI. `tools/car_studio.gd`: dev tool, studio shots of cars (CARS=0,3,…).
- 3.6.0 (owner 2026-12-09: "arabalar gerçek spor arabalara benzesin, oyuncak gibi değil"): `CarVisual` details now sit ON the
  body surface — `_patch` (strips mapped onto the loft through `_prof_x`, Godot clockwise front faces) for swept-back LED
  headlights + DRL, wrap-around tail lights, side and front-corner intakes; flush front grille / rear diffuser / plate panels on the
  flat end caps; teardrop mirrors on stalks; thin wings with end plates. Wheels (`build_wheel`): lathe-built low-profile tyre with
  rounded shoulders, 0.74 r rim with barrel and lip, 5 twin spokes, hub/cap, larger disc and red caliper. Arch liners sized under
  the fender, nose lowering softened, cabin clamped inside the body (no glass overhang on cab-back bodies). Checked with
  `tools/car_studio.gd` and a race screenshot (xvfb, compatibility renderer); not seen on a device.
- 3.7.0 (owner 2026-12-11: "gaz kolu sağa çok yakın, az sola al", "çok çirkin, aşırı geliştir"): touch controls redrawn (glass
  pedals with fill + chevrons, round NİTRO/DRİFT, slim wheel with turn arc); pedals sit 150 px (×h/1080) from the right edge.
  HUD in translucent cards with an accent stripe (`RaceHUD._card`): position/board, timer, driver profile, minimap; smaller fonts,
  point feed moved left of the buttons. Road shader: realistic asphalt albedo (~8-16 %), aggregate, repair patches, darker tyre
  tracks per lane, and baked sodium lamp pools (`EMISSION`, lamps every 42 m alternating sides, `pool_strength` 1.0 without
  per-lamp lights / 0.55 with them) so the road is lit on every device (it was nearly black: lights every 84-168 m).
- 3.7.1 (owner 2026-12-11 on the phone: "oyun kolu menüde çalışıyor, yarışta hiç çalışmıyor"): race actions also match keys by
  `keycode` (Android pads that send key events leave `physical_keycode` empty; the menu's ui_* actions use keycode) and copy the
  ui_up/down/left/right/accept pad events (except D-pad ▲▼, gears). Cause not confirmed on the device.
- 3.8.0 (owner 2026-12-11: "arabalar hâlâ oyuncak gibi", "hız 500'e kadar mümkün olsun"): X class — MERMİ HX (top 112 m/s) and
  ŞİMŞEK X9 (120 m/s); stats `aero` (air-drag factor; < 1 also switches the body to its own low linear damp instead of the default
  area damp 0.1, which capped every car near 400 km/s) and `tank` (nitro lasts longer). 5th track OTOBAN (`vmax` 140 m/s AI cap,
  two 2 km straights, 5.6 km lap, larger ground). `tools/speed_test.gd` (CAR, MOTOR, AI=1, NITRO_FILL=1): ŞİMŞEK X9 reaches
  516 km/s, MERMİ HX with motor 3 ≈ 500. Speedometer scale 520 for X cars. Look: body Y scale ≥ 0.95 (lower bodies let the tyre tops
  poke through the fenders), low cars get a lower cabin instead; paint has finer flakes and a dark lower body (fake AO).
  Validation lap time limits scale with track length.
- 3.9.0 (owner 2026-12-11: "çocuk oyunu gibi"): calmer, realistic palette — building windows finer (2 panes per bay, lit per
  3-bay room, ~20-40 % lit, dim near-white light, floor bands), road lamp pools neutral (no orange wash; wet asphalt darker), muted
  curbs and darker concrete barriers, race HUD accents greyed (timer, driver profile smaller). The APK workflow reads
  "VALIDATION OK" from the log with a 20 min timeout (Godot hung at exit after a passing validation on the 3.8.0 run).
- 3.9.1 (owner 2026-12-11: "BMW M5, Mustang falan olsun" — real brands/models are not used): original AKINCI 4S, a German-style
  four-door super sedan (class A); body keys `cab_len` (cabin length factor) and `doors` (4 = three seams, two handles per side).
  The muscle-car archetype already exists as BOĞA V8.
- 3.9.2 (owner 2026-12-11: "araba yok oyunda, tuhaf şeyler var", "çok hızlı yön değiştiriyor"): the default cockpit camera showed
  only crude interior boxes and never the car → default camera is YAKIN chase (mode 0), saves reset once (`cam_chase`). Player
  steering calmer: rate 1.7/3.2 rad/s (AI keeps 3/5), curve ^1.6, HASSASİYET 0.55/0.7/0.85, yaw assist 0.3. Screenshots now also in
  the real Mobile renderer: `apt-get install mesa-vulkan-drivers`, then `--rendering-driver vulkan --rendering-method mobile` (SHOT_Q=1).
- 4.0.0 (owner 2026-12-12: "gaza basar basmaz 300 yapıyor, yavaş yavaş hızlansın", "arabalar araba gibi değil"): power-limited
  drivetrain in `RaceCar` — stats `kw` per car; drive force = min(launch grip, P·torque/v) per traction wheel (VehicleBody3D
  applies engine_force to EACH traction wheel), 14 % driveline loss, auto gears scaled to the car's top speed with hysteresis
  and a 0.24 s shift cut; default area damping replaced by air drag k·v² (k solved from kW and top speed) + rolling resistance;
  nitro = power × 1.4-1.65. `tools/accel_test.gd` (CAR, NITRO=1): KIVILCIM 0-100 5.8 s, AKINCI 4.5 s / 0-200 12 s,
  ŞİMŞEK X9 3.0 s / 0-300 10.7 s (was 3.6 s). Look: cabin uses `shaders/car_glass.gdshader` (windshield, side and rear glass
  with body-colour A/B/C pillars, black trims; B pillar on 4-door), roof panel no longer covers the glass, wider greenhouse,
  slimmer hips, larger rims (low-profile tyres), smaller grille. Headless screenshots: Godot 4.3 from GitHub releases;
  `scripts/screenshot.gd` fails to compile under --script (GameState in title_screen.gd), use a minimal race script.
- 4.1.0 (owner 2026-12-13, NFS-style screenshots: "arkadan itişli, virajda gaz kesmezsek kaysın", "özellikle arabalar"): player
  power oversteer in `RaceCar` (`power_slide` = throttle × steer > 0.3 × speed 13-28 m/s, × assist 1.15/1.0/0.8): rear friction
  3.9 → 1.8, lateral assist and yaw damping cut, tail-out torque; slip angle over ~24° and yaw rate over 1.7 rad/s bring grip
  back so it slides but does not spin; lifting throttle restores grip. AI/autopilot unchanged. `tools/slide_test.gd` (MERKEZ
  corner at ~115 km/s, STEER, THR): THR=1 slides to lat ~10 m/s (≈27°), THR=0 stays gripped. Chase camera lower/closer
  (back 5.7, up 1.95) and turns toward the velocity while drifting; bigger tyre smoke. Look: body `expo` × 1.3 (min 3.6, sharper
  shoulders), tail lights = dark smoked lens band with bright LED strips (red light was invisible on red paint).
- 4.2.0 (owner 2026-12-13: "arabalar oyuncak arabaya benziyor, gerçek arabaya benzesin"): hood and rear deck centre sit lower than
  the fenders (`CarVisual._valley`, 5.5 / 3 cm, body loft + stripes), lower wedge nose, big dark lower intake with slats and chrome
  bar on the nose cap, larger corner intakes, larger headlight lens with two LED units + thin DRL, flush side skirts, separate roof
  panel removed (it made a strip over the windscreen); `car_glass.gdshader` windscreen ends at the roof (f ≥ 0.69), so the roof is
  body colour. Checked with `tools/car_studio.gd` (xvfb, compatibility); not seen on a device.
- 4.3.0 (owner 2026-12-13: "Bu mu araba. Düzgün araç tasarla", "Garaj bire bir böyle olsun", main menu reference image): new
  car body `scripts/car_body.gd` (`CarBody`): one continuous mesh from z stations (underbody → rocker → side → shoulder crease →
  max(deck with fender humps, cabin)), wheel arches cut from the wheel circles, superellipse nose/tail rounding; `CarVisual.build`
  uses it (old BODY/CABIN loft kept only for `cockpit_eye`/interior). Glass, headlights, tail lights (+ `brake` uniform set by
  `RaceCar`), honeycomb intakes, door seams, side vent, sill, diffuser and plate are drawn in `car_paint.gdshader` (`detailed`,
  vertex COLOR.r = cabin). Main menu redesigned after the owner's image: logo, neon slanted mode cards with icons
  (`assets/ui/*.png` cut from that image), level/money/star chips, daily tasks, selected 3D car on wet asphalt at dusk with a
  skyline, car card, big YARIŞA BAŞLA (quick race), pad hints, LB/RB rotate the car; Barlow Condensed italic fonts (OFL,
  `assets/fonts`). Garage like the owner's mock-up (real brands/logos replaced by the game's own cars): tabs GARAJ / MODİFİYE /
  YÜKSELTME / KAPLAMA / AYARLAR, money + stars, left panel (class badge, name, Hız km/s, Güç kW, Yol Tutuşu, Nitro), ◀ ▶,
  bottom strip of car cards (`assets/ui/cars/<id>.png`, made by `tools/car_thumbs.gd`), GERİ and YARIŞA BAŞLA; LB/RB change car.
  Screenshots: `tools/menu_shot.gd` (SHOT_VIEW=garage, SHOT_TAB, SHOT_W/H). Not seen on a device.
- 4.4.0 (owner 2026-12-13 "LÜKS OTOMOBİL YENİLEME" + pad layout): fleet replaced by 10 original luxury cars (no real brands/shapes
  copied): FALCON R (C, free), ECLIPSE V8, IMPERIAL S, NOCTIS GT, PHANTOM GT (electric), VORTEX RS, VENOM X, VELOCITY Z, AURELION V12
  (16 cyl), TITANIUM ONE (electric, X). Identity keys in `body`: head 0-5 / rear 0-4 / grille 0-2 (drawn in `car_paint.gdshader`),
  rim 0-5 (merged cached spoke meshes, `_rim_cache`), ex 0-4 exhaust layout, fins/fin/scoop/vents/splitter, `eng` {cyl, pitch, growl}
  for `engine_audio.gd` (cyl 0 = electric whine); catalog `paint`. Old saves move via `CarCatalog.LEGACY` (`_migrate_fleet`: owned
  + max upgrade levels). AI cars get LOD (`style.lod`: detail body to 38 m, low mesh beyond). Garage/menu: dark red showroom
  (cylinder wall, light panels, turntable with red ring), car slides in on change (`_swap_anim`), right stick rotates.
  Pad: A = confirm (ui_accept only, no longer gas), R2 gas, L2 brake and reverse when slow, R1 nitro (X too), L1 camera, B handbrake.
  Validation checks fleet size, migration and pad layout. Not tested on a device.
- 5.0.0 (owner 2026-12-14 "KAPSAMLI YENİLEME VE PROFESYONEL ARAÇ TASARIMI"): why cars looked bad (studio renders, Vulkan Mobile):
  glass edge was a stair-step (cabin flag in vertex colour interpolated over coarse triangles), every shader-drawn detail had
  aliased hard `step` edges, "eye"-like round headlight projectors, a splitter board floating ahead of the nose, cars 4.9-5.3 m long
  with flat slab sides. Fixes: `CarBody` writes the signed cabin-minus-deck height into UV2 (`top_full`, `roof_ext`) so the glass
  line is straight; `car_paint.gdshader` `aa()` (fwidth smoothstep) replaces `step` in all details; headlight lens tapers back,
  smaller/dimmer projectors, quad style = four vertical LED bars, oval style = slim lens with an upper LED arc; side sections have
  a character line, tucked sill and tumblehome; narrower door waist (flared haunches); longer carbon sill + side scoop ahead of
  the rear wheel; splitter tucked under the nose; diffuser fins shorter; mirrors smaller; L scales 0.96-1.05; smaller greenhouse.
  New body keys `box` (0 fastback … 1 upright roof/hatch, squarer ends, higher nose) and `ws` (wheel size; `CarCatalog.wheel_r`
  used by physics, menu, studio and thumbnails). Two new cars: SOVEREIGN S (4-door performance sedan, B) and SUMMIT X (luxury SUV,
  A, ws 1.12) → 12 cars. Garage shows 0-100 (`CarCatalog.zero_to_100`), 100-0 braking (`brake_100`) and mass. Settings: ÖLÜ BÖLGE
  (pad dead zone 0.08/0.15/0.25 on steer/throttle/brake, `apply_deadzone`) and RAKİPLER KOLAY/NORMAL/ZOR (`ai_skill_offset`,
  non-career races). AI slows behind a car that blocks its lane until it can pass. `tools/race_shot.gd`: near/far race shots.
  Not done: surface-dependent grip (track has no dirt/grass driving surface), new hand-made 3D model files (cars stay procedural),
  device FPS measurement. Not tested on a device.
- 5.0.1 (owner 2026-12-14: "Virajda spin atıyor. Arkadan biraz kaysın. Ama aşırı değil."): cause = player steering angle at speed
  (0.23 rad at 125 km/s → kinematic yaw ~3 rad/s, far beyond tyre grip). Player max steer now capped by lateral grip
  (`atan(26·grip·2.7/v²) + 0.035`; AI/autopilot unchanged), power slide milder (rear friction 3.9 → 2.5, tail torque 0.55, grip back
  from ~15°), and above ~22° slip the car catches itself (yaw damping + rear lateral damping, even with assist off).
  `tools/slide_test.gd` (now prints max slip angle): full lock + full throttle gives 10-23° slip, no spin (was 110-177°).
- 5.1.0 (owner 2026-12-14: "Daha gerçekçi olsun. Özellikle arabalar. Çok çirkinler."): `CarBody` — shorter greenhouse
  (windscreen base mid+1.3, cabin end mid-1.32), side windows end at a forward-leaning C pillar (`cpz` in `car_paint.gdshader`),
  lower front fender humps with a crisp hood/fender transition and higher hood centre (no "frog eye" nose), front/rear ends keep a
  vertical bumper below the rounding pivot (no blob chin), concave door scallop toward the rear wheel, SUV (`box`) hood high and
  flat, smaller side vent and thinner sill. Night race: ambient light 0.55 → 0.24, road lamp-pool base emission and dry specular
  lower (the road looked like bright grey concrete). Thumbnails regenerated. Checked with studio/race/garage shots (xvfb); not on a device.
- 5.2.0 (owner 2026-12-14, 9 reference images: NFS-style race HUD, hypercar showroom garage, UI mock-ups — style only, no
  brands/logos copied; no online/tournament/gems/shop since those systems do not exist): garage rebuilt like the showroom image
  (left nav HIZLI YARIŞ/KARİYER/GARAJ/MODİFİYE/YÜKSELTME/BOYA & KAPLAMA/AYARLAR, right panel with class stars, 5 rating bars, engine
  card HP/kW/kg, upgrade panel "Seviye x/15" with segment bars and + buttons, 6 style tiles, hexagonal light frames + wall logo).
  New upgrades FREN (`brake_mult`, brake force) and SÜSPANSİYON (`susp_mult`, spring stiffness, small grip/steer gain).
  `scripts/career_map.gd` (`CareerMap`): KARİYER HARİTASI, 20 event nodes on a serpentine path over 5 tier bands, info card,
  BAŞLA/GERİ, pad focus neighbours. `scripts/env_picker.gd` (`EnvPicker`): every mode start (`_start`) first opens YARIŞ ORTAMI —
  track cards with the real layout drawn from `Track.LAYOUTS`, SAAT and HAVA tiles, saved to GameState; `_launch` starts the race.
  Race HUD board: POZİSYON label, rows with gap to the player in seconds, player row red. Road: noise-based wet patches; nitro
  flames blue; tail lights brighter. Validation `MENU SCREENS OK`. Cars stay procedural (no hand-made model files). Not on a device.
- 5.3.0 (owner 2026-12-15: "Araçların 3D modellerini de yeniden yap"): `CarBody.build_mesh(rings, deck_n, part)` — hard creases
  (shoulder and character-line columns doubled with separate smooth groups; windscreen base ring doubled), sharper nose/tail ends.
  Cars with an interior (player car, garage/menu showroom via `style.interior`) build the body without the cabin (part 1) and the
  cabin separately (part 2) with `shaders/car_paint_glass.gdshader` (same code as `car_paint.gdshader` through
  `car_paint.gdshaderinc`, `GLASS_PASS`: glass transparent with Fresnel, pillars/roof opaque paint, double sided); `visual["glass"]`
  gets wet/dents too. New `CarVisual.build_cabin` measures the interior from `CarBody`: floor, firewall, dash with screens, console,
  bucket seats with bolsters (rear bench on 4-door/SUV), door cards, rear bulkhead + engine cover, steering wheel. Headlights:
  chrome reflector bowl under smoked glass, thinner/dimmer LEDs; rear bumper honeycomb outlets. AI cars keep the opaque one-piece
  body. Still procedural (no hand-made model files). Checked with studio/garage/race shots (xvfb); not on a device.
- 5.4.0 (owner 2026-12-15, screenshot: car stuck outside the barrier at 1 km/s: "Yola geri dönemiyorsa yolda yeniden belirsin",
  "araçlar hala çirkin"): `RaceCar._recover` counts `_lost_time` while the car is behind the wall line (lat > WALL_OFFSET+0.3),
  tilted and slow, or off the road and stopped; after 2 s `reset_to_track()` (also for the player). Cars get real light geometry
  following the end surfaces (`CarBody.outline_x` / `end_point`, `CarVisual._end_strip`): full-width red LED bar across the tail
  (material `tail`, brighter on braking) over a gloss black panel, thin LED DRL strips on the headlights. Studio shots checked; not on a device.
- 5.4.1 (owner 2026-12-15: "Fren aynı zamanda geri götürsün, kolda da L2 hem fren; araç durunca geri gitsin"): the logic already
  existed (brake above 1.5 m/s, reverse below); `tools/reverse_test.gd` (MANUAL=1) confirms R2 → L2 axis stops then reverses to ~50 km/s.
  Reverse stronger (~4.5 m/s²); brake/throttle also bound to joy buttons 15/16 (Godot Android's KEYCODE_BUTTON_L2/R2, pads that send
  triggers as keys). Validation checks button 15 = brake. Not tested on a device.
- 5.5.0 (owner 2026-12-15: "Çalışmıyor fren. L1 normal fren, L2 el freni olsun. Araç durunca bu iki tuştan birine basmaya devam
  edince araç geri gitsin"): pad layout R2 gas, L1 brake, L2 handbrake (trigger axis + Android button 15; B also handbrake), R1 nitro,
  Select/Back camera (was L1). `RaceCar`: at ≤1.5 m/s holding brake OR handbrake = reverse (~4.5 m/s², ≤50 km/s); handbrake below
  8 m/s brakes hard (22) so it comes to a stop first. `tools/reverse_test.gd` KEY=l1|l2 SECS=16 checks both. Not tested on a device.
- 5.6.0 (owner 2026-12-15, screenshot without pad: no wheel/pedals, "direksiyon çok dandik"; the invisible gas still worked): cause =
  saved KONTROL OYUN KOLU hid touch controls even with no pad. `touch_hidden()` = pad_active or (OYUN KOLU and a joypad connected);
  a screen touch in OYUN KOLU switches to DİREKSİYON. Wheel: touch anywhere in the left 45 % (below 30 % height) and slide
  left/right, 150 px (×h/1080) = full lock, anchor follows past the range, small dead zone; the wheel is only a gauge (120° lock)
  with a drag guide. Cinematic: skipping early killed the delayed fade-in tweens (title + "GEÇ" stayed on screen). Validation checks
  the drag steering. Not tested on a device.
- 5.7.0 (owner 2026-12-15, 20:9 phone screenshots: "açılışta her şey sola kayık", "direksiyonun orta alt kısmından çevirince terse
  dönüyor"): YARIŞ ORTAMI, KARİYER HARİTASI (`_center_children`, draw offset `_dx`; the map path used to be stretched while its nodes
  were not) and the loading screen centre their 1920-wide content on wider screens. Wheel is hybrid: touching the rim (0.3-1.5 r)
  turns it like a real wheel by finger angle (pushing the bottom right = left, 110° lock); elsewhere in the left zone horizontal drag.
  Validation checks bottom→right = left, top→right = right. Not tested on a device.
- 2026-12-16 (owner: "değişmedi, iptal et, 8 saat önceki haline getir"): 5.7.1 (boot splash), 5.8.0 and 5.8.1 reverted; game = 5.7.0
  content, published as versionCode 56 (name stays "5.7.0") so phones on 53-55 accept it as an update.
- 6.0.0 / versionCode 57 (owner 2026-12-16: "arabalar çok dandik, modern spor arabalar gibi olsun"): all 12 cars are now
  Blender-made GLB models in `godot/assets/cars/<id>.glb` (original designs, no real brands), generated by
  `godot/tools/make_cars.py` (dev tool; run with the `bpy` Python module: `python -I godot/tools/make_cars.py [ids]`).
  Subdivision body with creases, wheel-arch cutouts, projected decals for headlights/DRL/LED/intakes/tail lights, diffuser,
  exhausts (EX_* empties), Eye and SteeringPivot empties, Wing1/Wing2 nodes, Interior + SteeringWheel. `cars.gd` body has
  `"model": "<id>"`; `CarVisual.build()` uses `build_model()` when the GLB exists (old procedural body stays as fallback).
  Wheels are still `build_wheel()`. Thumbnails regenerated. Mobile-renderer screenshots under lavapipe segfault in
  `menu_shot.gd` also on 5.7.0 (environment issue). Not tested on a device.
- 6.1.0 / versionCode 58 (coordinator relay: "sürüş hissini, hızlanmayı ve drifti gerçekçi yap"): sustained drift
  (`drift_hold`): DRİFT + steer above ~40 km/h starts it; after releasing DRİFT it lasts while throttle is held; front wheels
  counter-steer automatically, player steer sets the angle (~13-35°), velocity is bent toward the nose so the car slides
  round the corner, yaw rate capped by speed (no spin), speed partly kept. Handbrake steering angle now shrinks with speed
  (at 120 km/h DRİFT used to spin the car at once). Visual body weight transfer (`_update_body_motion`: nose lifts under
  throttle, dives under braking, rolls out in corners; wheels stay). Tool `tools/drift_test.gd` (FOLLOW=1 emulates a
  driver). Normal driving without DRİFT unchanged. Not tested on a device.
- 6.2.0 (owner 2026-12-16: "gazı bırakıp nitroya bassak da nitro çalışsın"): `RaceCar` treats nitro as full throttle when the brake
  is not pressed (player nitro alone accelerates). Headless check: nitro only, no gas → 67 km/s in 4 s on OTOBAN. Not tested on a device.
- 7.0.0 / versionCode 60 (owner 2026-12-16: "gerçek dünyada var olan arabalara benzesin, en az 30 araba, farklı markalar"):
  32 cars. `godot/tools/make_cars.py` rewritten: each car is built from a real car type's measurements (wheelbase,
  overhangs, width, height, tyre radius) and body kind (hatch/fr/rr/sedan/wagon/suv/box/pickup/mid), with lamp, grille,
  tail-light and window styles per car. Names and brands are fictional (AUREN, KESSLER, VANDORF, TAKUMI, HAYASE, ...);
  no real logos or model names (trademarks / Play rules). Catalog body: `L = wb/2.71`, `W = (width/2 − 0.145)/0.93`,
  `ws = tyre r/0.35` so physics wheels sit in the model arches. New class "D" (entry). First car (free) is now AUREN HT-S
  (`auren`); old saves keep owned cars; police = `eclipse`; traffic = `race.gd TRAFFIC_CARS`. START_MONEY 5 M (sum of all
  cars 4.56 M). Windows are opaque dark decals (`glassd`). Validation checks ≥30 cars and a GLB for each. Not tested on a device.
- 7.1.0 (owner 2026-12-16: garage card covered the car, "arabalar iğrenç", hypercar references): garage stats + upgrade panel
  moved into a narrow right-anchored column (`G_RCOL_W`), description inside it, camera shifted so the car is fully visible.
  `tools/make_cars.py` is again the 6.0 subdivision-cage generator, extended to all 32 cars (kinds mid/gt/sedan(+hatch)/suv; sedan
  and SUV noses and belt lines raised, sedan windscreen further forward), red glow strips (splitter, skirts, diffuser; material
  `glow`), a chrome F badge with a red F on the nose, slimmer headlight projectors, slatted hood vents. cars.gd W synced with the
  generator. Thumbnails regenerated. Checked with studio shots (xvfb); not seen on a device.
- 7.2.0 (owner 2026-12-16 reference images: car list, home screen, settings/env/career/garage): `CarCatalog.CATEGORIES` (HYPER, SUPER,
  GT, LÜKS, SUV, OFF-ROAD, `category(id)`), `scripts/car_list.gd` (`CarList`, garage nav ARAÇ LİSTESİ: tabs + card grid, pick = select).
  Home screen (`_build_home`): logo, red hypercar with a sedan and SUV beside it, slanted GARAJ / KARİYER / OYNA / DRİFT / AYARLAR /
  ÇIKIŞ, level + stars bottom-left, slogan; OYNA opens the old mode menu (GERİ / B back). AYARLAR = 2 columns of icon buttons.
  YARIŞ ORTAMI and KARİYER HARİTASI headers get logo, icon and level/money/star chips (`screen_chips`). Not tested on a device.
- 7.6.0 (owner 2026-12-16: "rakip oyuncular çok yavaş", "virajlarda biraz kaysın, çok aşırı kaymasın"):
  rivals: `CarCatalog.rival_car(player_stats)` picks by `perf()` (top × (kW/mass)^0.35) within 0.97–1.12 × the player's
  (tuned) car, skill 0.97–1.03 (−0.008 per slot), grip-aware corner speed, AI nitro when behind / on straights, and a
  rubber band vs the player (`rubber_ref`, `ai_rubber` 0.55/1.0/1.25 by difficulty; up to +9 % corner speed and +25 % power
  when >10 m behind, slight slowdown when >45 m ahead). Player: mild corner slide in normal driving (`CORNER_SLIDE_GRIP`
  0.8, rear grip returns as slip grows, full by ~6°; extra catch above `_corner_beta`); scripted laps show max ~8–10° slip,
  no spins or wall hits. Handbrake drift and nitro unchanged. Not tested on a device.
- 7.7.0 (owner 2026-12-17 car pictures: cars lined up on a wet night street; garage cards with class badges on night streets):
  home screen shows the player's car plus 4 drivable catalog cars (`HOME_LINEUP` in main_menu.gd: fort, tourer, gtx, summit)
  in a V facing the camera, each with additive headlight pools on the wet floor (`_headlight_pool`) and mirror reflections
  (skipped on `low_gpu`); bluer night sky with a narrow sunset glow on the right, cooler front fill light. Car list cards and
  the garage strip draw each car over `assets/ui/card_street.png` (blurred city lights + wet reflections, made by
  `tools/make_card_street.py`), list cards add a faint flipped reflection. Same 3D models as in races; fictional names, no
  real logos. Not tested on a device.
- 7.8.0 (owner 2026-12-17 "Bunları ekle oyuna" with 10 pictures): 8 new drivable cars (fleet 48): heritage72, regents,
  zevran, asteron9r, fr1, trailforge, ironclad (6x6), goliath (6x6). `CarCatalog.wheel_specs(body)` gives wheel positions
  (6x6 adds a driven middle axle); car.gd, main_menu.gd, car_thumbs.gd, car_studio.gd use it; make_cars.py `axles()` cuts the
  third arch. The owner's pictures (cropped 768x432) are card art in `assets/ui/cars_art/<id>.jpg` (`CarList.art_tex`) for the
  list and garage strip; 3D bodies only resemble them. Home lineup: ironclad, heritage72, regents, goliath. Paints 11 Zeytin
  Yeşili, 12 Gümüş. Pictures 823/824 (name lists) not added as cars. Not tested on a device.
- 7.9.0 (owner 2026-12-18 reopened F-SPEED: "geliştir sürekli"): 3 more cars from the owner's name-list picture
  (norvex NORVEX MONTERO GT, riva58 RIVA OLDTIMER 58, grandtour KALDOR GRAND TOUR; fleet 51, paint 13 Turkuaz); card art
  cropped from picture 824 onto a blurred backdrop, Grand Tour's hood ornament and badge painted out (no real-brand marks).
  Phones: `GameState.adaptive_tick` lowers the 3D render scale in 0.1 steps to 0.6 when a race runs under 50 fps (then
  MSAA off under 45) and climbs back after 4 s at 58+; test `FSPEED_DYNRES=1 ... tools/dynres_test.gd`. Hard crashes
  buzz the phone when no gamepad is connected (`crash_buzz`, VIBRATE permission). Not tested on a device.
- 8.0.0 (owner 2026-12-18 evening): pad layout R1 gas, R2 nitro (+Android button 16), L1 brake, L2 handbrake (+15, B).
  Brakes: `BRAKE_ASSIST_G` 0.55 g extra force against travel while braking (ABS-like, no lock) → 150-0 ≈ 78 m / 3.9 s
  (was 147 m / 7.1 s). Player power slide and auto corner slide are off; without handbrake the car self-corrects past
  ~3° slip (`_corner_beta = 0.03`), drift only via handbrake. Garage: focusing a strip card (`_g_preview`) shows that car
  on top; a tap within 250 ms of the focus does not buy/select. Tests: `tools/handling_test.gd` (BRAKE/STEER lines),
  validate GARAGE FOCUS. Realistic 3D cars need licensed ready-made models; model sites are not reachable from the
  Claude sandbox, so the procedural bodies stay for now. Not tested on a device.
- 8.0.1 (owner 2026-12-18 22:47: "arkadan biraz kaysın ama spin atmasın, Need for Speed gibi"): light rear slide back
  for the player above ~90 km/h with more than half steering (max ~5°, `NFS_SLIDE_GRIP`/`NFS_SLIDE_ANGLE`); spin catch
  now starts at ~9° slip (full at ~17°) instead of 22°. handling_test: FLAT=1 (default) removes walls, STEER/THR/BRK/SPD.
- 8.1.0 (owner 2026-12-19 02:04 "Resimleri büyük göster"): in the garage, cars with owner art (`CarList.art_tex`) show
  that picture large in the top area (`_g_art_panel`) and the 3D car is hidden; cars without art stay 3D; races always 3D.
  menu_shot.gd takes SHOT_CAR=<id> for garage shots.
- 8.2.0 (owner 2026-12-19 sent Sketchfab downloads): first ready-made realistic model, MERIDIAN VX8 (`meridian`),
  from "realistic sports car" by Vertex_Bro, CC-BY-4.0 (credit in Settings and assets/cars/CREDITS.md). Converted with
  `tools/import_sketchfab_meridian.py <scene.gltf> <out.glb> <L>`: model wheels, plate and badges removed (game draws its
  own wheels), materials mapped to game names (paint, glass, carbon, black, chrome, led, tail, lens, seat, interior),
  decimated to ~62k tris, axles aligned to wheel_specs. The owner's "BMW I8" download is CC-BY-NC (no commercial use) and
  was NOT added. Only add models whose licence allows commercial use; remove real-brand badges.
- 8.3.0 (owner 2026-12-19 sent 5 more Sketchfab zips): added VANGUARD Z6 (Corvette C6 Z06, CC-BY), STORMLINE GT3
  (McLaren 650S GT3, CC-BY), AERION NX (Honda NSX NC1, Sketchfab Standard); fleet 55. Generic converter
  `tools/import_sketchfab.py -- <config.json>` (configs in tools/sketchfab_configs_*.json; colors from
  `tools/sketchfab_colors.py`): drops wheels/badges (drop + erase boxes), maps materials to flat game materials (removes
  textured logos and liveries), decimates to ~60k tris, aligns axles. Urus (CC-BY-NC) and F430 (CC-BY-NC-SA) not added.
- 8.4.0 (owner 2026-12-19 voice call): home screen IS the owner's picture (assets/ui/home/home_bg.jpg, brand badges
  blurred out, blurred side extension for wide phones); invisible hit buttons sit on the picture's GARAJ/KARİYER/OYNA/
  DRAFT(drift)/AYARLAR/ÇIKIŞ with focus glow (HOME_HITS in main_menu.gd, picture pixel coords), live level/stars on the
  baked driver box. 3D side-car lineup no longer built. Fleet cut to 15 on owner's yes: 4 realistic Sketchfab cars first
  (meridian = starter), then 11 picture cars; 40 old procedural cars removed (git history), saves remapped via LEGACY.
  Traffic uses picture cars, police uses vanguard. Anti-spin: catch from ~6°, yaw rate capped to what steering angle and
  wheelbase allow (no handbrake/drift); rain has no grip change.
- 8.4.1 (owner tested 8.4.0 on phone): removed the TitleScreen overlay ("BAŞLAMAK İÇİN DOKUN", second logo, big F-SPEED
  text) so the home picture shows alone. Garage strip: in touch mode cards take no focus (no follow_focus jumps, no
  hover glow), tap selects; pad mode unchanged. Anti-spin: catch from ~5° (full ~9°), extra lateral damping during car
  contact, yaw damping while airborne. tools/lap_test.gd drives real tracks with player inputs (RIVALS, WET, BRAKE=0).
- 8.4.2 (owner: "rear wheels sometimes look huge, bigger than the car"): wheel meshes were fine on all 15 cars
  (tools/wheel_probe.gd measures wheel size while racing); the giant round shapes were rain spray / tyre smoke particles
  at the rear wheels (1.2-1.6 m quads growing to 4.5-6 m with a hard-edged radial texture). Now small, low-alpha, using
  FX.mist_texture() (edge fully transparent), emitted from the actual rear wheel position. tools/rain_shot.gd renders it.
- 8.4.3 (sahip 2026-12-23, YARIŞ ORTAMI ekran görüntüsüyle: "Şu görseli değiştir oyunda. Çok çirkin."): `assets/ui/backdrops/*.svg`
  (çizgi film araba + kum saati biçimleri) silindi. YARIŞ ORTAMI ve KARİYER HARİTASI arkasında artık sahibin ana ekran resminden
  logosuz/düğmesiz sahne var (`backdrops/race.jpg`, `tools/make_race_bg.py` üretir). AYARLAR ve GARAJ arkasındaki aynı çizim kalktı,
  yalnız hafif karartma kaldı (3D araç görünür). Bölüm başlıklarına koyu kontur. Cihazda denenmedi.
- Local build while GitHub is flagged (2026-11-29): Godot 4.3 in the Claude sandbox, signing key kept outside the repo
  (owner gets it in the backup ZIP). Its signature differs from the CI cache key, so installing over the CI build needs one
  uninstall.
- User-facing text is Turkish. Keep mobile performance (quality setting DÜŞÜK/ORTA/YÜKSEK).

## CLAUDE – KOTA KORUMA VE VERİMLİ ÇALIŞMA PROTOKOLÜ (sahip kararı 2026-11-27)

Bundan sonra aşağıdaki kurallara kesinlikle uy:

1. Gereksiz açıklama yapma.
2. Ne yaptığını uzun uzun anlatma.
3. İşlem öncesinde uzun planlar yazma.
4. Her küçük işlem için kullanıcıdan onay isteme.
5. Uygun olduğunda birden fazla işi tek işlemde tamamla.
6. Dosyaları gereksiz yere tekrar tekrar okuma.
7. Daha önce analiz edilmiş kodları yeniden analiz etme.
8. Mevcut çalışan kodu sebepsiz yere değiştirme.
9. Sadece gerekli dosyalarda değişiklik yap.
10. Gereksiz araştırma, alternatif üretme ve tekrarlı kontrol yapma.
11. Kullanıcı istemedikçe uzun rapor hazırlama.
12. Hataları doğrudan düzelt ve devam et.
13. Görev tamamlanmadan konuşmayı bitirme.
14. İşlem sırasında açıklama yerine uygulamaya öncelik ver.
15. Token ve kullanım kotasını korumak için mümkün olan en az çıktı ve en az gereksiz işlemle çalış.

RAPOR FORMATI:

- Yapılan işlem: Tek cümle.
- Değiştirilen dosyalar: Kısa liste.
- Hata: Varsa belirt.
- Sonuç: Tamamlandı veya devam ediyor.

Kullanıcı özellikle istemediği sürece başka açıklama yapma.

ÖNCELİK: Gereksiz konuşma değil, çalışan ve tamamlanmış ürün teslim etmek.

## DOĞRUDAN UYGULAMA (sahip kararı 2026-12-02, tüm depolar için kalıcı)

- Testlerden geçen her değişiklik doğrudan varsayılan dala (`main`) birleştirilir ve gönderilir.
- "Birleştireyim mi?", "main'e alayım mı?" gibi onay soruları sorulmaz; PR açılmaz (sahip ayrıca isterse açılır).
- Testler/derleme geçmezse birleştirilmez; hata düzeltilir, tekrar test edilir.

## 8.6.0 (kod 86, 2026-12-26, dal claude/garaj-86; ayrı uygulama "F-SPEED 8", com.fatihkoc.fspeed.sekiz)
- Sahip (2026-12-26): "8.4.3'ten devam et"; iki yarış videosu: "Bu gibi olsun sürüş hissi, yol ve çevre grafikleri… Rakipleri incele."
- Yedi pist gündüz dünyası oldu: KORU, MERKEZ, DAĞ GEÇİDİ, KIYI, LİMAN, OTOBAN, HAVALİMANI. Eğimli yol, dokulu asfalt ve lastik izi, kabarık bordür, çim/çakıl,
  orman, tribün, şehir, liman, uçaklar, deniz. `araclar/dunya/pistler.py <id>` üretir, `scripts/dunya.gd` yükler (`"theme": "dunya"`).
- Sürüş: alçak ve dar açılı kamera, kenarlarda hız bulanıklığı, çim ve bordürde tutuş/titreşim, gövde yatması. 8.0-8.4 sürüş kararları (hafif kayma, spin koruması,
  ABS, tuş düzeni, kademeli hızlanma) aynen duruyor.
- Çarpılan araç havaya fırlamaz (`_takla_koruma`), rakip takip mesafesi bırakır, kameranın içine giren rakip o an çizilmez.
- Yarış Ortamı ekranında pist, saat ve hava kutuları oyunun kendi görüntüsüyle.
- Bu uygulama güncellemesini Sürümler metnindeki `fspeed8-kod=N` satırından bulur.
- Araçlar (sahip: "Ultra Lux arazi araçları da ekle oyuna"): 22 araç. Yeni: KALDOR KAYA V8, ASTERON HÜNKÂR, TERVAN PAŞA, VEXARA ATMACA, DRAKON BOZKIR, NORVEX KALE E
  (elektrikli SUV) ve NORVEX YILDIRIM E (elektrikli süper spor). Ad ve amblem uydurma. Aynı gövdeyi kullanan 11 araca ayrı gövde verildi (`araclar/arac/uret.py`).
- Garajda resmi olan araçlar yine büyük resimle görünür (sahip 2026-12-19: "Resimleri büyük göster"); boya, jant, spoiler, neon ya da kaplama değiştirilince
  değişiklik görülsün diye gerçek gövdeye geçer. Resmi olmayan araçlar gerçek gövdeyle durur. Garaj ışığı yenilendi; turuncu zemin lekesi ve
  yarım kalan duvar logosu kalktı. NORVEX MONTERO GT adı gerçek bir modele benzediği için NORVEX MONTARA GT oldu.
- Ses: tek kanallı sentetik vızıltı yerine katmanlı motor sesi (V8, V10, V12, altı, dört silindir, elektrik; devire göre beş kayıt, gaz açık/kapalı ayrı), vites, geri
  patlama, turbo, lastik, rüzgâr, yol, çim, bordür, nitro ve çarpma sesleri; yandan geçen rakibin motoru konumlu duyulur. Hepsi bizim sentezimiz (`araclar/ses/ses.py`).
- Gövde kutusu yol ağının üçgen kenarlarına takılıp düz yolda aracı bir anda durduruyordu (270'ten 40 km/s'ye). Gövde artık yola çarpmaz; yolu tekerlek ışınları
  görür, dibe vurmayı ve ters dönmeyi `_zemin_destek` taşır. Tur denemesi (`tools/tur_testi.gd`) ani hız kayıplarını DURDU satırıyla yazar.
- Yan yana sürtünen iki araç birbirini 200'den 60 km/s'ye düşürüyordu: araç gövdesi sürtünmesi 0.35'ten 0.06'ya indi, bariyere sürtme ayrı yavaşlatır.
  Yapay zekânın kaçınma yönü baştan beri tersti (öndeki araca doğru kırıyordu); artık boş tarafa geçer ve yan yanayken aralarında yer bırakır.
- Camlar koyulaştı (stüdyo ışığında gri görünüyordu), gösterge ekranı söndü, araç küçük resimleri yenilendi.
- Araç arkaları ayrıntılandı (yarış kamerasında en çok görünen yer): uydurma plaka, üçüncü fren lambası, silecek, reflektör, geri vites ışığı, difüzör;
  BOZKIR'da çelik jantlı yedek teker (`araclar/arac/arka.py`).
- Yarış menüsünün arkasındaki düz dağ silueti, ışıklı kutular ve ok levhası kalktı; garajdaki stüdyo burada da kullanılır ve daha aydınlık. Kariyer ekranı "Gündüz" yazar.
- Yarış tanıtımında karartma ve sinema şeritleri uzun ekranlı telefonda (20:9) ekranın sağını açık bırakıyordu; artık ekranın tamamını kaplar.

## 8.7.0 (kod 100, 2026-12-26, dal claude/garaj-86; "F-SPEED 8", com.fatihkoc.fspeed.sekiz, 8.6.0'ın üstüne kurulur)
- Taban 8.6.4 (iki kollu yerel yarış, Ayarlar'da Gamepad Plus) aynen içindedir; o kod değişmedi.
- Sahip (2026-12-26): "Oradaki arkadan kayış olsun, yol tutuşu olsun, yollar falan hepsini uygulayacaktın… Aryon düzenlemelerini de alalım."
  - Arkadan kayış: virajda frene dokununca arka yaklaşık 24° açılır (örnek otoyol videosunda ölçülen değer), gaz ve direksiyonla sürer, direksiyon düzelince 0,7 sn'de
    toplanır, dönüp gitmez. DRİFT tuşu 30°. Ayarlar > ARKADAN KAYIŞ: AZ / ORTA / ÇOK. Kamera kayışta gidiş yönüne bakar. Kesintisiz lastik izi. İki kollu yarışta da çalışır.
  - Kayarken yol tutuşu: araç yolun dışına taşmaya başlarsa çizgi sıkılaşır, içe keserse açılır (`_yol_payi`).
  - Bariyere yandan değen araç durmaz, bariyer boyunca kayıp gider; dik vuruş eskisi gibi çarpışmadır.
  - Yollar: dikiz aynası (Ayarlar'dan kapanır; DÜŞÜK kalitede ve telefon zorlanınca yok), bariyerin hemen arkasında meşe, çalı ve taş (`araclar/dunya/yolkenari.py`),
    daha sert güneş, DAĞ GEÇİDİ'nde mavi bulutlu gök.
- Sahip (2026-12-26): "Garajda çoğu arabanın sadece resmi var. Ben resim istemiyorum. Gerçek 3 boyutlu, görsel ve oynayabilelim o arabalarla."
  "Resimleri büyük göster" (2026-12-19) kararının yerine geçer: garajda, araç listesinde ve kartlarda yalnız yarışta sürülen gövde görünür; `cars_art` resimleri APK'ya girmez.
  - 18 araca yeni gövde: ticari kullanıma açık (CC-BY, CC-BY-SA, CC0) modeller `araclar/arac/ithal.py` ile uyarlandı; rozet ve yazılar silindi, plakalar uydurma.
    Kaynak ve lisans `godot/assets/cars/CREDITS.md`, kısa hali Ayarlar'ın altında. Bazı araçların görünüşü değişti (ASTERON 9R klasik turbo, RIVA 58 üstü açık, REGENT S coupe).
  - KALDOR KAYA V8 kendi çizimimizdir (`kaya_yap`): yuvarlak halka far, dikey çıtalı ızgara, geniş kemer, yandan egzoz, gerçek yedek teker.
  - MERIDIAN, VANGUARD, STORMLINE ve AERION gövdelerinde kalmış gerçek marka işaretleri (arka amblem, yan yazı) ve tekerlek kalıntıları silindi
    (`araclar/arac/ayikla.py`), dördüne de uydurma plaka kondu (`eklenti.py`, `assets/cars/ek/`). Küçük araç kartları gerçek gövdeden yeniden çekildi.
  - Gerçek jant modelleri (`assets/cars/jant/`), oluklu lastik, geride duran fren diski. Garajda araç daha büyük, boya ışık kutularını yansıtır.
- Oynanış: kalkış zamanlaması ("MÜKEMMEL KALKIŞ"), temiz ve yakın geçiş ile iyi virajlar nitroyu da doldurur, bordür ve çimde kol titreşimi. Tuş düzeni aynı.

## 8.8.0 (kod 101, 2026-12-27, dal claude/garaj-86; "F-SPEED 8", com.fatihkoc.fspeed.sekiz, 8.6.0'ın üstüne kurulur)
- Sahip (2026-12-27): "Şu anki mevcut son sürümle kıyasla. İkisinin de iyi yanlarını birleştir. Yeni sürüm olarak apk ver."
  Kıyaslanan: 8.7.0 (bu dal) ve aynı gün çıkan F-SPEED Chroma 9.6.0 (başka ajanın ayrı uygulaması; kaynağı depoda yok, APK'nın içindeki betiklerden okundu).
- 8.7.0'dan kalan: pistler ve çevre, arkadan kayış ve yol tutuşu, 22 gerçek 3B gövde ve jant, dikiz aynası, iki kollu yarış (Gamepad Plus), tuş düzeni.
- Chroma'dan alınan ya da onun düşüncesiyle bizde yeniden yapılan:
  - Çevrim içi yarış, 2–4 kişi (`race_net.gd`, `room_link.gd`, `lan_room.gd`, `online_lobby.gd`): internet odası 8 haneli kodla (genel deneme sunucusu, broker.emqx.io), Wi-Fi odası
    13 haneli kodla yalnız yerel ağda. Oda adları Chroma'nınkilerden ayrıdır. Pist, saat ve hava kurucunun son seçimidir. Araçlar birbirine çarpmaz.
  - İdeal çizgi okları (Ayarlar > İDEAL ÇİZGİ, kapalı gelir), üç bölüm süresi ve ideal tur (`vira_rehberi.gd`), öndeki aracın arkasında nitro dolması.
  - Garaj: aydınlık stüdyo, 360° inceleme (6 açı, 3 ışık, iki parmakla yakınlaştırma, `garaj_inceleme.gd`), araç şeridinde akıcı kaydırma (`garaj_seridi.gd`),
    kullanılan araca göre kıyaslama, 7 yeni boya, aracın altında temas gölgesi.
  - Ekrandaki direksiyon gerçek direksiyon resmi. Yüksek araçta kamera biraz yukarıda.
  - AKÇAKOCA pisti: çizgisi Chroma'dan, dünyası bizim gündüz pistleri gibi baştan üretildi (`araclar/dunya/pistler.py akcakoca`).
  - Günün saati: GÜNDÜZ, GÜN BATIMI, GECE (eski kayıtta gündüz gelir; kariyerin akşam yarışları gün batımında).
- İlk açılışta kapanma: Godot şablonu yazı boyutu, dil gibi telefon ayarlarının değişmesini kendisi karşılamıyordu; Android ekranı yeniden kurunca oyun kapanıyordu.
  `araclar/ekran_ayari.py` şablonun manifestini düzeltir (derleme sırasında).

## 8.9.0 (kod 103, 2026-12-30, dal claude/garaj-86; görünen ad yalnız "F-SPEED", com.fatihkoc.fspeed.sekiz, 8.8.0'ın üstüne kurulur)
- Sahip (2026-12-28 ve 30): "Yeni giriş ekranı bu olsun.", "Bazı araçlar hala çok kötü. Hepsini kontrol et. Ve düzelt.", "araçlar da bu kalitede olsun. Tamamı. Ve arkadan kayma falan
  bozulmuş sanki.", pedalların yeri ve direksiyonun boyu rakiplere göre, "Adı F-SPEED olsun. Yanında 8 yazmasına gerek yok.", "Sürüş dinamikleri falan, dünyadaki en iyilerle karşılaştır."
- Giriş ekranı sahibin gönderdiği resim (`assets/ui/home/home_bg.jpg`, markaya benzeyen armalar silindi); GARAJ, KARİYER, OYNA, DRAFT, AYARLAR, ÇIKIŞ canlı düğme.
- Araçlar: PAŞA, BOZKIR, KALE, KAYA, GOLIATH, IRONCLAD gövdeleri baştan (CC-BY, `CREDITS.md`); NORVEX E, RIVA 58, REGENT S, TRAILFORGE, HÜNKÂR ön yüzü yenilendi (`araclar/arac/ek89.py`).
  Bütün gövdelerde ortam gölgesi (`ao.py`, tepe rengi), kıvrım açısına göre normal (`normal.py`; sadeleştirmeden sonra kapılar göçük gibi yansıtıyordu), far/stop parıltısı (`isik_halka.gdshader`),
  vernikte keskin yansıma (`car_paint.gdshaderinc`, garajda ışık şeritleri, yarışta gök/ufuk ve gece akan sokak lambaları). 6x6'lar garajda siyah kalıyordu: garaj duvarı ışığı kesiyordu.
- Kumandalar: yarış direksiyonu sol altta, FREN ve GAZ sağ altta, üstlerinde DRİFT ve NİTRO (`touch_controls.gd`, `araclar/arac/kumanda.py` ile çizildi). DRİFT basılıyken gaz sürer.
- Kayış: 8.7.0, 8.8.0 ve öbür ajanın 8.8.1'i aynı betikle ölçüldü, üçü de aynı; sürümler arasında bozulma yok. Zayıf olan: gazla kayış yalnız 4°, yarım direksiyonda yok, gece duman görünmüyordu.
  Artık açıyı gaz belirler, araca göre 7-17° (gaz) ve 15-33° (fren dokunuşu), girişi 0,3-0,6 sn.
- Sürüş (`CarCatalog.karakter`, `tools/surus_testi.gd`, [surus]): 100-0 fren 33-48 m idi, 28-39 m oldu ve ekranda yazanla tutar; viraj tutuşu araca göre 1,7-3,0 g; direksiyon tepkisi ve gövde yatması araca göre.
  Direksiyona dokunulmazsa SÜRÜŞ YARDIMI YÜKSEK virajdan önce gazı keser. Yan yana değen araçlar birbirini duvara fırlatmaz, üst üste binmez.
- İnternet yarışında bağlantı kısa kopunca oda kapanmaz, 18 sn yeniden bağlanır (fikir öbür ajanın 8.8.2 denemesinden; onun sunucusu alınmadı, adresi boştu). Puan yazıları DRİFT düğmesinin üstünde.

## 8.10.0 (kod 104, 2026-12-31, dal claude/garaj-86; "F-SPEED", com.fatihkoc.fspeed.sekiz, 8.8.0 ve 8.9.0'ın üstüne kurulur)
- Sahip (2026-12-30): 8.9.0 yayını için "Şimdilik değil", "Arabaları geliştirmeye devam et.", "Dreksiyon da daha güzel olsun." Hedef yine gönderdiği açılış resmi.
- KAYA ve IRONCLAD gövdeleri baştan (CC-BY, `CREDITS.md`; `araclar/arac/ek90.py`): dört kapı, kapı aralıkları, fitilli cam, iç mekân, ızgara, farlar, çift lastik izi. FR-1'in kaputuna taşan cam siyah panel,
  çamurluk içindeki tırtıklı boşluk düzgün.
- Farlar (`araclar/arac/led.py`): MERIDIAN, VANGUARD, STORMLINE ve AERION'da siyah kapak saydam oldu, içindeki lambalar görünür; onlarda ve PAŞA, GOLIATH, REGENT S'de ince LED gündüz çizgisi.
- Cam (`cam.gdshaderinc`): koyu füme, içi seçilir, çevreyi yansıtır. Jant (`araclar/arac/jant_renk.py`, köşe rengi): araca göre koyu ya da elmas kesim fabrika boyası; garajda JANT > ORİJİNAL. Boya: gövde kenarları ışığı ince çizgi olarak tutar
  (`ao.py` kenar bilgisi, tepe renginin yeşili).
- Ekran direksiyonu (`araclar/arac/direksiyon.py`): deri, alkantara, karbon, dikiş; dört tasarım GT (ilk gelen), RALLİ, KLASİK, FORMULA (ekranı gerçek vites, hız, nitro gösterir). AYARLAR > EKRAN DİREKSİYONU.
  Boy ve pedal yerleri 8.9.0'daki gibi.
- KALE ızgarası düz panele oturdu, IRONCLAD'ın gövdesi tekerleğe yaklaştı.
- Doğrulama: oyun denetimi, kol + iki kol + kontrol seçimi, internet yarışı (koparma dahil), sürüş ve kare yükü 8.9.0 ile aynı, sanal telefonda açılış ve yarış başlangıcı geçti. APK derlendi ve aynı anahtarla imzalandı. Gerçek telefonda denenmedi, yayınlanmadı.
- Öbür ajanın 8.8.5 denemesinden: AYARLAR'da DİREKSİYON, JİROSKOP, OYUN KOLU üç ayrı düğme; ekrana dokununca kayıtlı seçim silinmez, kol ayrılınca geçici olarak direksiyona dönülür (`steering_modes_qa.gd`, `[kol]` içinde).
