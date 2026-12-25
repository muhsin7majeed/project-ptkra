# PTKR roadmap

PTKR is a single-player taxi simulator about weighty driving and relaxed exploration. Start with a financed used car, drive it to registration, then take fares or explore on your own terms. Repaying the loan should give the work a purpose without making fares a grind. Free driving stays available after repayment.

## Playable now

The default Alappuzha career starts with Kiri ’86, a provisional loan, and a short registration drive. Two fares repeat without reloading. The first trip ends on a short coastal pocket loop; the inland trip has two routes with the same payout. The Kanakaalipalam connector also has a dead-end gravel spur with a turnaround. Purchase, registration, earnings, and repayments are saved. An unfinished fare is dropped without payment when resuming. Quickstep remains in standalone free drive. The fare HUD, cars, and art around the first pickup are prototypes; see the [world guide](alappuzha-world.md).

## Development order

1. **Make the first career drive believable.** Work directly on registration → Thottappally Tea → Thottappally Lane. Replace placeholder frontage with sourced houses and shops, vary the vegetation and shoulders, and give the land behind them yards, fields and open views. Keep reusable models separate from their placements so replacing a model doesn't rearrange the district. Drive both ways, check passenger access and compare frame times on Iris Xe before expanding.
2. **Fix what the driver hears and sees.** Immediately after that stretch, isolate the wind-like hiss under power and while coasting. Compare engine, tire and surface sounds by ear before and after changes. Refine chase camera clearance, add usable first-person driving and check vehicle lights. Evaluate [car candidates](vehicle-candidates.md) before committing to a lineup.
3. **Drive the same fare by day and night.** Add a visible, saved, accelerated clock, sunrise, dusk, moving clouds and transitions between clear, overcast, rain and clearing. Keep it offline. Check headlights, street lighting, road markings, bay visibility and windshield visibility on a wet night. Then extend the proven scenery treatment around the district. Finish local surfaces, bridges and the divided NH66 in separate passes before introducing traffic there.
4. **Introduce light left-hand traffic.** Start on one stable route. Check turns, oncoming vehicles and cars following a stopped taxi without blocking fare bays. Prototype a live centre rearview mirror in cockpit view. Check that the driver can see a following car and measure the frame-time cost on desktop and Android before adding side mirrors. Add limited roadside activity where it makes sense.
5. **Give players more useful trips and choices.** Add destinations, improve passenger interactions and replace prototype fare guidance. Keep basic navigation free. Tune fares, used-car choices and repayment against actual trip times so free driving stays rewarding.
6. **Prepare the Windows build.** Finish settings, check saves and recovery, test both input methods, profile representative drives, verify credits and play through an exported build. Use the acceptance criteria below to decide whether it ships.

## V1 acceptance

- From a fresh save, the player can choose a used car, register it, complete or cancel repeatable jobs, repay a loan, quit, and continue in a standalone Windows build. A trip can use an alternate route without losing pay, and at least one fare uses a pocket road. No duplicate payment or blocked future jobs after quitting mid-fare.
- Chase and first-person cameras are usable for a full trip. Keyboard and physical gamepad both work, including menus, slow manoeuvres and reversing. Registration and repayment don't stop someone from taking a free drive.
- The district has recognizable routes and landmarks, weather that changes, and legible roads and guidance by day and night. Near-road assets look coherent at driver height. The engine and shifts remain audible under acceleration and at cruise.
- Profile representative driving, including rain at night, on Iris Xe and RTX 3060 Ti before naming minimum specs. Record the actual resolution, preset, and frame times. Ship with asset and map attribution.

## Later

Expand the district when fares or free drives outgrow the existing map. Consider Panoor and Thrikkunnappuzha first, then Arattupuzha, Karthikappally, Haripad, and Kayamkulam. Fictional ride-hailing, calls from repeat customers, and ad hoc roadside requests can all feed the same trip system. Buyable infotainment and reversing cameras improve convenience; basic navigation can't depend on equipment. More cars, complex seasons, live weather, Android, iOS and web are later work.
