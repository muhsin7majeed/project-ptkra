# Direction and open requests

This is the running record of what the owner has asked for. Read it before planning. Add new requests here, and move finished ones to the [roadmap](roadmap.md). Last updated 2026-12-26.

## What the game should feel like

A peaceful, good-looking tropical place that is a pleasure to drive around. The reference for mood is *art of rally*: stylised, colourful and alive rather than realistic. Its developer describes the look as [a minimalistic take on nature](https://gamingbolt.com/art-of-rally-interview-art-style-development-and-more), with lush grass, smooth terrain, bushy trees and flat colour.

## Standing decisions

- **Roads and water are real.** Every road, river and coastline follows the map. Kerala was chosen for its road network.
- **The theme is open.** Buildings, plants, vehicles and props can come from any tropical place. Mix what blends together. Nothing has to be Indian or Keralan.
- **Source models, don't make them.** Browse Sketchfab and similar sites, and look at pictures before downloading. Ask before modelling anything in code. Roads, banks and water that must follow the map are the exception.
- **People only if they are detailed.** No blocky characters. Leaving people out is better than bad ones.
- **Relaxed tone.** A calm drive through a lush Kerala, with varied roads and landscapes. The player can't fail. The story and career are in [career design](career-design.md).
- **Android first for v1.** Since 2026-12-26 the goal is a Google Play release, app ID `com.ptkra.drive`. Desktop builds keep working and keep their full look.
- **It must run on phones, steadily.** Phones like the Galaxy S23 (Snapdragon 8 Gen 2) hold 60 fps. Mid-range phones hold at least 30 fps. Steady matters more than the average: the owner sees drops on the S23 now, so judge the slowest 1% of frames and long drives, not only typical frames.
- **Desktop keeps the full look.** Phones may get their own settings, models and shortcuts. Never lower the desktop version to suit a phone.
- **Credit everyone.** Every asset is listed in [CREDITS.md](../CREDITS.md) and shown on a credits screen in the game.
- **Mixed look.** Softer, flatter colours on plants and land; fairly detailed cars.
- **Crashes stay light.** Sound, sparks and camera shake, with no damage or repair costs. Vary the mix so no two hits feel the same.
- **Keep the map scale.** Leave out real lanes that don't fit at 0.365.
- **Taxi look is open again.** On 2026-12-26 the owner asked about yellow paint, a roof sign and Indian plates. Built on 2026-12-26: plates, roof sign, indicators and a choice of paint.
- **The loop is the playable area for now.** Main roads continue past road blocks, and the map will grow outward along them.

## What the real place looks like

From the owner's Street View screenshots and aerial images, compared with the game on 2026-12-25, before the whole loop was planted and its lanes added:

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

Done by 2026-12-26: real small streets and dense planting around the whole loop, potholes, rain from the driver's seat, thunder and lightning, the big map, nature sounds, light traffic on small streets, sourced shops, buses, boats and road blocks.

### Play-through fixes

From the owner's first play-through, all done on 2026-12-26:

| Report | Cause | Fix |
| --- | --- | --- |
| Stutter at speed | Brake lights, hazards and headlights switched a material's emission on and off. The engine rebuilt a shader each time, freezing a frame for 70 to 200 ms. New models did the same on first sight | Lamps change brightness only. `warm_up.gd` draws one of everything behind the loading screen |
| Slow car change in the garage | Each car was thrown away and rebuilt | All four stay built. A change takes under 1 ms |
| Freeze after pressing Drive | The world was built in one step | Built in steps behind a loading screen with a bar |
| Car falls through the ground | The ground's collision ended 1,000 m from the centre of the map | It now reaches 2,500 m. `tests/ground.gd` checks the whole map |
| Lost car returns to the start | One fixed reset point | R, water and falls put the car on the nearest road |
| Trees and bushes on roads | Early planting didn't know about the road out at Pallana junction or the wide mouths of lanes | Both are kept clear |
| Driving through trees and poles | No collision | Trunks, poles, guard stones, signs, lamps and scooters are solid |
| Things popping in | Models vanished at fixed distances | Low plants become pictures and shrink into the ground. Homes show from 290 m, poles from 280 m |
| People walking oddly | Fixed beats on the footpath | Removed |
| Short horn | A half-second recording | A sourced held horn, from taps to three-second blasts, longer the longer a driver waits. Drivers also complain about a slow taxi or one in their lane |

**Needs the owner's eye or ear**
- Overall light and mood, the rain and the lightning.
- Every sound. They were chosen and levelled by measurement, not by listening.
- Car prices, fares and loans: figures are in [career design](career-design.md#money). A careful scripted driver covers 1.3 km in about two minutes, for ₹305.
- The regulars' stories and the radio host's lines in `people.gd` and `intro.gd`. The Malayalam on boards needs a reader's check.

**Still open**
- Motorbikes and scooters with riders. None of the models found so far is good enough. Parked scooters are in.
- More kinds of people. One sourced man rides as the passenger. No woman was found that suits the style.
- Items from the 2026-12-26 review: see the [roadmap](roadmap.md#milestones).
- Power poles and the shared dashboard of the three new cars are still built in code, and so is the tea shop by the first pickup.
- A game icon.
- Compare each area with aerial and street images again.

## Candidate cars

Checked on 2026-12-26, by Daniel Zhabotinsky, who also made Kiri. All are CC BY 4.0 with no real brands. Each has a modelled cabin with its own dashboard, and separate steering wheel, wheels, indicators and number plates. They are left-hand drive, so the cabin must be mirrored, as Kiri's is. All five are the player's cars since 2026-12-26.

| Car | Suits | Triangles |
| --- | --- | ---: |
| [Ace '11](https://sketchfab.com/3d-models/ace-11-low-poly-model-055ff8a21b8d4d279debca089e2fafcd) | Small hatchback, already yellow. Best first pick | 18,432 |
| [Eugene MK6 '65](https://sketchfab.com/3d-models/eugene-mk6-65-low-poly-model-22732575b0644cc9b65cf21857288189) | Jeep, a common sight on Kerala roads. The best cabin of the five | 26,176 |
| [Urban '10](https://sketchfab.com/3d-models/urban-10-low-poly-model-2866efdfa943484391ef8313768e074d) | Compact SUV | 16,491 |
| [Carter '98](https://sketchfab.com/3d-models/carter-98-low-poly-model-3af773617c7f481da2ba5d307412ce35) | Large sedan, detailed cabin | 19,925 |
| [Kiri '10](https://sketchfab.com/3d-models/kiri-10-low-poly-model-7fd6e15785fa4aa9bfd6e31eb7c97ba6) | Modern sedan | 12,980 |

For traffic, his [LCT 3000 '95](https://sketchfab.com/3d-models/663a0953c038434a918cb85725c88ffa) box truck, [Sialia SW '68](https://sketchfab.com/3d-models/eea2291a90f04a4b860c9e74be14f2d6) wagon and [Shvan 92 Traveller](https://sketchfab.com/3d-models/c5134fcf8d2944b4b8800ec46fa02e17) van also fit. Only their previews have been looked at.

## Sourcing models

Search Sketchfab for downloadable models under CC BY or CC0. Search needs no key. The download API uses a token in `~/.config/sketchfab_token` on the owner's machine. Never print it or commit it.

For each model, check the preview, triangle and texture size, any real brands or logos, and signs that it was taken from another game. Keep the credit beside the file.

Found on 2026-12-25 and not used yet:

| Use | Model | Triangles |
| --- | --- | ---: |
| Tiled house | [Traditional House Designing](https://sketchfab.com/3d-models/none-a6318786f4d040b8b7c6f12929cf3fce) by ALEXMOt | 9,993 |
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

The whole loop now follows the pattern first tried at Kumarakodi: 20.7 km of real small streets, about 97,000 plants and 750 homes on mapped plots.

- `tools/extract_northern_loop.py` writes `lanes.json`: small roads cut at every junction, mapped building plots and fields. Add a box to its `AREAS` to cover more of the map. It leaves out a street when more than 40% of it runs within 17 m beside a road already kept.
- `north_layout.gd` loads the lanes, widens the playable edge around them and answers `lane_gap()` for anything that needs to keep clear.
- `road_map.gd` holds every drivable road and finds routes. Both maps and the fares use it.
- `grove.gd` decides where plants and homes go. `tools/bake_grove.gd` saves the result in `grove.res`, so loading only reads it. **Run it again after changing lanes, stops, planting, towns or homes.** The game warns and works them out slowly if the file is stale.
- Close plants load in 36 m squares around the car, a little each frame, and homes within 230 m. Distant trees are flat pictures over the whole map. Each plant changes between the two at its own distance.
- Run `tools/bake_far_plants.gd` after changing a tree.

## Measured on the laptop

Iris Xe on mains power, 2026-12-26, with traffic, typical / 95th percentile in ms. 60 fps needs 16.7 ms.

| 1920×1080, fullscreen | Coast | Pallana | Kumarakodi Road | NH66 |
| --- | --- | --- | --- | --- |
| High, day | 8.3 / 12.2 | 10.9 / 14.5 | 14.3 / 17.5 | 11.0 / 13.3 |
| High, storm at night | 7.8 / 11.6 | 8.4 / 11.2 | 10.0 / 12.8 | 8.4 / 10.6 |
| Medium, day | 8.6 / 11.1 | 9.5 / 11.9 | 11.1 / 14.0 | 8.7 / 10.9 |
| Low, day | 7.4 / 9.9 | 8.3 / 10.7 | 9.0 / 11.9 | 8.2 / 10.4 |

Loading the district takes 2.3 seconds in an exported build.

Longest frames at 137 km/h, High, fullscreen, with traffic, on three stretches of the loop: before the fixes about 80 frames over 22 ms, with freezes up to 150 ms. After, none by day and one at night. The laptop slows by about a quarter once it is hot, so compare versions back to back.

What one frame spends on High, from switching parts off at four places: plants 2 to 5 ms, shadows 2 to 3 ms, full resolution instead of 70% 1 to 2.5 ms, homes up to 1 ms. The mirror adds about 1 ms, and only from the driver's seat.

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

## Saving time on phones

In order of gain for effort. None has been tried on a phone since the S23 measurements above. The lamp fix, the loading screen and cheaper traffic decisions already help phones too.

1. Give phones the Medium level: one shadow picture, shorter shadow distance, fewer near plants, 80 to 85% resolution.
2. Drop tree shadows on Low and paint soft shade under trees instead.
3. Limit to a steady 30 fps on weak phones.
4. Merge each home into one mesh with one material. Two of the seven house models use 7 or 8 draws each, and one has 35,565 triangles.
5. Smaller textures. Several plants carry 1 MB pictures seen at a few hundred pixels.

**What was considered**

- **Fog** hides the far edge but saves nothing by itself. It saves time only when things beyond it are removed. The game already has haze, and thicker fog would spoil the open tropical light, so plants shrink away instead.
- **Occlusion culling**, skipping what is hidden behind buildings, suits cities. Here most cover is leaves, which can't hide anything reliably. Not worth it.
- **Baked lighting** doesn't fit a moving sun.
- **Pictures for far objects**, grouping identical objects, loading in squares and drawing everything once during loading are all in use. Godot's guide [recommends the last one](https://docs.godotengine.org/en/stable/tutorials/performance/pipeline_compilations.html) for this renderer, because it can't prepare shaders ahead of time.

**Rule for lamps:** never switch `emission_enabled`, or any other material feature, while driving. Change its strength.

## Phone check, 2026-12-26

Version 0.5.2 on the Galaxy S23, by touch: title, intro, licence, showroom, driving and Continue all work. First load about 21 s, later loads under 10 s. Storing textures compressed cut memory while driving from 2.2 GB to 1.2 GB. Keep `compress/mode=2` on every new texture used in the world, and at most 1024 pixels for vehicles.

Full resolution, High plants, typical / 95th percentile in ms, before the memory fix: lanes 16.0 / 33.0, Kumarakodi Road 13.2 / 20.2, Pallana 11.8 / 16.9, coast 12.3 / 16.3, NH66 10.0 / 12.8. Phones now start on Medium, which draws fewer pixels. Not tested: long drives and heat, and any phone below an S23.

## Performance plan

The 60 fps budget is 16.7 ms a frame and the 30 fps budget is 33.3 ms. Aim for 12 ms and 25 ms so a warm phone still has room.

1. **Find the drops first.** Record frame times during real drives on the S23, with what was on screen, for at least 10 minutes so heat shows. The current benchmark covers short camera flights only.
2. **Work out placements ahead of time.** Done for plants and homes on 2026-12-26. Loading took about 11 seconds on the S23 before that and has not been timed there since.
3. **Load in pieces without it showing.** Done on desktop. Keep the ground, roads, water and flat distant trees for the whole map in memory, since they are cheap. Load only close detail, well ahead of the car, in the background and a little each frame. Swap near and far versions at distances where the change can't be seen, and test at top speed in every car.
4. **Quality levels.** Desktop has four. Phones still need their own: low for mid-range phones, medium for phones like the S23, high for laptops and ultra for desktops. Each sets draw distance, plant density, shadows, 3D resolution, traffic count, mirror and glow. Pick one from the device at first start and let the player change it.
5. **Lighter building blocks for phones.** Smaller compressed textures, merged small objects to cut the 500 to 1,000 draw calls, and the cheapest shadows that still look good.

A mid-range phone is needed to check the 30 fps target. None has been tested.

## Car sound

Driving is the core of the game, so engines get the most care. Agreed 2026-12-26 after looking at how racing games do it.

- **How others do it:** older games blend several loops recorded at fixed revs, with separate sets for throttle on and off. A loop only sounds right within a small range of pitch. Forza Horizon 5 cuts recordings of an engine sweeping its revs into single cycles and joins them again.
- **What we do:** the same idea, worked out ahead of time so phones only play loops. `tools/engine_audio/build_loops.py` follows the revs through a real recording and makes a loop about every 20%, for pulling and for coasting. The game keeps neighbouring loops in step, cycle for cycle, so the blend sounds like one engine. The script scores each loop by how alike its cycles are, next to the original.
- **Whose engines:** Ace is a Renault 19, Zen a Renault Duster, Urban a Mini Cooper S, Eugene a Mercedes Sprinter diesel, Carter a Subaru WRX and the ’86 a Scion FR-S, which is a Toyota 86. All CC0.
- **Small things:** a sigh from turbos on lifting off, crackle from the Carter and the ’86 at high revs, a click of the gear lever, a muffled engine inside the cabin.
- **Tyres:** squeal follows how fast a tyre really slides beyond its grip, never the pedal or the steering key.
- **Loudness order:** engine, then traffic, then nature.
- **Not done:** gear whine in reverse, a starter motor, and echoes between buildings.
