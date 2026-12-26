# PTKR roadmap

See [direction and open requests](direction.md) for the standing decisions and everything asked for so far.

PTKR is a single-player taxi simulator about weighty driving and relaxed exploration. Start with a financed used car, drive it to registration, then take fares or explore on your own terms. Repaying the loan should give the work a purpose without making fares a grind. Free driving stays available after repayment.

## Playable now

- **Opening:** a flight along the real coast with a radio host in subtitles, a driving licence to fill in, and a showroom.
- **Showroom:** five new cars in three versions and nine colours, a price breakdown, a deposit, three loan offers, and free test drives in a fenced yard with cones, a slope and a rough patch.
- **Money:** the bank collects each morning. Paying on time and good ratings raise the credit score, which raises what the bank lends. A missed payment costs a small fee and some trust, never the car. Petrol is used up and bought at three pumps.
- **Cars:** Nila Ace, Kiri Zen, Nila Urban, Malabar Eugene, Malabar Carter, and the uncle's Kiri ’86, which isn't obtainable yet. All have modelled cabins, a working mirror, dials, indicators that cancel themselves, Indian plates and a lit roof sign.
- **Work:** people wait at 18 stops and their card shows only when the taxi is close. Each has a mood: easy, in a hurry, careful, or sightseeing. Knocks, potholes and speed cost stars. Six regulars ring and tell a story over four rides each. The Vazhi ride app opens after 25 rides with a 4.2 rating.
- **Phone:** bank, people and work, with the next goals.
- **Driving:** chase and right-hand driver's seat views, potholes that can be felt, and crashes with sound, sparks and shake but no damage. R returns to the nearest road.
- **Day and weather:** a two-hour day with dusk, streetlights, clouds, rain, puddles, lightning and drying roads.
- **World:** the 4.9 km loop and 20.7 km of small streets, 740 homes, shop streets, and landmarks near their real places: Kumaranasan memorial, a temple, a church, a mosque, a fish market and a highway restaurant. NH66 is under construction, as it is in real life.
- **Signs:** boards in Malayalam and English, and speed, school, hospital, bus stop, petrol, bump and bridge signs, all on clear ground.
- **Hill test:** `scenes/hills/hill_map.tscn` is 2.3 km of real road near Vagamon with 224 m of climb, tea rows and distant hills. It isn't linked to the career.
- **Menus:** title, settings with four graphics levels, credits, pause and big map. Keyboard, mouse and gamepad.

Quickstep remains in standalone free drive.

## Visual target

Concept images supplied on 2026-12-25 set the direction: a bright, slightly painterly tropical place with deep green roadsides, a yellow taxi, busy small towns, open water and a quiet, readable HUD. They are a mood target, not a map or a feature list. The [world guide](alappuzha-world.md#visual-target) compares each place with the current game.

| Area | Target | Current gap |
| --- | --- | --- |
| Taxi | Yellow, with a lit TAXI roof sign and plates | Done. Paint is the player's choice |
| Cars | Modern hatchback, sedan, compact SUV and van | All but the van |
| Cockpit | Clear gauges, centre and side mirrors, visible dashboard | Side mirrors don't reflect, and wipers don't move |
| Fares | A request card with the passenger's face | Card shows who, where, price and mood; no face |
| People | Varied passengers waiting at shelters, people in towns | One passenger. Nobody walks in the towns: the first attempt looked wrong and was removed on 2026-12-26 |
| Traffic | Cars, buses, autorickshaws, motorcycles and cyclists | No two-wheelers with riders |
| Menu | Logo, garage with car stats, job list | All there; the logo is plain lettering |

## Development order

### Milestones

Milestones 1 to 5, approved on 2026-12-26, are built:

1. **Foundations.** Roads drawn in sections, a new save format that sets old careers aside, and the hill test road.
2. **Career start.** Intro, licence, dealer, test yard, bank and registration.
3. **Cars and taxi look.** Five new cars and the uncle's, versions, colours, plates, roof sign and indicators.
4. **Work and people.** Roadside passengers, phone, regulars, ride app and petrol.
5. **Home area finished.** Highway works, boards, road signs, petrol pumps and landmarks.

**Next: the owner's play-through**, then a decision on new areas:

- **South coast:** Thrikkunnappuzha, Pathiyankara and Azheekal, with the taxi stand, hired drivers and the Kiri ’86.
- **Hills:** Vagamon as a second map or an update. The test road showed that the look, the speed and the driving all work. It needs a way to travel there, traffic, fares and weather.

Before a public release: a start on a real Windows machine, timing on the RTX 3060 Ti, and a store page. Wipers, music, more traffic models, more kinds of people, people in towns and riders on two-wheelers are wanted but not placed yet.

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
