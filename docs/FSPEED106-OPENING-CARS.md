# F-SPEED 8.9.0/106 — opening artwork collection

Base: `claude/f-speed-890-duzeltme`, `9c29b86d4f9188ed80e87a4da0baaecfd0905a14`. Separate branch only: `chatgpt/f-speed-acilis-arabalari`.
Original art `godot/assets/ui/home/home_bg.jpg`, SHA-256 `c27691ccc6e9e5999f24279b8353600adae686b7aa526c0ce22ef6db2ba4df12`, unchanged. Package `com.fatihkoc.fspeed`; version `8.9.0`/106 unchanged. No key, signing, Play, advertisements, purchase, permission or main modification.

- Added five fully separate original GLB car families, each with distinct dimensions, body cross-sections, wheel arches, cabin shape, front/rear geometry, headlights, grilles and trim, not the same mesh with five colours.
- FK ROOK X4: squared off-road SUV, roof LED bar, wide tires, original four-slot face.
- FK NOIR RS: long black four-door sports sedan, slim headlamps and horizontal grille.
- FK RUBRA VX: red hero low-nose supercar, sharply shaped corner intakes, narrow segmented lights and splitter; selected automatically on a new install.
- FK AZURON GT: muscular dark-blue sports coupe with sculpted hood and side intakes.
- FK CITADEL LX: large black luxury SUV, chrome grille frame, vertical LED outlines and long roof.
- Original 22 IDs, index order, existing models and saves preserved; five appended as owned/playable garage entries. Existing selected cars in old saves remain selected.
- Metallic clearcoat paint using existing shader and adjustable colour, tinted glass, seat/dashboard silhouettes, real emissive mesh lights and shared brake-pulse material, distinct procedural wheels/brake discs/calipers (offroad tread blocks on medium/high).
- Near, Mid, Far meshes are independently generated and quality/distance-banded in `CarVisual.build_model`: Low uses Mid on player/garage, Medium/High use Near with distance bands for AI; no duplicated active LOD at boundaries. LOD never changes the physics body.
- Existing 12-rival GT mode still uses its own procedural bodies, not the new model clones.

## License
Original geometry, wheel designs and materials generated in code for FK GAME, all source present. No new third party models, images, logos, textures or sounds. Existing owner artwork used as visual reference, not mapped onto meshes. Existing licenses in `assets/cars/CREDITS.md` preserved; the exact same car group view cannot be reconstructed from one image. Side/rear not visible in reference are original design decisions; not represented as photographed or proven identical. No new music.

## Local validation
- Godot 4.8 import completed; actual MainMenu and Race scenes instantiated via `tools/opening_cars_qa.tscn`.
- 71 assertions at each Low/Medium/High, all 213 passed: 27 unique owned IDs; all five actual garage GLB loads, visible Body and selected quality tier; four physical wheels, explicit distance LOD, emissive brake material; each actual Race player, hood anchor and wheels.
- Existing GT scenario Medium 22 checks PASS, 12 rivals physically advanced.
- Headless mode only, no actual Android emulator/phone or FPS. Godot may emit inherited release-of-resources warnings during shutdown; no play-frame script errors seen.
- The branch's screenshot-only CI uses Godot 4.8 (4.3 import is blocked by the inherited developer tool `native_render_qa.gd` and its `RenderingServer.get_current_rendering_method()` API) and standard free public GitHub-hosted Ubuntu; read-only contents and no publish/artifact storage/signing. Screenshot records are only software-rendered desktop game views, not device performance.

Offline GLB comparison script `tools/render_opening_models.py` reproduces the actual generated geometry separately using Blender/Cycles; its wheels/lights are renderer approximations and must not be mislabelled as Godot/gameplay screenshots. Reference image has overlapping cars plus perspective and cinematic reflections. The new images are not pixel-identical and rear views cannot be verified against the reference photo.

Final refined model surfaces are tessellated against actual lofts, so lamps and fascia follow body curvature. The five final GLB assets were rerendered offline after two iterations. Final unsigned resource PCK export passed (246,541,120 bytes); this is not an Android AAB/APK.

Exact final software Vulkan desktop garage run [53044259361](https://github.com/FatihKoc81/F-SPEED/actions/runs/53044259361) passed 66 checks and captured five genuine game screenshots, verified SHA-256 after transfer. Inspection confirmed every car visibly selectable. It also showed missing small preview images, corrected by adding five original PNG cards cropped from the final offline GLB render, without replacing the home image or touching gameplay geometry.
