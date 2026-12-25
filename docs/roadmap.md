# PTKR roadmap

See [direction and open requests](direction.md) for the standing decisions and everything asked for so far.

PTKR is a single-player taxi simulator about weighty driving and relaxed exploration. Start with a financed used car, drive it to registration, then take fares or explore on your own terms. Repaying the loan should give the work a purpose without making fares a grind. Free driving stays available after repayment.

## Playable now

- **Career:** choose one of four used cars on a provisional loan, register it, then take two repeating fares. The inland fare has two routes with the same payout. Purchase, registration, earnings and repayments are saved. Quitting mid-fare drops that fare without payment.
- **Garage:** Kiri ’86 and three modern cars, Myna, Heron and Gaur, with a turntable, prices and measured speed, acceleration and braking. Later cars are bought from the wallet, and owned cars can be swapped. Older saves keep Kiri.
- **Driving:** chase and right-hand driver's seat views, a turning steering wheel, live gauges, working lights, keyboard and gamepad input. An Android preview has touch controls.
- **Day and weather:** a saved two-hour day with dusk, streetlights, clouds, rain and drying roads.
- **World:** the 4.9 km loop with shop streets at Pallana, Karuvatta and Thottappally, homes, trees, power lines and road signs, plus a coastal pocket lane, the Kanakaalipalam connector and a gravel spur. NH66 is a divided highway. Shops and streets light up after dark.
- **Screen:** a turning map with the route, speed, wallet, clock, fare requests to accept or decline, and a pause screen listing the controls. Works with keyboard, gamepad and touch.
- **Traffic:** cars, private buses and autorickshaws keep left on the loop in both directions, slow for bends, queue behind a stopped taxi and pass when it is safe. The driver's seat has a live centre mirror.
- **Edges:** NH66, the coastal road and four side roads continue past the playable area behind police barricades, with the mapped estuary, rivers and streams around them. See [roads beyond the playable area](alappuzha-world.md#roads-beyond-the-playable-area).

Quickstep remains in standalone free drive.

## Visual target

Concept images supplied on 2026-12-25 set the direction: a bright, slightly painterly tropical place with deep green roadsides, a yellow taxi, busy small towns, open water and a quiet, readable HUD. They are a mood target, not a map or a feature list. The [world guide](alappuzha-world.md#visual-target) compares each place with the current game.

| Area | Target | Current gap |
| --- | --- | --- |
| Taxi | Yellow, with a lit TAXI roof sign and plates | Red car with nothing marking it as a taxi. Deferred; Kiri stays as it is for now |
| Cars | Modern hatchback, sedan, compact SUV and van | All but the van; paint colours are fixed |
| Cockpit | Clear gauges, centre and side mirrors, visible dashboard | Side mirrors don't reflect; the new cars share one dashboard |
| Fares | A request card with the passenger's face | Card has route, price and distance; no passenger shown |
| People | Varied passengers waiting at shelters, people in towns | One passenger model, nobody else |
| Traffic | Cars, buses, autorickshaws, motorcycles and cyclists | No two-wheelers; the connector and lanes have no traffic |
| Menu | Logo, garage with car stats, job list | Garage with stats; no logo or job list |

## Development order

Each step should leave a playable build. Compare it with the target from the driver's seat and chase view, and measure frame times on Iris Xe on mains power before moving on.

1. **Bring in the real road network, area by area.** Desktop comes first. Kumarakodi and the coast from Thottappally to Pallana are done. Next is Kumarakodi Road from the bridge through Pallana East to Karuvatta. Junctions, navigation and light traffic should work on any road. Let mapped building outlines and land use decide where houses, groves and fields go.
2. **Keep the desktop game quick.** Save plant and building positions instead of working them out on every load, and load close detail in pieces once the finished areas need it. Watch loading time and the slowest frames on the laptop.
3. **Spread the look across the map.** Give each new area the Kumarakodi treatment as its lanes go in, comparing it with aerial and street images. Add potholes and worn patches. Replace the shops, vehicles and props built in code with sourced ones.
4. **Make it sound alive.** Give each car its own engine. Add impacts with effects, tyre sounds by surface, traffic engines and horns, wind, rain, birds and water. This doesn't depend on the other steps, so parts can be done at any time.
5. **Widen traffic and weather.** Add more sourced vehicles and light traffic on the lanes. Add rain that looks good from the driver's seat, then thunder and lightning.
6. **Put people into the trips.** Only with detailed characters. Add destinations and a short job list. Keep basic navigation free. Tune fares, car prices and repayment against real trip times.
7. **Prepare the releases.** Finish the title screen, settings and a credits screen that shows everyone in [CREDITS.md](../CREDITS.md). The credits screen comes sooner if the game is shared widely before then. Also check saves and recovery, test every input method, profile representative drives, verify credits and play through exported builds. Use the acceptance criteria below to decide whether it ships.

**On hold: phones.** The owner chose on 2026-12-25 to finish the desktop game first. The S23 long-drive test, phone quality levels and the mid-range target are written up in the [performance plan](direction.md#performance-plan). Keep the Android build working, but don't spend time on it until the owner asks.

## V1 acceptance

- The laptop holds a steady 60 fps on representative drives. Phone targets apply when phone work resumes.
- Every asset's creator is credited inside the game.
- From a fresh save, the player can choose a used car, register it, complete or cancel repeatable jobs, repay a loan, quit, and continue in a standalone Windows build. A trip can use an alternate route without losing pay, and at least one fare uses a pocket road. No duplicate payment or blocked future jobs after quitting mid-fare.
- Chase and first-person cameras are usable for a full trip. Keyboard and physical gamepad both work, including menus, slow manoeuvres and reversing. Registration and repayment don't stop someone from taking a free drive.
- Main roads visibly continue past the playable area, and every exit has a road block that keeps the car inside. Roads and water follow the mapped network.
- The driving HUD has no developer text, and fares can be accepted or declined with keyboard and gamepad.
- Light left-hand traffic runs on the career loop without blocking fare bays. No box houses or flat untextured ground remain beside that loop.
- The district has recognizable routes and landmarks, weather that changes, and legible roads and guidance by day and night. Near-road assets look coherent at driver height. The engine and shifts remain audible under acceleration and at cruise.
- Profile representative driving, including rain at night, on Iris Xe and RTX 3060 Ti before naming minimum specs. Record the actual resolution, preset, and frame times. Ship with asset and map attribution.

## Later

Expand the district when fares or free drives outgrow the existing map, moving the road blocks outward along the roads already laid. Consider Panoor and Thrikkunnappuzha first, then Arattupuzha, Karthikappally, Haripad, and Kayamkulam. Fictional ride-hailing, calls from repeat customers, and ad hoc roadside requests can all feed the same trip system. Buyable infotainment and reversing cameras improve convenience; basic navigation can't depend on equipment. Yellow taxi paint with a roof sign is also later work. Fuel use, houseboat traffic, more cars, complex seasons, live weather, Android, iOS and web are later work.
