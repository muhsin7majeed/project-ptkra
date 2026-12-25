# PTKR roadmap

PTKR is a single-player taxi simulator about weighty driving and relaxed exploration. Start with a financed used car, drive it to registration, then take fares or explore on your own terms. Repaying the loan should give the work a purpose without making fares a grind. Free driving stays available after repayment.

## Playable now

- **Career:** buy Kiri ’86 on a provisional loan, register it, then take two repeating fares. The inland fare has two routes with the same payout. Purchase, registration, earnings and repayments are saved. Quitting mid-fare drops that fare without payment.
- **Driving:** chase and right-hand driver's seat views, a turning steering wheel, working lights, keyboard and gamepad input. An Android preview has touch controls.
- **Day and weather:** a saved two-hour day with dusk, streetlights, clouds, rain and drying roads.
- **World:** the 4.9 km loop, a coastal pocket lane, the Kanakaalipalam connector and a gravel spur. Sourced buildings and planting cover the coast from registration to the bridge approach, and the connector. The rest of the loop still has flat ground, box houses and simple palms.

Quickstep remains in standalone free drive. The HUD and menu are prototypes.

## Visual target

Concept images supplied on 2026-12-25 set the direction: a bright, slightly painterly Kerala with deep green roadsides, a yellow taxi, busy small towns, open water and a quiet, readable HUD. They are a mood target, not a map or a feature list. The [world guide](alappuzha-world.md#visual-target) compares each place with the current game.

| Area | Target | Current gap |
| --- | --- | --- |
| Taxi | Yellow, with a lit TAXI roof sign and plates | Red car with nothing marking it as a taxi. Deferred; Kiri stays as it is for now |
| Cars | Modern hatchback, sedan, compact SUV and van | One playable career car, a 1980s coupe |
| Cockpit | Clear gauges, centre and side mirrors, visible dashboard | Dark dashboard, unreadable gauges, no working mirrors |
| HUD | Map, speed, wallet and time in small panels | Developer text, control hints and RPM over the view |
| Fares | A card with passenger, route, price, Accept and Decline | Text line; stopping in the bay accepts |
| People | Varied passengers waiting at shelters, people in towns | One passenger model, nobody else |
| World edge | Roads and water run on into the distance | The loop is closed; no road leads out |
| Traffic | Cars, buses, autorickshaws, motorcycles and cyclists | No traffic |
| Roadside | Layered trees, walls, footpaths, poles and wires | Palms over open grass; no poles or footpaths |
| Menu | Logo, garage with car stats, job list | Title and one button |

## Development order

Each step should leave a playable build. Compare it with the target from the driver's seat and chase view, and measure frame times on Iris Xe on mains power before moving on.

1. **Make the world continue past the loop.** Keep the current loop as the playable area. Extend the real roads beyond it: NH66 north over the Thottappally Spillway Bridge, the coastal road south toward Panoor, and NH66 south toward Haripad. Close each one with a believable road block that stops the car, and leave the road, land and water visible beyond it. Compare the rivers, canals and sea edge with the map and add the missing water near the roads. Build the extensions so a later expansion can move the block instead of rebuilding the road. See [the world guide](alappuzha-world.md#roads-beyond-the-playable-area).
2. **Clean up the driving screen.** Replace the prototype text with a HUD for speed, map, wallet, clock and the current fare, and move control hints to a pause or help screen. Turn the fare offer into a card with Accept and Decline. Keep it usable with keyboard, gamepad and touch. Keep developer readouts behind a debug toggle.
3. **Fill in one reference street, then the loop.** Use Pallana as the test: layered broadleaf trees behind the palms, shopfronts close to the road, footpaths, compound walls, poles with wires, and green direction signs in English and Malayalam. Check its frame time, then carry the kit through Kumarakodi Bridge, Pallana East, Karuvatta and the Thottappally sea edge. Build divided NH66 as its own pass. Replace every box house and simple palm on the career loop.
4. **Offer a choice of used cars.** Fix Kiri's dashboard lighting and gauges first. Then add at least two cars that pass the cockpit, driving and rights checks in [vehicle candidates](vehicle-candidates.md). Build the garage around cars that exist: preview, price and measured stats. Existing saves keep Kiri.
5. **Introduce light left-hand traffic.** Start with cars on one stable route. Check turns, oncoming vehicles and cars following a stopped taxi without blocking fare bays. Then add an autorickshaw, a bus and two-wheelers. Prototype a live centre mirror alongside following traffic, and measure its cost on desktop and Android before adding side mirrors.
6. **Put people into the trips.** Add varied passengers waiting at shelters and shops, and a few people in towns. Add destinations and a short job list. Keep basic navigation free. Tune fares, car prices and repayment against real trip times so free driving stays rewarding.
7. **Prepare the Windows build.** Finish the title screen and settings, check saves and recovery, test both input methods, profile representative drives, verify credits and play through an exported build. Use the acceptance criteria below to decide whether it ships.

## V1 acceptance

- From a fresh save, the player can choose a used car, register it, complete or cancel repeatable jobs, repay a loan, quit, and continue in a standalone Windows build. A trip can use an alternate route without losing pay, and at least one fare uses a pocket road. No duplicate payment or blocked future jobs after quitting mid-fare.
- Chase and first-person cameras are usable for a full trip. Keyboard and physical gamepad both work, including menus, slow manoeuvres and reversing. Registration and repayment don't stop someone from taking a free drive.
- Main roads visibly continue past the playable area, and every exit has a road block that keeps the car inside. Roads and water follow the mapped network.
- The driving HUD has no developer text, and fares can be accepted or declined with keyboard and gamepad.
- Light left-hand traffic runs on the career loop without blocking fare bays. No box houses or flat untextured ground remain beside that loop.
- The district has recognizable routes and landmarks, weather that changes, and legible roads and guidance by day and night. Near-road assets look coherent at driver height. The engine and shifts remain audible under acceleration and at cruise.
- Profile representative driving, including rain at night, on Iris Xe and RTX 3060 Ti before naming minimum specs. Record the actual resolution, preset, and frame times. Ship with asset and map attribution.

## Later

Expand the district when fares or free drives outgrow the existing map, moving the road blocks outward along the roads already laid. Consider Panoor and Thrikkunnappuzha first, then Arattupuzha, Karthikappally, Haripad, and Kayamkulam. Fictional ride-hailing, calls from repeat customers, and ad hoc roadside requests can all feed the same trip system. Buyable infotainment and reversing cameras improve convenience; basic navigation can't depend on equipment. Yellow taxi paint with a roof sign is also later work. Fuel use, houseboat traffic, more cars, complex seasons, live weather, Android, iOS and web are later work.
