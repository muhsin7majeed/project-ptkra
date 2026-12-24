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

## Editing the first career route

The registration office and tea shop mark the two starting bays. The surrounding [houses and kiosks](../assets/environment/thottappally/SOURCE.md) are separate from the road builder. In `scenes/world/north_pickup_detail.gd`, each row places a model at a ring sample and a signed distance in metres from its centre. Positive and negative offsets face opposite sides of the road. Use a unique sample for each lot. Check orientation, scale and the collision box against the actual mesh when adding a model. Recheck placements if the road is resampled.

`scenes/world/north_alappuzha.gd` groups palms and undergrowth into local batches. Planting clears the lots and leaves an opening toward the coast at the bend. `thottappally_ground.gdshader` blends grass and gravel into the original ground color outside the opening area; grip is unchanged. Run `tests/first_pickup_detail.gd` and `tests/north_pocket_roads.gd`, then drive both ways to check sightlines and access.

## Art, rights and performance

Prefer existing licensed materials and detailed models over more handmade placeholder houses, trees or grass. Mix sources if scale, materials and lighting agree. Test one stretch at driving height first, and budget repeated foliage for material count, transparency/shadows and distant detail, not just triangles. Preserve recognizable junctions while designing artwork independently. No Street View screenshots in Git or in the product, or as textures, geometry or map inputs. Keep rights and attribution beside any third-party source asset. [Poly Haven license](https://polyhaven.com/license) is a useful example of an asset license that permits redistribution in the public repo. Preview images and store pages can have different terms from game assets.
