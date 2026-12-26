# Alappuzha world guide

## Map and atmosphere

The playable district uses a compressed northern Alappuzha loop: Thottappally → Pallana/Kumarakodi Bridge → Karuvatta → NH66 → Thottappally, with the Kanakaalipalam connector as an alternate route. [Map provenance and reproduction](../assets/maps/north_alappuzha/SOURCE.md) explain the OpenStreetMap extract. Roads, rivers, canals and the shoreline follow that map, compressed to game scale. Don't invent a road or river to fill a gap. Distances, road widths, grip, bridge clearance, decorative buildings and some surface choices are game design, not a field survey.

Keep distinct foregrounds along the drive:

- **Thottappally coast:** narrow two-way asphalt, occasional rough sections, short shoulders, tight vegetation and frontage, and views that open toward water between settlements. The spillway and working coast are different places, not a continuous beach resort. [Planning Board reference (figures 6 and 25)](https://spb.kerala.gov.in/sites/default/files/2020-09/Kutanad_Large2.pdf).
- **Pallana and Kumarakodi:** compound walls, mixed flat-roof and tiled buildings, close palms and other greenery, overhead lines. Make the bridge legible with its bend, marked ends, raised sides, rail rhythm and poles. [Pallana memorial](https://www.dtpcalappuzha.com/destination/kumaranasan-memorial-pallana-kumarakodi) is a reference for the place and roof scale, not the bridge design; [bridge way](https://www.openstreetmap.org/way/636915486) identifies the crossing.
- **Kanakaalipalam and Karuvatta:** sheltered narrow lanes between clusters of houses, local shops or community buildings; inland stretches open out to water, paddy fields with banks, and palms farther back. [Connector listing](https://streets.openalfa.in/streets/kanakaalipalam-kumarakody-road-karuvattah-karthikappally) and [Karuvatta landscape](https://www.keralatourism.org/champions-boat-league/venues/karuvatta) are useful starting points.
- **NH66:** depict a completed, divided highway with two lanes in each direction, not the photographed construction condition. Give it smoother asphalt and clearer markings than coastal/local roads. Verify grade, median access, and safe left-hand turns at the connections; don't assume present-day construction imagery or map tags show finished access.

The aim is believable scale and composition, not a replica of every private house. Country roads should feel narrower even without traffic. Use irregular planted banks, walls, and shoulder margins before adding more buildings. Use damaged textures for ordinary wear; physical depressions need shaped surfaces and handling tests. Don't infer the surface of an untagged OSM road from a distant photograph.

## Visual target

The concept images described in the [roadmap](roadmap.md#visual-target) set mood, density and colour. They are not evidence of what stands at a real place. What is left after the 2026-12-25 scenery pass:

| Place | Target | Still to do |
| --- | --- | --- |
| Thottappally coast | Sea beside the road, guard rail, boats, warm sunsets over water | The mapped sea is farther from the road than in the images; brighter low sun on the water |
| Pallana | Shops and houses, trees over the road, wires, signs, people | More kinds of people and shopfronts |
| Kumarakodi Bridge | Wide blue river, visible piers, boats, black and yellow kerbs | Heavier concrete detail on the deck and piers |
| Kanakaalipalam | Shaded village lane | A few people away from the shops |
| Karuvatta | Small town with shops | A real landmark |

What makes the target feel full is layering: verge plants, then a wall or shopfront, then broadleaf trees, with palms above. Add the middle layers before more palms. Shade the road in towns, but keep openings to water and fields.

Where the images disagree with earlier decisions or with each other:

- **Bridge:** they show three different designs. Keep the mapped alignment and the modest concrete bridge. Improve its river, banks and kerbs instead of adding towers or arches.
- **NH66:** they show one lane each way. Keep the divided highway described above; the snapshot also maps separate carriageways on parts of it.
- **Landmarks:** the church, lighthouse and Chinese fishing nets are unverified at these places. Leave them out unless the map or a local reference confirms them. Prefer real landmarks such as the Kumaran Asan memorial.
- **Signs:** use real place names and proofread Malayalam. The lettering in the images is not reliable.

Leads to check before drawing new assets: the CC0 [lamp post, bench and bin set](https://opengameart.org/content/lamp-post-bench-trashcan) already used for the village bench, and Kenney's CC0 [City Kit Roads](https://kenney.nl/assets/city-kit-roads) for sign frames and highway lights. Utility poles, an autorickshaw, a bus, boats and people in local clothing still need suitable sources.

## Roads beyond the playable area

The current loop and its side roads stay the playable area. The world should still feel larger, so main roads carry on past it behind road blocks. The [OpenStreetMap snapshot](../assets/maps/north_alappuzha/SOURCE.md) covers all three main continuations and four closed side roads. Lengths are real distances; the game uses 0.365 of them.

| Exit | Continues toward | Mapped length available | Main ways |
| --- | --- | ---: | --- |
| Thottappally Junction | NH66 north, over the Spillway Bridge | about 2.2 km | 254643080, 1450002780, 1355631276, 1450002778 |
| Kumarakodi Junction, coast side | Coastal road south to Panoor and Thrikkunnappuzha | about 4.4 km | 50924262 |
| Karuvatta High School Junction | NH66 south to Haripad | about 2.4 km | 254643078 |

- `layout.boundary` is the edge of the playable area, 70 m outside the loop. A solid wall follows it, with a wire fence on dry land. Each road gets striped blocks and a road closed sign where it crosses. To open more of the map, widen the boundary; the blocks and fence move with it.
- The roads run well past the block so distance and haze hide their ends. Keep it that way, and don't end the ground or water in view.
- The Thottappally spillway estuary, Pamba channels, nearby ponds and small streams come from the map. The main river is the mapped Pallanayaar outline (332872272); canal way 50831986 is its centre line, not separate water.
- Call `layout.is_wet()` before placing anything. Rivers and the sea reset the car; ponds and streams are visual.
- Widening water or moving a bank for play is a design change. Record it in the map's source notes.

## Nearby side roads

The playable **Thottappally Lane** uses parts of [956609041](https://www.openstreetmap.org/way/956609041) and [799271308](https://www.openstreetmap.org/way/799271308) and has a career drop-off bay. The Kanakaalipalam gravel spur follows [802169798](https://www.openstreetmap.org/way/802169798); gravel and the turnaround are gameplay choices. Both join the parent roads at mapped junctions. Neither is a confirmation of current public access.

The Kumarakodi side loop [1234774161](https://www.openstreetmap.org/way/1234774161) and the connector-to-highway link [632716363](https://www.openstreetmap.org/way/632716363) are still candidates. Give any future fare stop room to turn. Use concrete or gravel on verified examples, or record the chosen surface as fictionalized.

## Editing the career coast through Pallana

The registration office and tea shop mark the two starting bays. The surrounding [houses and kiosks](../assets/environment/thottappally/SOURCE.md) are separate from the road builder. In `scenes/world/north_pickup_detail.gd`, each row places a model at a ring sample and a signed distance in metres from its centre. Positive and negative offsets face opposite sides of the road. Use a unique sample for each lot. Check orientation, scale and the collision box against the actual mesh when adding a model. Recheck placements if the road is resampled.

Past the second Thottappally Lane junction (sample 166), the road continues along the sea and turns inland at sample 353. Keep the seaward side open on the approach to that turn. The coastal planting ends at sample 468. Road textures cover the whole career loop. The standalone Quickstep loop keeps its original scenery.

The career crossing uses edge lines, alternating kerbs and amber markers to show the bend at night. Both railings follow the ramps. A continuous collision surface follows the inside face of each rail, 2.85 m from the centre, so individual posts do not catch the car. The three smaller bridges have the same smooth wall, because a bumper could wedge over their thin rail. `tests/bridges.gd` pushes a car along every railing. Keep the mapped alignment, road elevation and tyre grip unchanged when adjusting these visuals.

`north_pickup_detail.gd` adds concrete walls and planting to completed homes with enough space for a driveway on this stretch. Wall panels have collision; leave the centre open for the entrance. `north_alappuzha.gd` groups palms, shrubs and grass in 60 m squares so the long east–west approach doesn't render as a single row. `thottappally_ground.gdshader` blends grass and soil across the coastal and inland stretches. The two low roadside banks are visual only; the road geometry and grip are unchanged.

Run `tests/first_pickup_detail.gd`, `tests/north_pocket_roads.gd` and `tests/kumarakodi_bridge.gd`. Run the first check with rendering enabled as well: the headless renderer doesn't reliably report individual plant transforms. Drive both ways in chase and cockpit views to check sightlines, access and the transition onto the bridge.

## Editing the Kanakaalipalam connector

`scenes/world/kanakaalipalam.gd` dresses the career connector. House and shop rows use the same format as the coast, with samples along `layout.connector` (0 at Kumarakodi Road, 392 at NH66). The spur leaves at sample 83.

Ponds and the rice paddy across NH66 follow mapped outlines. The ground has no holes, so pond water sits just above it behind a low bank. Keep banks within 0.5 m of the outline: the pond near sample 215 is only 1.2 m from the shoulder. Ponds are visual and don't trigger water recovery. Tall plants stay out of the view between each pond and its nearest road; check that new buildings do too. `OPENINGS` lists stretches without roadside trees, including the approach to NH66.

Pond water needs its material registered in `career_weather.gd` to darken at night. Run `tests/kanakaalipalam.gd` headless and with rendering enabled, since only the rendered run checks individual plants.

## Editing the rest of the loop

`scenes/world/roadside.gd` dresses the career loop. It builds from fixed seeds, so the same code always gives the same district.

- `TOWNS` lists the shop streets as ring samples. They sit where the map has clusters of shops. Shop names in `shop_row.gd` are made up in local patterns (an owner, a family house, a deity, a saint or a cheerful word), checked against the map and local listings so they sound right. They are not real businesses. A name never repeats within a street.
- `shop_row.gd` sets out four sourced shops and hangs our own name boards on them. The boards glow after dark.
- `site_plan.gd` reserves plots for the dealer, pumps and landmarks; `places.gd` builds them. `highway_works.gd` and `lay_works()` in `north_alappuzha.gd` make NH66's building site: `layout.paved` is the asphalt, `layout.widths` everything cleared for the road. `signs.gd` finds clear ground for each board and sign and keeps plants out of the driver's view.
- `solids.gd` makes poles, guard stones, signs, streetlights and parked scooters solid. The grove does the same for tree trunks near the car. Both use physics layer 2, which the chase camera ignores.
- `grove.gd` plants the whole map and puts sourced homes on mapped plots. See [the finished areas](direction.md#the-finished-areas).
- `potholes.gd` digs potholes on chosen stretches and some small streets. The drive script reads the same positions, so wheels drop into what you see.
- `career_stops.gd` lists the fare stops. A stop on the loop widens the road; a stop on a small street uses its edge.
- `build_median()` divides NH66 from sample 1231. `median_gap()` keeps openings at junctions, side roads, fare stops and regular U-turns. The road is 8.2 m wide on each side of its centre line, narrowing at both ends.
- `lamp_sites()` spaces town lamps 48 m apart. The renderer lights at most eight lamps per mesh and the whole road is one mesh, so `career_weather.gd` lights only the five nearest. More than that leaves none for the headlights.
- Signs use mapped Malayalam names and the Noto font in `assets/fonts`.

Run `tests/roadside.gd` headless and rendered. It drives a ray along every lane and checks buildings, plants and water.

On 2026-12-25 at 2880×1620 on Iris Xe, a daytime camera sweep of each stretch had medians of 4.7–6.5 ms and 95th percentiles of 9.2–12.6 ms.

## Traffic

`scenes/traffic/traffic.gd` runs up to 14 vehicles between 95 m and 260 m from the player and recycles them out of sight. They follow the ring's samples in the left lane, so they need no separate path data. The career adds traffic when a drive starts; the world scene and its tests stay empty without it.

- Vehicles slow for bends, keep a gap and treat a taxi in the lane as part of the queue. A taxi inside a fare bay doesn't hold them up.
- After four seconds behind a stopped taxi they pass it. On two-lane roads they first wait for 75 m without oncoming traffic, and they never pass on a bridge.
- Traffic lamps glow at night but cast no light, because the road mesh is limited to eight lights.
- The centre mirror in `scenes/vehicle/mirror.gd` renders at 384×96 every other frame, only from the driver's seat.

On 2026-12-25 at 2880×1620 on Iris Xe, traffic added up to 1.2 ms to the median frame and the mirror up to 0.8 ms. The slowest measured case, Pallana by day from the seat, had a median of 11.0 ms and a 95th percentile of 15.7 ms. Check that place again before adding side mirrors. Android has not been measured.

`lane_traffic.gd` keeps up to four slow vehicles on the small streets. Each follows joined lanes to the end of the street and stops. No two routes share a street, since they could not pass each other.

Run `tests/traffic.gd` and `tests/streets.gd` with `--fixed-fps 60`, or both through `tools/run_checks.sh`.

## Weather and sound

- `rainfall.gd` keeps drops still in the world while a box of them follows the camera, so rain rushes at the windscreen at speed. Nothing falls under the car's roof.
- `storm.gd` adds lightning in heavy showers. Flickers stay at least a third of a second apart. Thunder arrives at the speed of sound.
- `nature_audio.gd` mixes birds, insects, wind, water, rain and rough ground. The cabin muffles them. Dry asphalt stays quiet on purpose: a constant tyre hiss was removed earlier because it was tiring.

## Art, rights and performance

Reuse existing 3D assets before building new ones. Check the game and local library first, then look online for models and materials that fit the district. Adapt scale, orientation, materials and detail as needed. Make new geometry only for a specific gap, such as terrain that must follow the road or a mapped shoreline. Record the source, licence and edits, and verify that the source files can be redistributed in the public repository. Mix sources if scale, materials and lighting agree. Test one stretch at driving height first, and budget repeated foliage for material count, transparency/shadows and distant detail, not just triangles. Preserve recognizable junctions while designing artwork independently. No Street View screenshots in Git or in the product, or as textures, geometry or map inputs. Keep rights and attribution beside any third-party source asset. [Poly Haven license](https://polyhaven.com/license) is a useful example of an asset license that permits redistribution in the public repo. Preview images and store pages can have different terms from game assets.
