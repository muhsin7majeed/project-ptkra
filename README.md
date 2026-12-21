# PTKR

A desktop taxi-driving game prototype set in a fictional coastal district. The current build has a roughly 1 km evening loop to drive in Quickstep, with one optional roadside fare.

Use Godot 4.7.2. Open `project.godot` in the editor and press **F5** for the coastal route. From a terminal at the project root:

```sh
godot --headless --editor --path . --import
godot --path .
```

Steer with **A/D**, the **arrow keys**, or the **left stick**. Accelerate with **W / Up / right trigger**, and brake with **S / Down / left trigger**. Once stopped, release and press the brake again for reverse. Press **R** or the gamepad's **top face button (Y / Triangle)** to reset.

For the fare, pull into the marked bay by Coast Road Tea and stay stopped while the passenger walks up. If you pull away early, they wait for you to try again. Follow the road to Tide Point and stop in the marked beach bay to earn ₹120. Restart the scene to try the fare again; earnings are not saved yet.

The original test road is still available with `godot --path . res://scenes/test/vehicle_lab.tscn`.

After importing, run the checks for the two scenes and the driving behavior:

```sh
godot --headless --path . --script tests/vehicle_lab_smoke.gd
godot --headless --path . --script tests/quickstep_drive.gd
godot --headless --path . --script tests/coast_route_smoke.gd
godot --headless --path . --script tests/coast_fare.gd
```

Quickstep's source and license are in `assets/vehicles/quickstep/`. The earlier car comparison page is a separate tool in `tools/model-review/`.
