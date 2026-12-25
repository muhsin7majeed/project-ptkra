# Vehicles to evaluate for PTKR

Inspected the downloaded GLBs on 2026-12-25. The Compact, Sedan and SUV from the passenger car pack are now playable as Myna, Heron and Gaur. The others are not installed. Counts below are for whole files unless noted. Godot geometry checks used no textures; appearance, performance and cockpit visibility still need in-game tests. Keep Kiri ’86 as the career starter.

## Target lineup

The [visual target](roadmap.md#visual-target) shows ordinary modern cars under fictional names, plus a yellow taxi version. The taxi paint and roof sign are deferred. Fill these roles rather than matching a particular model:

| Role | Use | Status |
| --- | --- | --- |
| Compact hatchback | Affordable used starter | Myna |
| Sedan | Main taxi upgrade | Heron |
| Compact SUV | Later upgrade | Gaur. Two EcoSport models were tried and rejected on looks |
| Van | Larger groups, later | The pack's minivan drives in traffic; it needs a cockpit to be playable |
| Autorickshaw, bus | Traffic only | Built in `scenes/traffic/local_vehicles.gd`. A search on 2026-12-25 found no suitable CC0 or CC BY model |
| Motorcycle, scooter, bicycle | Traffic only | Needs models with riders |

A playable car needs a right-hand cockpit with readable gauges, a steering wheel that can turn, separate wheels, paint that can be recoloured taxi yellow, and a place for the roof sign. Remove real badges and names. Some candidates under local review derive from other games. Keep those out of the repository unless the original authors' permission is confirmed.

## Adding a car

1. Cut it out with `tools/extract_pack_car.py`, or supply a GLB with `body`, `glass`, `lamps_front`, `lamps_rear` and `wheel_fl`, `wheel_fr`, `wheel_rl`, `wheel_rr` nodes, facing +Z on the ground. The pack still has a minivan, wagon, coupe and pickup.
2. Copy a scene such as `scenes/vehicle/sedan.tscn`. Set mass, torque, collision box, lamps, the driver's eye and the dashboard position. `cabin.gd` builds the right-hand cockpit from those values.
3. Measure top speed, 0–60 km/h and stopping distance in game. Add them with a name and price to `scenes/career/cars.gd`.
4. Run `tests/garage.gd`. It checks wheels, steering side, gauges, rain and headlights for every listed car.

## Inspected models

| Source and creator | Triangles | Suggested use |
| --- | ---: | --- |
| [Generic passenger car pack](https://sketchfab.com/3d-models/generic-passenger-car-pack-20f9af9b8a404d5cb022ac6fe87f21f5) · Comrade1280 | 69,312 | First choice for parked cars and later traffic. Ten bodies in a rotated display layout. The compact has 7,257 triangles including four separate wheels. Wheel pivots are within 0.027 model units of their bounding-box centres. Extract one car at a time. |
| [Generic Cars Kit](https://sketchfab.com/3d-models/generic-cars-kit-e7bd96dc1db64649bc4a9965a9215c00) · Jungle Jim | 93,707 | The taxi alone is 9,487 triangles and 7.20 units long. Resize before parking it. Its front-left wheel pivot is 2.56 units from the wheel centre, so correct the pivots before driving. |
| [1995 Fiat Punto GT](https://sketchfab.com/3d-models/free-1995-fiat-punto-gt-48db6facb4b64e99b60f36b8c01185e1) · Lionsharp Studios | 35,164 | The tyres share one mesh spanning both axles; so do the rims. Separate them and check the cabin before considering a playable car. |
| [BMW M3 E30](https://sketchfab.com/3d-models/free-bmw-m3-e30-ac3c7013434e403e8faff87948caf422) · Martin Trafas | 117,261 | Separate rims and tyres, with the first tyre pivot centred. Check the interior before a free-drive trial. The creator links additional Blender files and textures; check their terms separately. |
| [2021 Honda E](https://sketchfab.com/3d-models/free-honda-e-detailed-interior-2021-814cf3f8cfd64594b1c4f96e873c3cef) · Alex Murias | 2,186,735 | Detailed steering, dashboard and lamps, but 58 materials and 37 images. Too dense for the first trial. The creator offers the unsubdivided model on request. |

All five list [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Keep author, title, source, license and modification notes with any imported files. Review included textures and branding separately. For moving cars check independent wheels, pivots, lights and scale against Kiri. Measure material and texture cost before repeating cars along a route.

## Hold outside public source

These listings use Sketchfab Free Standard. Permission to redistribute raw files in a public repository is unconfirmed.

- [2018 Honda Odyssey Elite](https://sketchfab.com/3d-models/honda-odyssey-elite-2018-36f5ebdde1954bd58573b60b77500e36) · geyges, 319,864 triangles. An embedded rig name references FM7. That does not establish origin; keep excluded pending verification. Prefer the generic minivan for traffic.
- [City Props Collection volume 1](https://sketchfab.com/3d-models/city-props-collection-volume-1-32b8b82bb1e9489c993799c91967a916) · TampaJoey, 400–8,000 triangles per prop. Bus shelter, benches, streetlights, utility boxes and drains. Also marked NoAI. Use the existing CC0 alternatives unless source redistribution is cleared.
