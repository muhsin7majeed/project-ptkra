# Myna, Heron and Gaur

`hatchback.glb`, `sedan.glb` and `suv.glb` are the Compact, Sedan and SUV, and `minivan.glb`, `wagon.glb` and `pickup.glb` are traffic cars, from [Generic passenger car pack](https://sketchfab.com/3d-models/generic-passenger-car-pack-20f9af9b8a404d5cb022ac6fe87f21f5) by [Comrade1280](https://sketchfab.com/comrade1280), licensed under [Creative Commons Attribution 4.0 International](https://creativecommons.org/licenses/by/4.0/).

Changes: each car was cut out of the pack with `tools/extract_pack_car.py`, scaled to a real size, turned to face +Z and given separate lamp and wheel nodes. The pack's stand-in cabin was removed from the three playable cars. Textures are unchanged. The game adds its own right-hand cockpit, gauges, paint tint, tinted glass and lights. Myna, Heron and Gaur are fictional names.

To rebuild, download the pack GLB and run:

```sh
python tools/extract_pack_car.py pack.glb "Compact Body" 0.98 assets/vehicles/pack/hatchback.glb
python tools/extract_pack_car.py pack.glb "Sedan Body" 0.92 assets/vehicles/pack/sedan.glb
python tools/extract_pack_car.py pack.glb "SUV Body" 0.88 assets/vehicles/pack/suv.glb
python tools/extract_pack_car.py pack.glb "minivan body" 0.9 assets/vehicles/pack/minivan.glb --keep-cabin
python tools/extract_pack_car.py pack.glb "Wagon Body" 0.92 assets/vehicles/pack/wagon.glb --keep-cabin
python tools/extract_pack_car.py pack.glb "Pickup Body" 0.88 assets/vehicles/pack/pickup.glb --keep-cabin
```
