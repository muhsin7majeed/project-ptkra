# Direction and open requests

This is the running record of what the owner has asked for. Read it before planning. Add new requests here, and move finished ones to the [roadmap](roadmap.md). Last updated 2026-12-25.

## What the game should feel like

A peaceful, good-looking tropical place that is a pleasure to drive around. The reference for mood is *art of rally*: stylised, colourful and alive rather than realistic. Its developer describes the look as [a minimalistic take on nature](https://gamingbolt.com/art-of-rally-interview-art-style-development-and-more), with lush grass, smooth terrain, bushy trees and flat colour.

## Standing decisions

- **Roads and water are real.** Every road, river and coastline follows the map. Kerala was chosen for its road network.
- **The theme is open.** Buildings, plants, vehicles and props can come from any tropical place. Mix what blends together. Nothing has to be Indian or Keralan.
- **Source models, don't make them.** Browse Sketchfab and similar sites, and look at pictures before downloading. Ask before modelling anything in code. Roads, banks and water that must follow the map are the exception.
- **People only if they are detailed.** No blocky characters. Leaving people out is better than bad ones.
- **Desktop first.** Phone work is on hold until the owner asks for it (2026-12-25). The targets below apply when it resumes.
- **It must run on phones, steadily.** Phones like the Galaxy S23 (Snapdragon 8 Gen 2) hold 60 fps. Mid-range phones hold at least 30 fps. Steady matters more than the average: the owner sees drops on the S23 now, so judge the slowest 1% of frames and long drives, not only typical frames.
- **Desktop keeps the full look.** Phones may get their own settings, models and shortcuts. Never lower the desktop version to suit a phone.
- **Credit everyone.** Every asset is listed in [CREDITS.md](../CREDITS.md) and shown on a credits screen in the game.
- **Mixed look.** Softer, flatter colours on plants and land; fairly detailed cars.
- **Crashes stay light.** Sound, sparks and camera shake, with no damage or repair costs. Vary the mix so no two hits feel the same.
- **Keep the map scale.** Leave out real lanes that don't fit at 0.365.
- **No taxi livery for now.** Kiri keeps its paint.
- **The loop is the playable area for now.** Main roads continue past road blocks, and the map will grow outward along them.

## What the real place looks like

From the owner's Street View screenshots and aerial images, compared with the game on 2026-12-25:

| Real place | Game now |
| --- | --- |
| Tree canopy covers most of the ground. Roofs show through it in every direction | Open lawn with scattered trees |
| Greenery, walls and fences start right at the road edge | Wide grass verges, houses set far back |
| Trees meet over many roads, so light falls in patches | Mostly open sky |
| Small lanes branch off every 50 to 100 m | Seven side roads and lanes, plus the connector |
| Verges are dusty and uneven; asphalt is pale and patched | Clean edges and one asphalt tone |
| Kumarakodi Bridge is a long raised bend with striped kerbs, rails and lamp posts among palms | Short bridge; rails and kerbs are close, no lamp posts |
| Water is dark green | Lighter blue-green |

The map snapshot holds about 21 km of small roads inside the loop at game scale, in 239 pieces, and 81 of those pieces touch the roads we already have. The game has about 6 km. It also has outlines for 3,580 buildings, which can guide where houses go.

Reference images stay in `.scratch/`. Don't commit them, trace them or use them as textures.

## Open requests

**World**
- Add the real pocket roads and connecting lanes, drivable, not only the main loop. **Done around Kumarakodi and down the coast from Thottappally** (4.1 km). Next: Pallana East to Karuvatta, the Kanakaalipalam side and NH66.
- Make the vegetation much denser and more varied. **Done around Kumarakodi and on the Thottappally coast.**
- Bring the plain stretches up to the level of the shop streets.
- Add potholes and worn patches. Put them on chosen stretches, not everywhere.
- Compare each area with aerial and street images.

**Light and mood**
- Improve lighting and overall mood in the direction above. First pass done: warmer low sun, softer shadows, light mist, glow and richer colour. Get the owner's view before going further.
- Better rain from the driver's seat. The old droplet effect was removed on 2026-12-25 because it looked bad.
- Thunder and lightning, later.

**Map**
- Clicking the minimap opens a large map. Can come later.

**Sound**
- Impact effects: done, using 16 sounds mixed with sparks and camera shake. Needs the owner's ear.
- A different engine sound for each car: done with recorded loops tuned by measurement. Needs the owner's ear.
- Engine and horn sounds for traffic: done.
- Better sound overall: tyres by surface, wind, rain, birds, insects and water.

**Traffic**
- More kinds of vehicle, sourced.
- Vehicles that are hit switch on their hazard lights: done.
- Traffic on the smaller roads, kept light. Kumarakodi Road now has half as much as the highway.

**Replace what was built in code**
- Buses, shopfronts, road blocks, boats, power poles and the shared dashboard of the three new cars.

## Sourcing models

Search Sketchfab for downloadable models under CC BY or CC0. Search needs no key. The download API uses a token in `~/.config/sketchfab_token` on the owner's machine. Never print it or commit it.

For each model, check the preview, triangle and texture size, any real brands or logos, and signs that it was taken from another game. Keep the credit beside the file.

Found on 2026-12-25 and not yet inspected as files:

| Use | Model | Triangles |
| --- | --- | ---: |
| Shop with shutter | [Low Poly Shop](https://sketchfab.com/3d-models/none-19dd73f779cd49709ceafd92a6f12850) by Samad.Ahmed | 15,880 |
| Tiled house | [Traditional House Designing](https://sketchfab.com/3d-models/none-a6318786f4d040b8b7c6f12929cf3fce) by ALEXMOt | 9,993 |
| Barricades | [Barricade Set](https://sketchfab.com/3d-models/none-209e7dc032de483cae12eb5c3e7f1bcf) by TampaJoey | 8,157 |
| Boat | [Traditional Bangladeshi Boat](https://sketchfab.com/3d-models/none-45ab977c53aa44c3b9c81052dcf19b57) by xamir | 114,608 |
| Bus shelter | [Yatri Pratikshalaya](https://sketchfab.com/3d-models/none-2075e96d84a0409fbb20a0eb23e2fffd) by kinggop134 | 5,227 |
| Person | [Indian Man In Dhoti](https://sketchfab.com/3d-models/none-54b9e050d0d6424b848a04bec02a85d0) by anandmohan662 | 21,604 |

## Lighting notes

The Compatibility renderer [supports](https://docs.godotengine.org/en/latest/tutorials/rendering/renderers.html) depth and height fog, glow, colour adjustment, tonemapping, ambient occlusion and baked lightmaps. It has no volumetric fog, and allows eight lamps per mesh by default. Ideas to try, cheapest first:

1. A colour grade per time of day, warmer sun and cooler, brighter shadows.
2. Fog coloured by the sky, with height fog lying over water and fields in the morning.
3. A long, low sun for more of the day, since that is when the world looks best.
4. Leaves lit from behind, softer foliage normals and gentle wind.
5. Fake light shafts and cloud shadows drawn as simple textures.
6. Contact shade painted under trees, buildings and cars instead of ambient occlusion on phones.

## The finished areas

The Kumarakodi square (x −70 to 450, z 395 to 870 in game metres) is the pattern for the rest of the map. The coast from Thottappally (x −340 to 130, z 4 to 395) follows it, with only a few palms on the seaward side so the water stays in view.

- `tools/extract_northern_loop.py` writes `lanes.json`: small roads cut at every junction, plus the middle, angle and size of each mapped building.
- `north_layout.gd` loads the lanes, widens the playable edge around them and answers `lane_gap()` for anything that needs to keep clear. A lane that meets the raised bridge passes under it.
- `lanes.gd` builds their surfaces. `minimap.gd` draws them and routes along them.
- `grove.gd` plants the area and puts sourced homes on mapped plots. To finish another area, add it to `AREAS` in both the extract tool and `grove.gd`. The tool leaves out a street when more than 40% of it runs within 17 m beside a road already kept, as many do in the Thottappally grid at this scale.
- `plant_kit.gd` lists the plants. Each becomes one mesh a metre tall. Trees switch to flat pictures past 62 m, and the same pictures cast the near trees' shadows. That cut the area's typical frame from 14.3 ms to about 10 ms.
- Run `tools/bake_far_plants.gd` after changing a tree, then `tests/lanes.gd` and `tests/crash.gd`.

Not done here yet: potholes and worn patches, sourced shops and buses, and light traffic on the lanes. Loading takes about 8 seconds on the laptop with both areas, so the whole map can't be built this way at once. It needs to load in pieces.

## Measured on the Galaxy S23

Benchmark build, 2026-12-25, full 2340×1080, with traffic. 60 fps needs 16.7 ms.

| Stretch | Day, typical / 95th percentile | Night, typical / 95th percentile |
| --- | --- | --- |
| Kumarakodi lanes | 14.1 / 23.3 ms | 10.1 / 14.8 ms |
| Kumarakodi Road | 13.5 / 20.3 ms | 10.2 / 15.4 ms |
| Pallana | 11.7 / 18.2 ms | 9.9 / 14.3 ms |
| Coast | 10.9 / 16.8 ms | 9.3 / 13.0 ms |
| NH66 | 9.0 / 12.6 ms | 8.0 / 12.0 ms |

At 75% 3D resolution the lanes by day drop to 11.0 / 15.9 ms, so phones now draw the 3D view at 80%. That exact setting, long drives and heat still need checking. Dense planting is about as heavy as it should get at full quality: roughly 950,000 triangles in view.

Vehicles are built once and reused. Building them while driving caused pauses of up to 0.6 seconds on the phone.

To measure again, add `custom_features="benchmark"` to the Android preset, export, install and read `adb logcat -s godot`. That build opens `scenes/test/benchmark.tscn` and doesn't touch the career save. Remove the tag and reinstall afterwards.

## Performance plan

The 60 fps budget is 16.7 ms a frame and the 30 fps budget is 33.3 ms. Aim for 12 ms and 25 ms so a warm phone still has room.

1. **Find the drops first.** Record frame times during real drives on the S23, with what was on screen, for at least 10 minutes so heat shows. The current benchmark covers short camera flights only.
2. **Work out placements ahead of time.** The game now decides where every plant, house and shop goes each time it loads, which takes about 11 seconds on the S23. Save those positions in files instead.
3. **Load in pieces without it showing.** Keep the ground, roads, water and flat distant trees for the whole map in memory, since they are cheap. Load only close detail, well ahead of the car, in the background and a little each frame. Swap near and far versions at distances where the change can't be seen, and test at top speed in every car.
4. **Quality levels.** Low for mid-range phones, medium for phones like the S23, high for laptops and ultra for desktops. Each sets draw distance, plant density, shadows, 3D resolution, traffic count, mirror and glow. Pick one from the device at first start and let the player change it.
5. **Lighter building blocks for phones.** Smaller compressed textures, merged small objects to cut the 500 to 1,000 draw calls, and the cheapest shadows that still look good.

A mid-range phone is needed to check the 30 fps target. None has been tested.
