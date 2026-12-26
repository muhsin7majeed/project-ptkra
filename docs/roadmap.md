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

### Road to v1

Agreed direction, 2026-12-26: v1 is an Android release on Google Play. The app ID is `com.ptkra.drive`. Work through these one at a time, with the owner playing after each. The causes were measured on 2026-12-26 from the owner's second play-through.

| Step | What | Cause found | Done when |
| --- | --- | --- | --- |
| 1. Solid ground (built 2026-12-26, owner to try) | Test yard, ramp, forecourts and landmark paving | Built facing down, so cars sink through and drive on the grass below | Wheels touch the paving everywhere, the ramp can be driven, and a check looks at what is touched, not only that something is |
| 2. Traffic that steers (built 2026-12-26, owner to try) | Cars, buses and lane traffic follow their front wheels, lean a little and turn their front wheels | Vehicles pivot about their middle along straight 2.2 m pieces. Rear wheels slide sideways at up to 1.6 m/s, and front wheels never turn | Rear wheels slide under 0.1 m/s, no sudden turns |
| 3. Camera and steering feel (built 2026-12-26, owner to try) | Chase camera with a little lag, look-ahead into bends, wider view with speed and slight body movement. Smoother keyboard and touch steering. Handbrake, horns, tyre marks, bigger potholes and dials fitted to each panel | The camera is fixed exactly 6.56 m behind and copies every turn. Roads are perfectly flat, so nothing moves on its springs | The owner likes it. The view key goes through near, driver, far and bonnet |
| 4. Pop-in and the intro (built 2026-12-26, owner to try) | Fade plants, homes and shadows in. Rebuild the intro as five still or slowly drifting shots with wind, waves and birds | Plants swap models in one frame at 18 to 54 m. The intro camera flies at 100 to 140 km/h, and up to 20% of its frames are uneven, because it is moved outside the smoothing | No visible swaps at 60 km/h, even motion in every shot |
| 5. Sound (built 2026-12-26, owner to judge by ear) | One loudness plan: engine first, then traffic, then nature. Separate sliders for each | At a standstill birds are as loud as the engine. Near the sea the surf is about 10 dB louder | Measured levels follow the plan, and the owner approves by ear |
| 6. Interface | One new style for buttons, cards, the phone, showroom and touch keys, with icons and larger text. Player portraits to choose from on the licence. Steering by buttons, wheel or tilt | Default engine buttons, small text on phones, initials instead of a face | The owner approves a sample screen before the rest is built |
| 7. First drive | Short prompts for driving, pickup, petrol, phone and payments | Nothing explains them | A new player finishes a ride without help |
| 8. Music and radio | Sourced tracks with clear rights, on a radio that can be switched off | Silent apart from effects | Every track is credited |
| 9. An ending for v1 | The uncle's story needs a satisfying stop on the home map | It ends with "a later version" | Decided 2026-12-26: the story ends when the player earns the Kiri ’86. They can then keep taking fares, buy the other cars, or just drive |
| 10. Beta | Store file (AAB), signing key, privacy policy, age rating, store text and pictures. Cheaper phones, long drives, heat | Only an S23 has been tested | 12 testers for 14 days, if Google requires it for the account |
| 11. v1 | Fix what the beta finds, then release | | |

Steps 1 to 5 come first because they affect every minute of play, and testers would report nothing else.

**Owner's notes from 2026-12-26**, placed with the step that touches the same thing:

| Note | Step |
| --- | --- |
| Front wheels turn slightly out of place when steering | Fixed in 2 |
| A wheel in the air stops turning at once | Fixed in 2 |
| R during a test drive takes the car out of the yard | Fixed in 2 |
| Handbrake on Space, with its own touch button | Fixed in 3 |
| Player horns, a different one for each car | Built in 3, levels in 5 |
| First-person dials look out of place. Plan: keep each model's own dashboard and fit the working dials into its panel, car by car. The model's printed dials can't be used as they are: they don't move, and mirroring the cabin for right-hand drive reverses their numbers | Built in 3. The Kiri and Urban models have no panel, so they get a small screen |
| Leave the camera where the player turns it until the car moves. Show the way back when reversing | Fixed in 3 |
| Tyre tracks on earth and skid marks on asphalt | Built in 3 |
| Bigger, more varied potholes that rock the car one wheel at a time | Built in 3, with photographed holes |
| The map opens underneath the touch controls | Fixed in 3 |
| Arrows on place boards can't be seen | Fixed in 3: large painted arrows, one row for each place |
| One old truck looks see-through | Fixed in 3 |
| Roads crash into each other and flicker where they meet | Fixed in 4. Every road stops at the edge of the one it joins, with a painted speed hump on side roads |
| Plants and buildings pop in and flicker | Built in 4 |
| Engine and driving sounds must satisfy people who love cars. Research how games do it; no basic loops | Built in 5. See [car sound](direction.md#car-sound) |
| Skid marks and squeal come too early, in normal turns and braking. Compare with ABS and other games | Fixed in 5: the brakes have ABS, steering asks only for the grip there is, and a tyre must really slide to squeal |
| Pothole sounds of their own, changing with speed and depth | Built in 5, one for each wheel |
| Menu sounds, in the spirit of a PlayStation menu | Built in 5 |
| Brake and reverse get in each other's way | Fixed in 5 |
| After reversing, the camera should keep looking back until the player drives off or moves it | Fixed in 5 |
| Turning in a slow full circle looks jerky, though the frame rate is steady | Open. The drawn turn was measured as even on the laptop; shadow shimmer was fixed. Ask the owner where they still see it |
| Shadows flicker and look coarse | Fixed in 5: tree shadows no longer sway, the sun moves in small steps, and High uses one steady shadow map |
| The loading screen picture is old and dim | Fixed in 5 |
| Group the settings into sections | Built in 5: Picture, Sound and Driving |
| Offer a steering wheel, tilt or buttons on phones | 6 |
| Review the touch controls | 6 |
| Some settings go off the screen on phones | 6 |
| The car selection screen is cluttered. Plan: choose the car first, then its version and colour, then the loan, one page at a time | 6 |

**After v1:** the south coast (Thrikkunnappuzha, Pathiyankara, Azheekal) with the stand and hired drivers, then Vagamon. Wipers, more traffic models, more kinds of people, riders on two-wheelers and people in towns are wanted but not placed. The Windows and Linux builds stay working, but Android comes first.

**Phones are no longer on hold.** Targets: a steady 60 fps on phones like the S23 and at least 30 on mid-range ones. Notes are in [saving time on phones](direction.md#saving-time-on-phones) and the [performance plan](direction.md#performance-plan).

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
