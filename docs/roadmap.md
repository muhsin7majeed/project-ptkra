# PTKR roadmap

See [direction and open requests](direction.md) for the standing decisions and everything asked for so far.

PTKR is a single-player taxi simulator about weighty driving and relaxed exploration. Start with a financed used car, drive it to registration, then take fares or explore on your own terms. Repaying the loan should give the work a purpose without making fares a grind. Free driving stays available after repayment.

## Playable now

- **Opening:** five slow views of the real map with a radio host in subtitles, a driving licence to fill in, and a showroom.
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

### Done

- **Milestones 1 to 5** (2026-12-26): foundations, career start, cars and taxi look, work and people, and the home area.
- **Steps 1 to 5 of the road to v1** (2026-12-26): solid ground; traffic that steers; camera, handbrake, horns, tyre marks and potholes; clean road joins, speed humps and a calm opening; real engine sounds, ABS, reverse, menu sounds and settings pages.
- **Smoothness** (2026-12-26): the game sat right at its limit of 16.7 ms a frame, and laptops slow to a third of their speed when hot, so turning stuttered. The small map is now one shape, distant plants share one draw, heavy plants are simplified, and the 3D resolution drops a step by itself when frames come late. While turning on a hot laptop, late frames went from 2 to 7% down to 0.2% or less.

### Road to v1

v1 is an Android release on Google Play, with the app ID `com.ptkra.drive`. Work through these one at a time, with the owner playing after each.

