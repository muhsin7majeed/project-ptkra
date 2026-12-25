# Direction and open requests

This is the running record of what the owner has asked for. Read it before planning. Add new requests here, and move finished ones to the [roadmap](roadmap.md). Last updated 2026-12-25.

## What the game should feel like

A peaceful, good-looking tropical place that is a pleasure to drive around. The reference for mood is *art of rally*: stylised, colourful and alive rather than realistic. Its developer describes the look as [a minimalistic take on nature](https://gamingbolt.com/art-of-rally-interview-art-style-development-and-more), with lush grass, smooth terrain, bushy trees and flat colour.

## Standing decisions

- **Roads and water are real.** Every road, river and coastline follows the map. Kerala was chosen for its road network.
- **The theme is open.** Buildings, plants, vehicles and props can come from any tropical place. Mix what blends together. Nothing has to be Indian or Keralan.
- **Source models, don't make them.** Browse Sketchfab and similar sites, and look at pictures before downloading. Ask before modelling anything in code. Roads, banks and water that must follow the map are the exception.
- **People only if they are detailed.** No blocky characters. Leaving people out is better than bad ones.
- **It must run on phones.** Prefer models and effects that work everywhere. Measure on a phone, not only on the laptop.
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
- Add the real pocket roads and connecting lanes, drivable, not only the main loop.
- Make the vegetation much denser and more varied.
- Bring the plain stretches up to the level of the shop streets.
- Add potholes and worn patches. Put them on chosen stretches, not everywhere.
- Compare each area with aerial and street images.

**Light and mood**
- Improve lighting and overall mood in the direction above.
- Better rain from the driver's seat. The old droplet effect was removed on 2026-12-25 because it looked bad.
- Thunder and lightning, later.

**Sound**
- Impact sounds and effects when the car hits something.
- A different engine sound for each car.
- Engine and horn sounds for traffic.
- Better sound overall: tyres by surface, wind, rain, birds, insects and water.

**Traffic**
- More kinds of vehicle, sourced.
- Traffic on the smaller roads, kept light. Kumarakodi Road now has half as much as the highway.

**Replace what was built in code**
- Autorickshaw, buses, shopfronts, road blocks, boats, power poles and the shared dashboard of the three new cars.

## Sourcing models

Search Sketchfab for downloadable models under CC BY or CC0. Search needs no key. The download API uses a token in `~/.config/sketchfab_token` on the owner's machine. Never print it or commit it.

For each model, check the preview, triangle and texture size, any real brands or logos, and signs that it was taken from another game. Keep the credit beside the file.

Found on 2026-12-25 and not yet inspected as files:

| Use | Model | Triangles |
| --- | --- | ---: |
| Autorickshaw | [Low Poly Autorickshaw](https://sketchfab.com/3d-models/none-c7c87455ad014b3f9fc8c9fb2d164a61) by Nirmal.Justin | 4,800 |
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
