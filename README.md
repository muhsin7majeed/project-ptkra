# PTKR

A desktop taxi-driving prototype. Take repeatable roadside fares or free drive on a 4.9 km loop based on real roads in northern Alappuzha. The original fictional Coast Road remains playable separately.

Project direction: [roadmap and V1 criteria](docs/roadmap.md) · [Alappuzha world guide](docs/alappuzha-world.md).

Use Godot 4.7.2. Open `project.godot` and press **F5** for the taxi career, or run these commands from the project root:

```sh
godot --headless --editor --path . --import
godot --path .
```

Choose a car in the garage and buy it with a prototype loan, starting at ₹600 for Kiri ’86. Then drive to the marked registration bay to unlock fares. Press **Esc** or **Start** to pause and see every control. Press **P** or **D-pad Down** to put your available earnings toward the loan. There is no interest or deadline. Purchase, registration, payments, and repayments save automatically. Pick **Garage** from the pause screen to buy another car from your wallet or swap to one you own. Starting a drive puts you on the Thottappally coast with your wallet and loan intact; an unfinished fare is dropped without payment. The career starts on the detailed stretch between the registration office and Thottappally Tea. For standalone Quickstep free drive, run `godot --path . res://scenes/world/north_alappuzha.tscn`.

### Career clock and weather

New careers and saves from before the clock update start at **17:00**. One real minute advances the clock by 12 minutes, even when the car is stopped. A full day takes two hours of play. The clock saves with career transactions, every 30 seconds while driving and on normal exit. Time stands still while the game is closed.

Sunset is around **18:30**. Streetlights switch on near registration, Thottappally Tea and Thottappally Lane. Press **H / LB** for Kiri’s headlights. The first shower starts around **19:36**, about 13 minutes after a 17:00 start. Weather follows a repeating six-hour in-game cycle, so Continue restores the same conditions offline. Rain darkens the asphalt, which dries gradually. Grip and braking are unchanged. Standalone scenes keep their fixed lighting.

### Driving

Steer with **A/D**, the **arrow keys**, or the **left stick**. Accelerate with **W / Up / right trigger**, and brake with **S / Down / left trigger**. Once stopped, release and press the brake again for reverse. Press **R** or the gamepad's **top face button (Y / Triangle)** to reset.

Hold the **right mouse button** and move the mouse to look around. Release to face forward again. In any career car, press **C** or **click the right stick** to switch between chase and the driver's seat. Quickstep has chase view only.

The northern loop starts on the Thottappally coast. Follow the road toward Pallana and over Kumarakodi Bridge, then turn back on the inland road at Karuvatta. The signed Kanakaalipalam local connector is an alternate way across the inland half and has a signed gravel dead end with a turnaround. For a fare, follow the map's pickup marker, stop inside the bay, and wait for boarding. The first career fare drops off on **Thottappally Lane**, a short side loop off the coastal road. For the fare from Pallana East to Thottappally NH66, take the Kanakaalipalam connector or continue via Karuvatta; the payout is the same. Stop in the marked drop-off bay to get paid once. The other job appears after a few seconds. In the career, each request shows its route and price first: press **E** or the **bottom face button (A / Cross)** to accept, or **X** or the **right face button (B / Circle)** to decline. The same decline button cancels an accepted fare. The round map points the way you are driving and marks the route. Press **F3** for the developer readout. Earnings reset when you restart standalone free drive; the career wallet is saved. Road geometry and attribution are in `assets/maps/north_alappuzha/`.

Start the original fare scene with `godot --path . res://scenes/world/coast_road.tscn`. Pull into the marked bay by Coast Road Tea and stay stopped while the passenger walks up. If you pull away early, they wait for you to try again. Follow the road to Tide Point and stop in the marked beach bay to earn ₹120. Restart the scene to try the fare again; earnings are not saved yet.

To feel the shifts and test top speed, run `godot --path . res://scenes/test/quickstep_speed_strip.tscn` and hold **W** (or the right trigger). The straight is flat and long enough to reach fifth gear and settle near 150 km/h. The original handling lab is still available with `godot --path . res://scenes/test/vehicle_lab.tscn`.

To try Kiri ’86, open `scenes/test/kiri86_speed_strip.tscn` and press **F6**, or run `godot --path . res://scenes/test/kiri86_speed_strip.tscn`. Press **H** or the **left bumper (LB / L1)** to toggle the headlights and dim red tail lights. Braking lights the red lamps at full brightness even with the headlights off. Reverse uses separate white lamps. Quickstep remains the standalone free-drive car.

After importing, run the checks for the scenes and the driving behavior:

```sh
godot --headless --path . --script tests/vehicle_lab_smoke.gd
godot --headless --path . --script tests/driving_audio.gd
godot --headless --path . --script tests/driving_camera.gd
godot --headless --path . --script tests/quickstep_drive.gd
godot --headless --path . --fixed-fps 60 --frame-delay 1 --script tests/quickstep_performance.gd
godot --headless --path . --script tests/coast_route_smoke.gd
godot --headless --path . --script tests/coast_fare.gd
godot --headless --path . --script tests/north_loop_smoke.gd
godot --headless --path . --script tests/north_fares.gd
godot --headless --path . --script tests/kiri86_drive.gd
godot --headless --path . --script tests/career.gd
godot --headless --path . --script tests/career_weather.gd
godot --headless --path . --script tests/first_pickup_detail.gd
godot --headless --path . --script tests/north_pocket_roads.gd
godot --headless --path . --script tests/kanakaalipalam.gd
godot --headless --path . --script tests/surroundings.gd
godot --headless --path . --script tests/driving_hud.gd
godot --headless --path . --script tests/roadside.gd
godot --headless --path . --script tests/garage.gd
godot --headless --path . --fixed-fps 60 --script tests/traffic.gd
godot --headless --path . --fixed-fps 60 --script tests/crash.gd
godot --headless --path . --script tests/lanes.gd
godot --headless --path . --script tests/credits.gd
```

Quickstep's source and license are in `assets/vehicles/quickstep/`. Kiri ’86 is by Daniel Zhabotinsky, licensed under CC BY 4.0; see [`assets/vehicles/kiri86/SOURCE.md`](assets/vehicles/kiri86/SOURCE.md). Myna, Heron and Gaur are by Comrade1280, also CC BY 4.0; see [`assets/vehicles/pack/SOURCE.md`](assets/vehicles/pack/SOURCE.md). The earlier car comparison page is a separate tool in `tools/model-review/`.