| Step | What | Done when |
| --- | --- | --- |
| 6. Interface (built 2026-12-26, owner to try) | One new style for buttons, cards, the phone, showroom and touch keys, with icons and larger text. Player portraits on the licence. Steering by buttons, wheel or tilt. Choose the car first, then version and colour, then the loan. Nothing goes off a phone's screen | The owner chose the **Open road** style on 2026-12-26: the game's own world behind plain white text, in `scenes/career/style.gd`. All screens are built. Portraits are Avataaars, composed for this game. The owner still has to try it on a phone, tilt steering above all, which could not be tested without one |
| 7. Light and sky (built 2026-12-26, owner to judge) | Warm yellow lamps everywhere, no white ones. Sunrise and sunset that colour the sky, clouds, water, fog and land | The colours of the day are one table in `scenes/world/daylight.gd`. Best seen between 17:45 and 19:15, and from 5:15 to 6:30. Porch, shop, pump and street lamps are one draw call. Evening and night drives are worth taking for their own sake |
| 8. Rain (next) | Research how to draw rain artistically, and why it looks wrong in headlights at night. Wet roads that reflect, puddles that splash, drops on the car and the glass, working wipers, longer braking and less grip | The owner enjoys driving in it, by day and by night |
| 9. World and effects | The owner's assets below. Light tyre smoke, dust and exhaust, never overdone. Beach sand that drags and slides | Towns look like Kerala, still at 60 fps |
| 10. First drive | Short prompts for driving, pickup, petrol, phone and payments | A new player finishes a ride without help |
| 11. Music and radio (built early, 2026-12-26) | Sourced tracks with clear rights, on a radio that can be switched off | Every track is credited. The owner still has to judge the tracks, and Malayalam or Indian music with clear rights would be welcome |
| 12. An ending for v1 | The story ends when the player earns the Kiri ’86. They can then keep taking fares, buy the other cars, or just drive | Playable from start to end |
| 13. Beta | Store file (AAB) from its own preset without `dev_tools`, signing key, a smaller download (the APK is 323 MB; check Google Play's size limit and split or shrink the assets), privacy policy, age rating, store text and pictures. Cheaper phones, long drives, heat | 12 testers for 14 days, if Google requires it for the account |
| 14. v1 | Fix what the beta finds, then release | |

Light and rain moved ahead of the first-drive prompts on 2026-12-26, because the owner wants drives to be beautiful and testers will judge the first evening. Every step must keep 60 fps on the hot laptop; `tools/run_checks.sh` can't see that, so measure it.

### Open notes from the owner

Fixed notes are removed from here once the owner is happy with them.

| Note | Where |
| --- | --- |
| Typing M in the licence name opened the map | Fixed 2026-12-26. Keys only work on the screen that is showing |
| Screens change too suddenly, and cars drop onto the ground | Built 2026-12-26, owner to judge. The screen dims while the scene changes, and the camera glides in behind the car |
| Show off a new car after buying it | Built 2026-12-26, owner to judge. The camera walks round it, then moves to the road |
| Menu sounds are harsh, like hit marks | Done 2026-12-26: the owner chose wood |
| Sound levels are not right | The owner's levels from the sound desk are in `scenes/career/sound_mix.gd`, 2026-12-26. The desk stays for development builds only (custom feature `dev_tools`). Music and effects have separate volumes |
| Radio with several styles, calm by default | Built 2026-12-26: six stations, N to change. Owner to judge the tracks |
| Take "X to go back" off the test drive | Moved to the pause menu, 2026-12-26 |
| Map label on the driving screen | Moved to the big map, title and credits, 2026-12-26. OpenStreetMap allows this for games |
| Black box behind the speedometer | Gone 2026-12-26. Speed now sits in a dial of engine revs, owner to judge |
| Touch controls only on phones, key names only on computers | Checked 2026-12-26 |
| Setup steps for someone new | In the README, tried on a fresh copy |
| Shadows move tick by tick when parked | Left as it is, 2026-12-26. The clock runs 12 times faster than real life, and the choice is small steps or a constant shimmer. Skyrim shipped with steps too. Holding shadows while parked was tried and dropped as a trick |
| A line across the screen divides shadow quality | Fixed 2026-12-26, owner to confirm. It was the end of the shadows' range; they now thin out over half of it |
| Signs, posts, plants and boats without shadows | Fixed 2026-12-26, owner to confirm |
| Traffic cones have no physics | Fixed 2026-12-26 on the highway too. They stand up again once the player is far away |
| Engines | Owner is happy after a quick test, 2026-12-26. Horns and loudness still to judge |
| Steering wheel, tilt or buttons on phones; review the touch controls | Built in 6, under Settings, Driving. Owner to try on the phone |
| Some settings go off the screen on phones | Fixed in 6, owner to confirm |
| The car selection screen is cluttered | Built in 6: car, colour and payment on their own pages. Owner to try |
| White lights should become warm; better sunrises and sunsets | Built in 7, 2026-12-26. Owner to judge |
| Rain feels basic and looks odd at night | 8 |
| Smoke from tyres and exhaust, without overdoing it | 9 |
| Beach sand should feel like a beach | 9 |
| Water should not reset the car. Let the wheels dip in, then stop the car at some depth or set it down on the nearest land. Waves where it drives | After v1, not a priority |

### Assets the owner suggested

Checked 2026-12-26. Everything we use must be free to redistribute in a paid or advertised app, and most need fewer triangles first.

| Asset | Verdict |
| --- | --- |
| [Old water tank](https://sketchfab.com/3d-models/old-water-tank-of-an-indian-village-38fe175574ec49c98feb0d7844fa7d1b) | Use. CC BY, 872 triangles |
| [Post box](https://sketchfab.com/3d-models/indian-post-box-59fba50057104b9c9322e4827813ab05), [letterbox](https://sketchfab.com/3d-models/old-indian-letterbox-6e03e2d626f94355acb20fd0885f306d) | Use. CC BY, about 2,000 each |
| [Modern home](https://sketchfab.com/3d-models/modern-home-elevation-2-b60667f5569d438b856582cd3fa8396d), [single storey home](https://sketchfab.com/3d-models/single-storey-building-model-3415cc62e5b64302b2c5be86e8b9981f) | Use. CC BY, 7,600 and 22,800; simplify the second |
| [Police station](https://sketchfab.com/3d-models/indian-bike-driving-3d-police-station-a309e8f1860944f495a18b1ce837bd8e) | Use once. CC BY, 10,700 |
| [Very old house](https://sketchfab.com/3d-models/indian-house-old-3beb064c1ae841c5beb556b5aa267036) | Already in the game. Make it rarer and keep it to the outskirts |
| [Electricity pole](https://sketchfab.com/3d-models/electricity-pole-7cb81ca1f1f045889cf5917b9ead7817) | Maybe. CC BY, but 42,000 triangles, and Kerala's poles are concrete |
| [High voltage line](https://sketchfab.com/3d-models/power-lines-high-voltage-electricity-1e59aeb1068144d1baba87d7cc97023b) | Maybe, far off. CC BY, 171,000 triangles, so it needs a much simpler copy |
| [Mango trees](https://sketchfab.com/3d-models/tropical-mango-trees-6997814540f14929bf13cf3828b5dc90), [rally trees](https://sketchfab.com/3d-models/gravel-rally-tree-pack-27-trees-3-seasons-65da19fc1a4449a988f8dbaf2513ae59) | Try one mango tree simplified to about 1,000. The rally trees are European |
| [Golf GTI](https://sketchfab.com/3d-models/1992-volkswagen-golf-gti-mk2-1fb8f26b105445fbaa98ca2577f7067e) | Not without the maker's permission. Its licence (CC BY-NC-SA) forbids commercial use of the model itself, so taking off the logo and name changes nothing. Look for a free hatchback like it |
| Jeep Wrangler, three petrol stations, police car, ambulance, temple, stylised palms, two mobile towers, second electricity pole | Can't use: not offered as free downloads. Look for free ones like them |
| Collections: [modular](https://sketchfab.com/agung.ihackstuff/collections/best-ever-free-modular-49dede611b674a66998c55b73ffcb562), [plants](https://sketchfab.com/william.sayin/collections/plants-vegetation-and-flora-b957b3c8d829477ebbc63aa73450a314) | Mostly desert, Viking, pine and birch. The bamboo (18,800) and hanging plants (CC BY) could suit us. Only the first 24 of each were checked |

**After v1:** the south coast (Thrikkunnappuzha, Pathiyankara, Azheekal) with the stand and hired drivers, then Vagamon. Water that behaves like water, more traffic models, more kinds of people, riders on two-wheelers and people in towns are wanted but not placed. The Windows and Linux builds stay working, but Android comes first.

**Phone targets:** a steady 60 fps on phones like the S23 and at least 30 on mid-range ones. Notes are in [saving time on phones](direction.md#saving-time-on-phones) and the [performance plan](direction.md#performance-plan).

## V1 acceptance

- The laptop holds a steady 60 fps on representative drives. Phone targets are above.
- Every asset's creator is credited inside the game.
- From a fresh save, the player can choose a used car, register it, complete or cancel repeatable jobs, repay a loan, quit, and continue in a standalone Windows build. A trip can use an alternate route without losing pay, and at least one fare uses a pocket road. No duplicate payment or blocked future jobs after quitting mid-fare.
- Chase and first-person cameras are usable for a full trip. Keyboard and physical gamepad both work, including menus, slow manoeuvres and reversing. Registration and repayment don't stop someone from taking a free drive.
- Main roads visibly continue past the playable area, and every exit has a road block that keeps the car inside. Roads and water follow the mapped network.
- The driving HUD has no developer text, and fares can be accepted or declined with keyboard and gamepad.
- Light left-hand traffic runs on the career loop without blocking fare bays. No box houses or flat untextured ground remain beside that loop.
- The district has recognizable routes and landmarks, weather that changes, and legible roads and guidance by day and night. Near-road assets look coherent at driver height. The engine and shifts remain audible under acceleration and at cruise.
- Profile representative driving, including rain at night, on Iris Xe and RTX 3060 Ti before naming minimum specs. Record the actual resolution, preset, and frame times. Ship with asset and map attribution.

## Later

**Phones and maps (v2, owner's idea of 2026-12-26).** The driver starts with an old keypad phone and a paper map to unfold and read, with no small map on the screen. Later they buy a smartphone, which looks and works like a real one: it adds the small map, clients from a ride app, and a digital map with sights and photo spots nearby. Exploring uncovers the map: sights, petrol pumps and new kinds of fares appear once the player has been there. The paper map should still show every road, so nobody is ever lost, and the fog should hide places rather than roads. The two ideas belong together: exploring fills the paper map by hand, and the smartphone is the reward that saves the trouble.

Expand the district when fares or free drives outgrow the existing map, moving the road blocks outward along the roads already laid. Consider Panoor and Thrikkunnappuzha first, then Arattupuzha, Karthikappally, Haripad, and Kayamkulam. Fictional ride-hailing, calls from repeat customers, and ad hoc roadside requests can all feed the same trip system. Buyable infotainment and reversing cameras improve convenience; basic navigation can't depend on equipment. Houseboat traffic, more cars, seasons, live weather, iOS and web are later work.
