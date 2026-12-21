# PTKR

A desktop taxi-driving prototype. The default build is a free drive on a 4.9 km loop based on real roads in northern Alappuzha. The existing fictional Coast Road and its roadside fare remain playable separately.

Use Godot 4.7.2. Open `project.godot` and press **F5** for the northern loop, or run these commands from the project root:

```sh
godot --headless --editor --path . --import
godot --path .
```

Steer with **A/D**, the **arrow keys**, or the **left stick**. Accelerate with **W / Up / right trigger**, and brake with **S / Down / left trigger**. Once stopped, release and press the brake again for reverse. Press **R** or the gamepad's **top face button (Y / Triangle)** to reset.

The northern loop starts on the Thottappally coast. Follow the road toward Pallana and over Kumarakodi Bridge, then turn back on the inland road at Karuvatta. The signed Kanakaalipalam local connector is an alternate way across the inland half. This is a free-drive map, with no fares yet. Road geometry and attribution are in `assets/maps/north_alappuzha/`.

Start the original fare scene with `godot --path . res://scenes/world/coast_road.tscn`. Pull into the marked bay by Coast Road Tea and stay stopped while the passenger walks up. If you pull away early, they wait for you to try again. Follow the road to Tide Point and stop in the marked beach bay to earn ₹120. Restart the scene to try the fare again; earnings are not saved yet.

To feel the shifts and test top speed, run `godot --path . res://scenes/test/quickstep_speed_strip.tscn` and hold **W** (or the right trigger). The straight is flat and long enough to reach fifth gear and settle near 150 km/h. The original handling lab is still available with `godot --path . res://scenes/test/vehicle_lab.tscn`.

After importing, run the checks for the scenes and the driving behavior:

```sh
godot --headless --path . --script tests/vehicle_lab_smoke.gd
godot --headless --path . --script tests/quickstep_drive.gd
godot --headless --path . --fixed-fps 60 --frame-delay 1 --script tests/quickstep_performance.gd
godot --headless --path . --script tests/coast_route_smoke.gd
godot --headless --path . --script tests/coast_fare.gd
godot --headless --path . --script tests/north_loop_smoke.gd
```

Quickstep's source and license are in `assets/vehicles/quickstep/`. The earlier car comparison page is a separate tool in `tools/model-review/`.
