# PTKR roadmap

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

Concept images supplied on 2026-12-25 set the direction: a bright, slightly painterly Kerala with deep green roadsides, a yellow taxi, busy small towns, open water and a quiet, readable HUD. They are a mood target, not a map or a feature list. The [world guide](alappuzha-world.md#visual-target) compares each place with the current game.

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

1. **Bring the plain stretches up to the shop streets.** The roads between towns still repeat the same houses, trees and grass. Go through them one at a time: the coast from Thottappally to Pallana, Kumarakodi Bridge to Pallana East, Pallana East to Karuvatta, the Kanakaalipalam connector, and NH66 on both sides of Karuvatta. Give each its own character from the map, such as paddy views, temple and school frontages, tea stalls, boatyards, fuel stations and roadside markets. Vary house colours, walls and gates. Compare each with the target from the driver's seat.
2. **Put people into the trips.** Add motorcycles, scooters and cyclists to the traffic. Add varied passengers waiting at shelters and shops, and a few people in towns. Add destinations and a short job list. Keep basic navigation free. Tune fares, car prices and repayment against real trip times so free driving stays rewarding.
3. **Prepare the Windows build.** Finish the title screen and settings, check saves and recovery, test both input methods, profile representative drives, verify credits and play through an exported build. Use the acceptance criteria below to decide whether it ships.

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
