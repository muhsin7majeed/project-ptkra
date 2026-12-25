# Alappuzha world guide

## Map and atmosphere

The playable district uses a compressed northern Alappuzha loop: Thottappally → Pallana/Kumarakodi Bridge → Karuvatta → NH66 → Thottappally, with the Kanakaalipalam connector as an alternate route. [Map provenance and reproduction](../assets/maps/north_alappuzha/SOURCE.md) explain the OpenStreetMap extract. Use that data for topology and junctions. Distances, road widths, grip, bridge clearance, decorative buildings and some surface choices are game design, not a field survey.

Keep distinct foregrounds along the drive:

- **Thottappally coast:** narrow two-way asphalt, occasional rough sections, short shoulders, tight vegetation and frontage, and views that open toward water between settlements. The spillway and working coast are different places, not a continuous beach resort. [Planning Board reference (figures 6 and 25)](https://spb.kerala.gov.in/sites/default/files/2020-09/Kutanad_Large2.pdf).
- **Pallana and Kumarakodi:** compound walls, mixed flat-roof and tiled buildings, close palms and other greenery, overhead lines. Make the bridge legible with its bend, marked ends, raised sides, rail rhythm and poles. [Pallana memorial](https://www.dtpcalappuzha.com/destination/kumaranasan-memorial-pallana-kumarakodi) is a reference for the place and roof scale, not the bridge design; [bridge way](https://www.openstreetmap.org/way/636915486) identifies the crossing.
- **Kanakaalipalam and Karuvatta:** sheltered narrow lanes between clusters of houses, local shops or community buildings; inland stretches open out to water, paddy fields with banks, and palms farther back. [Connector listing](https://streets.openalfa.in/streets/kanakaalipalam-kumarakody-road-karuvattah-karthikappally) and [Karuvatta landscape](https://www.keralatourism.org/champions-boat-league/venues/karuvatta) are useful starting points.
- **NH66:** depict a completed, divided highway with two lanes in each direction, not the photographed construction condition. Give it smoother asphalt and clearer markings than coastal/local roads. Verify grade, median access, and safe left-hand turns at the connections; don't assume present-day construction imagery or map tags show finished access.

The aim is believable scale and composition, not a replica of every private house. Country roads should feel narrower even without traffic. Use irregular planted banks, walls, and shoulder margins before adding more buildings. Use damaged textures for ordinary wear; physical depressions need shaped surfaces and handling tests. Don't infer the surface of an untagged OSM road from a distant photograph.

## Nearby side roads

The playable **Thottappally Lane** uses parts of [956609041](https://www.openstreetmap.org/way/956609041) and [799271308](https://www.openstreetmap.org/way/799271308) and has a career drop-off bay. The Kanakaalipalam gravel spur follows [802169798](https://www.openstreetmap.org/way/802169798); gravel and the turnaround are gameplay choices. Both join the parent roads at mapped junctions. Neither is a confirmation of current public access.

The Kumarakodi side loop [1234774161](https://www.openstreetmap.org/way/1234774161) and the connector-to-highway link [632716363](https://www.openstreetmap.org/way/632716363) are still candidates. Give any future fare stop room to turn. Use concrete or gravel on verified examples, or record the chosen surface as fictionalized.

## Editing the career coast through Pallana

The registration office and tea shop mark the two starting bays. The surrounding [houses and kiosks](../assets/environment/thottappally/SOURCE.md) are separate from the road builder. In `scenes/world/north_pickup_detail.gd`, each row places a model at a ring sample and a signed distance in metres from its centre. Positive and negative offsets face opposite sides of the road. Use a unique sample for each lot. Check orientation, scale and the collision box against the actual mesh when adding a model. Recheck placements if the road is resampled.

Past the second Thottappally Lane junction (sample 166), the road continues along the sea and turns inland at sample 353. Keep the seaward side open on the approach to that turn. The coastal planting ends at sample 468. Road textures continue across Kumarakodi Bridge (sample 490) and fade out between samples 516 and 528. The standalone Quickstep loop keeps its original scenery.

The career crossing uses edge lines, alternating kerbs and amber markers to show the bend at night. Both railings follow the ramps. A continuous collision surface follows the inside face of each rail, 2.85 m from the centre, so individual posts do not catch the car. Keep the mapped alignment, road elevation and tyre grip unchanged when adjusting these visuals.

`north_pickup_detail.gd` adds concrete walls and planting to completed homes with enough space for a driveway on this stretch. Wall panels have collision; leave the centre open for the entrance. `north_alappuzha.gd` groups palms, shrubs and grass in 60 m squares so the long east–west approach doesn't render as a single row. `thottappally_ground.gdshader` blends grass and soil across the coastal and inland stretches. The two low roadside banks are visual only; the road geometry and grip are unchanged.

Run `tests/first_pickup_detail.gd`, `tests/north_pocket_roads.gd` and `tests/kumarakodi_bridge.gd`. Run the first check with rendering enabled as well: the headless renderer doesn't reliably report individual plant transforms. Drive both ways in chase and cockpit views to check sightlines, access and the transition onto the bridge.

## Editing the Kanakaalipalam connector

`scenes/world/kanakaalipalam.gd` dresses the career connector. House and shop rows use the same format as the coast, with samples along `layout.connector` (0 at Kumarakodi Road, 392 at NH66). The spur leaves at sample 83.

Ponds and the rice paddy across NH66 follow mapped outlines. The ground has no holes, so pond water sits just above it behind a low bank. Keep banks within 0.5 m of the outline: the pond near sample 215 is only 1.2 m from the shoulder. Ponds are visual and don't trigger water recovery. Tall plants stay out of the view between each pond and its nearest road; check that new buildings do too. `OPENINGS` lists stretches without roadside trees, including the approach to NH66.

Pond water needs its material registered in `career_weather.gd` to darken at night. Run `tests/kanakaalipalam.gd` headless and with rendering enabled, since only the rendered run checks individual plants.

## Art, rights and performance

Reuse existing 3D assets before building new ones. Check the game and local library first, then look online for models and materials that fit the district. Adapt scale, orientation, materials and detail as needed. Make new geometry only for a specific gap, such as terrain that must follow the road or a mapped shoreline. Record the source, licence and edits, and verify that the source files can be redistributed in the public repository. Mix sources if scale, materials and lighting agree. Test one stretch at driving height first, and budget repeated foliage for material count, transparency/shadows and distant detail, not just triangles. Preserve recognizable junctions while designing artwork independently. No Street View screenshots in Git or in the product, or as textures, geometry or map inputs. Keep rights and attribution beside any third-party source asset. [Poly Haven license](https://polyhaven.com/license) is a useful example of an asset license that permits redistribution in the public repo. Preview images and store pages can have different terms from game assets.
