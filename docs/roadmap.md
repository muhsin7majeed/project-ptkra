# PTKR roadmap

See [direction and open requests](direction.md) for the standing decisions and everything asked for so far.

PTKR is a single-player taxi simulator about weighty driving and relaxed exploration. Start with a financed used car, drive it to registration, then take fares or explore on your own terms. Repaying the loan should give the work a purpose without making fares a grind. Free driving stays available after repayment.

## Playable now

- **Career:** choose one of four used cars on a loan, register it, then pick from four open passenger requests between 18 named stops. Fares follow distance, with more at night and in rain and a tip for a clean ride. Purchase, registration, earnings and repayments are saved. Quitting mid-fare drops that fare without payment.
- **Menus:** title screen, garage, settings with four graphics levels, and a credits page read from `CREDITS.md`. All work with keyboard, mouse and gamepad. A new career sets the old one aside instead of deleting it.
- **Garage:** Kiri ’86 and three modern cars, Myna, Heron and Gaur, with a turntable, prices and measured speed, acceleration and braking.
- **Driving:** chase and right-hand driver's seat views, a turning steering wheel, live gauges, working lights, potholes that can be felt, and crashes with varied sound, sparks and shake. An Android preview has touch controls.
- **Day and weather:** a saved two-hour day with dusk, streetlights, clouds, rain, puddles, lightning and drying roads.
- **World:** the 4.9 km loop and 20.7 km of real small streets, planted throughout, with 750 homes, sourced shop streets, boats and parked scooters. Trees, poles and guard stones stop a car. NH66 is a divided highway.
- **Screen:** a turning map with the route, a big map with every request, speed, wallet, clock, and a pause screen listing the controls.
- **Sound:** an engine for each car, traffic engines and horns, birds, insects, wind, water, surf, rain, thunder and rough ground.
- **Traffic:** cars, a farm truck, buses and autorickshaws keep left on the loop, queue behind a stopped taxi and pass when it is safe. A few slow vehicles use the small streets.
- **Edges:** NH66, the coastal road and four side roads continue past the playable area behind road blocks. See [roads beyond the playable area](alappuzha-world.md#roads-beyond-the-playable-area).

Quickstep remains in standalone free drive.

## Visual target

Concept images supplied on 2026-12-25 set the direction: a bright, slightly painterly tropical place with deep green roadsides, a yellow taxi, busy small towns, open water and a quiet, readable HUD. They are a mood target, not a map or a feature list. The [world guide](alappuzha-world.md#visual-target) compares each place with the current game.

| Area | Target | Current gap |
| --- | --- | --- |
| Taxi | Yellow, with a lit TAXI roof sign and plates | Red car with nothing marking it as a taxi. Planned in milestone 3 |
| Cars | Modern hatchback, sedan, compact SUV and van | All but the van; paint colours are fixed |
| Cockpit | Clear gauges, centre and side mirrors, visible dashboard | Side mirrors don't reflect; the new cars share one dashboard |
| Fares | A request card with the passenger's face | Card and map list route, price and distance; no face |
| People | Varied passengers waiting at shelters, people in towns | One passenger. Nobody walks in the towns: the first attempt looked wrong and was removed on 2026-12-26 |
| Traffic | Cars, buses, autorickshaws, motorcycles and cyclists | No two-wheelers with riders |
| Menu | Logo, garage with car stats, job list | All there; the logo is plain lettering |

## Development order

### Milestones

Approved on 2026-12-26. Details are in [career design](career-design.md).

1. **Foundations.** The map split into sections, a new save format, and a 2 km hill test road on its own ground with height.
2. **Career start.** Licence intro, dealer, test yard, bank and registration.
3. **Cars and taxi look.** The new cars in order, versions, plates, roof sign and indicators.
4. **Work and people.** Roadside passengers, phone, regulars and fuel.
5. **Home area finished.** Highway works, name boards, road signs, petrol pumps and landmarks. This could be a first public demo.

Then decide on the south coast (Thrikkunnappuzha, Pathiyankara, Azheekal) with the taxi stand and hired drivers, and on the hills.

Before a public release: a start on a real Windows machine, timing on the RTX 3060 Ti, an icon and a store page. Wipers, music, more traffic models, people in towns and riders on two-wheelers are wanted but not placed yet.

**On hold: phones.** The owner chose on 2026-12-25 to finish the desktop game first. Work on the look and content first. The S23 long-drive test, phone quality levels and the mid-range target are written up in the [performance plan](direction.md#performance-plan). Keep the Android build working, but don't spend time on it until the owner asks.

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
