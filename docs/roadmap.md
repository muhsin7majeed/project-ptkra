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
| Taxi | Yellow, with a lit TAXI roof sign and plates | Red car with nothing marking it as a taxi. See stage A below |
| Cars | Modern hatchback, sedan, compact SUV and van | All but the van; paint colours are fixed |
| Cockpit | Clear gauges, centre and side mirrors, visible dashboard | Side mirrors don't reflect; the new cars share one dashboard |
| Fares | A request card with the passenger's face | Card and map list route, price and distance; no face |
| People | Varied passengers waiting at shelters, people in towns | One passenger. Nobody walks in the towns: the first attempt looked wrong and was removed on 2026-12-26 |
| Traffic | Cars, buses, autorickshaws, motorcycles and cyclists | No two-wheelers with riders |
| Menu | Logo, garage with car stats, job list | All there; the logo is plain lettering |

## Development order

The six desktop milestones agreed on 2026-12-25 are built. The owner's first play-through on 2026-12-26 led to the fixes under [play-through fixes](direction.md#play-through-fixes) and to this order. Effort is a rough guess: S is under a day of work, M a few days, L a week or more.

The career, story and new areas are being designed in [career design](career-design.md). Once approved, its order of work replaces stages A to C and F below.

### A. Make it a taxi

Cheap, and seen on every drive. The owner asked how hard each is; none has been approved to build yet.

| Item | Effort | Notes |
| --- | --- | --- |
| Indian number plates | S | Taxis have black letters on yellow, private cars black on white. Kiri and the candidate cars below have separate plate meshes. The pack cars need a small plate added |
| Lit TAXI roof sign | S | Find a model first. Lit when free, off with a passenger |
| Yellow or black-and-yellow paint | S | Body paint is a separate material on every car. Offer it as a choice in the garage |
| Indicators | S | Kiri and the candidates have separate indicator lenses. The pack cars need small lamps. Keys, a dashboard arrow, a tick sound and automatic cancelling |
| Wipers | M | Kiri's wipers aren't a separate part, so they need cutting out or adding. The windscreen drops must clear behind the blade |

### B. Better cars

The three newer player cars come from the same generic pack as the traffic and share one dashboard built in code. Replace them with Daniel Zhabotinsky's cars, which match Kiri: no real brands, modelled cabins, separate steering wheel, indicators and plates. See [candidate cars](direction.md#candidate-cars). M for the first, S for each one after. Keep the pack cars for traffic and add two or three from the same artist, such as the box truck, wagon and van.

### C. A game worth finishing

What the review found missing. Driving and scenery are ahead of the reasons to keep playing.

| Item | Effort | Why |
| --- | --- | --- |
| Passenger variety | M | One man, no words. Several people, a line or two of talk, and moods: in a hurry, carrying eggs, a sightseer |
| Different kinds of job | M | Every job is a plain A to B trip. Add timed airport-style runs, waiting trips, two stops, parcels and night calls |
| Goals after the loan | M | Rating, badges, a daily target, each stop's regulars |
| Running costs, lightly | S | Fuel and a wash or service. A choice to make, not a punishment. Owner to decide |
| First-time teaching | S | A few prompts in the first drive |
| Music or radio | S | The car is silent apart from its engine. Sourced tracks with clear rights |
| Icon and store page | S | Needed for any release |

### D. Desktop release

1. Start the Windows build on a real Windows machine: first start, saves, sound, fullscreen and a real gamepad.
2. Time it on the RTX 3060 Ti and name minimum and recommended specs.
3. Version number and release page.

### E. Phones

Still on hold. The content above matters more on phones, where people play for a few minutes at a time: the present game is about three hours to own every car, with one kind of job. [Saving time on phones](direction.md#saving-time-on-phones) lists the performance work.

### F. More of the world

People walking in towns, with proper paths and crossings; riders on two-wheelers; a larger map.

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
