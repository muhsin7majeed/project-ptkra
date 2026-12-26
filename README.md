# PTKR

A relaxed taxi-driving game set in northern Alappuzha, Kerala, on 25 km of roads that follow the real ones. It runs on Linux, Windows and Android, and is made with Godot.

[Roadmap](docs/roadmap.md) · [World guide](docs/alappuzha-world.md) · [Credits](CREDITS.md)

## Getting started

You need **[Godot 4.7.2](https://godotengine.org/download/archive/)** (the standard build, not .NET), Git, and about 2 GB of free space. Any computer from the last few years with Vulkan or OpenGL 3.3 will do.

1. Get the project. `--depth 1` skips the history and saves a long download.

   ```sh
   git clone --depth 1 https://github.com/muhsin7majeed/project-ptkra.git
   cd project-ptkra
   ```

2. Let Godot prepare the models, textures and sounds. This is needed once and takes from half a minute to a few minutes. A few errors about a missing font are normal here, because the font is not prepared yet.

   ```sh
   godot --headless --path . --import
   ```

3. Play.

   ```sh
   godot --path .
   ```

If you would rather not use a terminal, open Godot, choose **Import**, pick `project.godot`, wait for the import to finish and press **F5**. If the `godot` command is not found, use the full path of the program you downloaded.

### On an Android phone

1. In Godot, open **Editor, Manage Export Templates** and install the 4.7.2 templates.
2. Install a JDK 17 and the Android SDK, and give Godot both folders under **Editor Settings, Export, Android**. Godot's [Android guide](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html) covers each step.
3. Turn on USB debugging on the phone, plug it in and build with a debug key:

   ```sh
   mkdir -p .scratch
   export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$HOME/.local/share/godot/keystores/debug.keystore"
   export GODOT_ANDROID_KEYSTORE_RELEASE_USER=androiddebugkey
   export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=android
   godot --headless --path . --export-release "Android Preview" .scratch/ptkra.apk
   adb install -r .scratch/ptkra.apk
   ```

   That is where Godot keeps its debug key on Linux. On Windows it is in `%APPDATA%\Godot\keystores`, on a Mac in `~/Library/Application Support/Godot/keystores`.

## Playing

Pick **Start** on the title screen. After the opening (any key skips it), pick a photo, sign the licence and choose a car at the showroom. Test drives are free. The first car comes with a loan, and the bank collects a payment every in-game morning at 6. Drive to the registration office in Thottappally, then look for people at the stops: their request appears when you are close, and stopping beside them accepts it. Press **E** or **A** to accept, fill up or enter the showroom, **Tab** or **D-pad up** for the phone, **M** for the map, and **Esc** or **Start** to pause and see every control. Everything saves automatically, and Continue resumes on the road nearest to where you stopped. An unfinished ride is dropped without payment. Careers from before version 0.5 are kept as `career.cfg.old`. To drive the hill test road, run `godot --path . res://scenes/hills/hill_map.tscn`. For standalone Quickstep free drive, run `godot --path . res://scenes/world/north_alappuzha.tscn`.

### Career clock and weather

New careers and saves from before the clock update start at **17:00**. One real minute advances the clock by 12 minutes, even when the car is stopped. A full day takes two hours of play. The clock saves with career transactions, every 30 seconds while driving and on normal exit. Time stands still while the game is closed.

Sunset is around **18:30**. Streetlights and shop signs switch on then. Press **H / LB** for headlights, **,** and **.** for indicators, and **J** for hazard lights. The first morning is always fine; showers come about every six in-game hours after that. Weather follows a repeating six-hour in-game cycle, so Continue restores the same conditions offline. Rain darkens the asphalt and leaves puddles that dry gradually. Heavy showers bring lightning, and the thunder follows after a delay that suits the distance. Turn the flashes off in Settings if you prefer. Grip and braking are unchanged. Standalone scenes keep their fixed lighting.

### Driving

Steer with **A/D**, the **arrow keys**, or the **left stick**. Accelerate with **W / Up / right trigger**, and brake with **S / Down / left trigger**. Once stopped, press the brake again for reverse, or keep holding it for a moment. Press **R** or the gamepad's **top face button (Y / Triangle)** to reset.

Hold **Space** or the gamepad's **left face button (X / Square)** for the handbrake, and **G** or **click the left stick** for the horn. Each career car has its own. Side roads have a low hump just before the main road. Tyres leave black marks when they slide on asphalt and brown tracks on earth.

Hold the **right mouse button** and move the mouse to look around. The view stays where you leave it while the car is parked, and returns behind the car when you drive off. In reverse the camera moves to the front to show the way back. Press **C** or **click the right stick** to go through the near, driver's seat, far and bonnet views. Quickstep has no driver's seat.

The northern loop starts on the Thottappally coast. Follow the road toward Pallana and over Kumarakodi Bridge, then turn back on the inland road at Karuvatta. The signed Kanakaalipalam local connector is an alternate way across the inland half and has a signed gravel dead end with a turnaround. The career has 18 named stops and always lists four passenger requests. The card shows one of them: press **E** or the **bottom face button (A / Cross)** to accept, or **X** or the **right face button (B / Circle)** to pass. Press **M** or **Back / Select**, or click the round map, to open the big map with every request and its route. Fares depend on distance, with more at night and in rain, and a ride without a knock earns a tip. Follow the marked route, stop inside the bay and wait for the passenger. The decline button also cancels an accepted fare, without pay. Press **F3** for the developer readout. Earnings reset when you restart standalone free drive; the career wallet is saved. Road geometry and attribution are in `assets/maps/north_alappuzha/`.

Start the original fare scene with `godot --path . res://scenes/world/coast_road.tscn`. Pull into the marked bay by Coast Road Tea and stay stopped while the passenger walks up. If you pull away early, they wait for you to try again. Follow the road to Tide Point and stop in the marked beach bay to earn ₹120. Restart the scene to try the fare again; earnings are not saved yet.

To feel the shifts and test top speed, run `godot --path . res://scenes/test/quickstep_speed_strip.tscn` and hold **W** (or the right trigger). The straight is flat and long enough to reach fifth gear and settle near 150 km/h. The original handling lab is still available with `godot --path . res://scenes/test/vehicle_lab.tscn`.

To try Kiri ’86, open `scenes/test/kiri86_speed_strip.tscn` and press **F6**, or run `godot --path . res://scenes/test/kiri86_speed_strip.tscn`. Press **H** or the **left bumper (LB / L1)** to toggle the headlights and dim red tail lights. Braking lights the red lamps at full brightness even with the headlights off. Reverse uses separate white lamps. Quickstep remains the standalone free-drive car.

### Settings and builds

Settings has pages for picture, sound and driving, kept in `settings.cfg`, apart from the career.

Press **N** or **RB / R1** for the next radio station. Starting a new career renames the old one to `career.cfg.old`.

To export, install the Godot 4.7.2 templates, then run:

```sh
mkdir -p .scratch/release/windows .scratch/release/linux
godot --headless --path . --export-release "Windows Desktop"
godot --headless --path . --export-release "Linux"
```

### Sound desk

When the game runs from Godot, **F4** opens a slider for every sound while you drive, and **Copy numbers** puts the changes on the clipboard. The game's own levels are in `scenes/career/sound_mix.gd`. Exports only have the desk if their preset lists the custom feature `dev_tools`, as Android Preview does. A store build must not.

### Checks

After importing, run every check (one to two minutes), or name the ones you need:

```sh
tools/run_checks.sh
tools/run_checks.sh career jobs
```

`tests/playthrough.gd` plays the opening of a career with real key presses and then a gamepad. After changing lanes, stops, planting or shop streets, run `godot --headless --path . -s tools/bake_grove.gd` to save the new plant and home positions. It takes about half a minute.

Quickstep's source and license are in `assets/vehicles/quickstep/`. Kiri ’86 is by Daniel Zhabotinsky, licensed under CC BY 4.0; see [`assets/vehicles/kiri86/SOURCE.md`](assets/vehicles/kiri86/SOURCE.md). The other player cars are also his; see [`assets/vehicles/cars/SOURCE.md`](assets/vehicles/cars/SOURCE.md). Traffic cars are listed in [`assets/vehicles/pack/SOURCE.md`](assets/vehicles/pack/SOURCE.md). The earlier car comparison page is a separate tool in `tools/model-review/`.
