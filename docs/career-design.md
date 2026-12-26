# Career design

Draft of 2026-12-26, for the owner to approve. Nothing here is built yet. The owner has agreed to the story and the relaxed tone. Everything marked *proposed* still needs a yes.

## The idea

A relaxed drive through a lush Kerala. You come home to Thottappally, take a loan for your first car, and slowly bring back your uncle's closed taxi stand. PTKRA, the working title, stands for Pathiyankara, a place near Thrikkunnappuzha. *Proposed:* the uncle's stand is there, and is called PTKRA Taxi.

You can't lose. Money gives choices a weight, and a bad week only slows you down.

## Chapters

| Chapter | You do | It opens |
| --- | --- | --- |
| 1. Licence | Fly over the coast with a radio host in subtitles, fill in your licence, visit the dealer, test cars, sign a loan | Your first car |
| 2. New driver | Register, get yellow plates and a roof sign, pick up people who wave from the roadside | Regular customers |
| 3. Known face | Build a rating | The ride app, larger loans, the coast road to Thrikkunnappuzha |
| 4. Second car | Buy another car and hire a driver for the first | Daily income |
| 5. The stand | Reopen PTKRA Taxi at Pathiyankara with your own fleet, and repair your uncle's old Kiri '86 | The coast to Azheekal, then hill trips |

*Proposed:* the Kiri '86 stops being a car for sale and becomes the uncle's car. It suits the story, since dealers now sell only new cars.

Six to eight regulars have a short story told over several rides: a fish seller, a student, a grandmother, a lottery seller, a nurse on night shifts, a footballer.

## Money

Drafted from present fares: ₹50 plus ₹40 a kilometre, which is roughly ₹2,000 an hour of steady work. An in-game day is two real hours. Tune after playing.

| Item | Draft |
| --- | --- |
| Savings at the start | ₹1,500 |
| Cheapest new car | ₹6,500 |
| Registration, taxi permit and insurance | ₹1,000, shown before signing |
| First loan | ₹6,000 at 8% over 3 days: ₹2,160 a day |
| Left from a day's ₹4,000 after fuel and the payment | About ₹1,440 |
| Full tank | ₹200, lasting about an hour |

- **Credit score** starts at 600 and sets the largest loan and the rate. Payments on time and a good rating raise it.
- **Rate** depends on score and deposit, not on loan size. A larger loan already costs more in total. Three offers are shown each time: short, medium and long.
- **A missed payment** adds a small fee and lowers the score. The car is never taken away.
- **Repay early** at any time, without a penalty.
- **Selling** a car returns part of its price. **Hiring a driver** for it brings a small daily income after wages. Renting out is left out, because it does the same job.
- The bank, loans, fleet and regulars live in the phone, and in the garage menu.

## Dealer, cars and test drives

- One dealer at first, on NH66 near Karuvatta where there is space, with a car park. The game starts there. Later, a second dealer for larger cars.
- Every car can be seen from the start. The bank's limit decides what you can afford.
- Test drives are free, in a fenced yard beside the dealer: cones, a slope, a rough patch and a straight. It is part of the world, so nothing has to load.
- Brands are invented. Each model has two or three versions that differ in ways the player feels: power, fuel use, comfort (better tips), reversing camera.
- Registration changes the plate to black on yellow and adds the roof sign.

## Finding work

The request card no longer stays on screen.

1. **Roadside:** someone waves. The card appears within about 30 m.
2. **Regulars:** they phone you.
3. **Ride app:** an invented app, from chapter 3. It rings, and you accept or ignore it.

The big map shows known stops, not every request, until the app arrives.

## Highway

The owner's Street View picture of Karuvatta from April 2025 shows the real state: the old two-lane road still carrying all traffic in the middle, red earth levelled on both sides, long white concrete walls beyond it, piles of soil, steel pylons, and houses cut back by the widening.

*Proposed:* build that. It has far more character than the present clean four-lane road. Diversions, cones, barriers, a roller and an excavator give variety. Sections could open as finished six-lane road in later chapters, but only after the first version works.

## Signs

- All 14 name boards need their own clear space. Ten are tangled in plants and two overlap buildings.
- Malayalam above English, white on green or blue; NH66 boards add Hindi. Check the colours against photographs.
- Add speed limits, bends, schools, speed breakers and narrow bridges, plus diversion boards on the highway works.

## Landmarks

All are on the real map: Kumaranasan memorial, Thottappally spillway and beach, the fish market, a temple, a church, a mosque, the highway restaurant, three petrol pumps. Along the coast: Thrikkunnappuzha temple, lock and harbour, Arattupuzha, the Valiyazheekkal lighthouse and bridge. Each becomes a stop with its own kind of passenger. Use sourced models that suit, and invented names for businesses.

## New areas

Measured from OpenStreetMap and SRTM heights on 2026-12-26.

| | Coast to Azheekal | Munnar |
| --- | --- | --- |
| Real length | About 18 km from Pallana junction, in a straight line: 4.5 km to Thrikkunnappuzha, 13.5 km more to the bridge | SH17 is 31 km in the measured area. Use one stretch of 8 to 10 km |
| In the game | At least 6.6 km of main road at 0.365, more than the present loop, plus up to about 23 km of small roads | Its own scale |
| Ground | Flat, as now | 1,097 to 1,881 m along SH17. Typical slope 4%, steep parts 10% |
| Difficulty | Medium | Hard |
| Reused | Road, lane, planting, home and traffic tools | Cars, traffic, fares, weather |
| New | Loading the map in sections, sea wall, beach plants, coconut trees leaning over the road, walls with gates, the arch bridge, the lighthouse | Ground with height, roads cut into slopes, tea in rows, distant hills, cliffs and guard rails, hill mist, engine and brakes on slopes |

**Why Munnar needs its own scale.** Real hairpins there are as tight as 8 to 10 m. At 0.365 they shrink to about 3 m, tighter than any of our cars can turn. Munnar should be close to real size, as a separate map reached by a long-distance fare, with a loading screen. The world builder also assumes flat ground in about a dozen scripts, so the hills need their own builder rather than changes to the present one.

**Tea.** A first search found no usable tea bush. The bushes already in the game, clipped and set in rows, may be enough. Look again before starting.

**First step for Munnar:** one 2 km test piece, to prove the ground, the look and the speed before promising the rest.

## Order of work

1. Money, bank, registration, dealer, test yard, licence and intro.
2. Taxi look and the first new cars.
3. Finding work, phone and regulars.
4. Highway works, name boards, road signs, petrol pumps, landmarks.
5. Coast to Thrikkunnappuzha and Pathiyankara.
6. Hired drivers and the stand.
7. Coast to Azheekal.
8. Munnar test piece, then Munnar.

A desktop release makes sense after step 6.

## Name

The rule about `config/name` in `project.godot` still holds: saves are found by it. A new title must keep the old save folder.

Ideas: **Nattuvazhi** (country road), **Theeram** (shore), **Pathiyankara**, **PTKRA Taxi**. Avoid *Savari* (ride): Kerala Savari is the state's own ride app. No proper trademark or store check has been made.

## Still to decide

1. The name.
2. The Kiri '86 as the uncle's car.
3. NH66 as a road under construction.
4. Where exactly Pathiyankara is. The map data has no place with that spelling.
5. The draft money figures.
