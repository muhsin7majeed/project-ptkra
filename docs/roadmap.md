# PTKR roadmap

PTKR is a single-player taxi simulator about weighty driving and relaxed exploration. Start with a financed used car, drive it to registration, then take fares or explore on your own terms. Repaying the loan should give the work a purpose without making fares a grind. Free driving stays available after repayment.

## Playable now

The default Alappuzha career starts with Kiri ’86, a provisional loan, and a short registration drive. Two fares repeat without reloading. The first trip uses the coast; the inland trip has two routes with the same payout. Purchase, registration, earnings, and repayments are saved. An unfinished fare is dropped without payment when resuming. Quickstep remains in standalone free drive. The fare HUD, cars, and art around the first pickup are prototypes; see the [world guide](alappuzha-world.md).

## Next work

1. Replace the placeholder materials and scenery on one short career stretch. Compare from the road at the same scale and lighting, then measure frame times on Iris Xe before doing the whole district.
2. Add one real pocket-road loop and one dead-end spur, with a fare off the main road. Give local concrete or gravel, worn coastal asphalt, and finished NH66 distinct appearances and driving surfaces. Keep a safe place to stop and turn at each new fare.
3. Add a visible, saved in-game clock that runs faster than real time, with sunrise, day, dusk and night. Add moving clouds and weather that changes between clear, overcast, rain and clearing. Test that headlights, road markings and fare bays work together on a wet night. Tune the time rate in playtests. Play stays offline and does not depend on real-world hours or weather.
4. Trial light left-hand AI traffic after the lanes, junctions and bays are reliable. Start on one route; check oncoming cars, turns, and cars slowing behind the taxi without blocking bays. A full traffic simulation is not required.
5. Add a usable first-person view, fix the wind-like hiss that masks the engine, and replace temporary fare/map guidance with a player-facing version. Isolate the sound layers and verify the fix by ear at driving speed. Finish the used-car selection, economy and settings, then package for Windows.

## V1 acceptance

- From a fresh save, the player can choose a used car, register it, complete or cancel repeatable jobs, repay a loan, quit, and continue in a standalone Windows build. A trip can use an alternate route without losing pay, and at least one fare uses a pocket road. No duplicate payment or blocked future jobs after quitting mid-fare.
- Chase and first-person cameras are usable for a full trip. Keyboard and physical gamepad both work, including menus, slow manoeuvres and reversing. Registration and repayment don't stop someone from taking a free drive.
- The district has recognizable routes and landmarks, weather that changes, and legible roads and guidance by day and night. Near-road assets look coherent at driver height. The engine and shifts remain audible under acceleration and at cruise.
- Profile representative driving, including rain at night, on Iris Xe and RTX 3060 Ti before naming minimum specs. Record the actual resolution, preset, and frame times. Ship with asset and map attribution.

## Later

Expand the district when fares or free drives outgrow the existing map. Consider Panoor and Thrikkunnappuzha first, then Arattupuzha, Karthikappally, Haripad, and Kayamkulam. Fictional ride-hailing, calls from repeat customers, and ad hoc roadside requests can all feed the same trip system. Buyable infotainment and reversing cameras improve convenience; basic navigation can't depend on equipment. More cars, complex seasons, live weather, Android, iOS and web are later work.
