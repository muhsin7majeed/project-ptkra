# Engines

Loops of real engines held at many speeds, pulling (`on`) and with the throttle shut (`off`). All sources are [CC0](https://creativecommons.org/publicdomain/zero/1.0/).

| Files | Source | Engine |
| --- | --- | --- |
| `ace_idle_*.wav`, `ace_on_*.wav`, `ace_off_*.wav` | [Renault 19 underhood acceleration](https://freesound.org/s/141240/) by lovretta | Renault 19, 1.4 litre |
| `kiri_idle_*.wav`, `kiri_on_*.wav`, `kiri_off_*.wav` | [00_Renault_duster_Exaust_3times_outdoor](https://freesound.org/s/380719/) by semenov_nick | Renault Duster |
| `urban_idle_*.wav`, `urban_on_*.wav`, `urban_off_*.wav` | [Car Engine Contact Recording-Mini Cooper S 2019_Gunning_it](https://freesound.org/s/669622/) by TheLittleCrow | Mini Cooper S |
| `eugene_idle_*.wav`, `eugene_on_*.wav`, `eugene_off_*.wav` | [Mercedes Sprinter Van Revving](https://freesound.org/s/873236/) by Robo9418 | Mercedes Sprinter diesel |
| `carter_idle_*.wav`, `carter_on_*.wav`, `carter_off_*.wav` | [WRX - Exhaust sounds](https://freesound.org/s/273334/) by ulose2piranha | Subaru WRX |
| `kiri86_idle_*.wav`, `kiri86_on_*.wav`, `kiri86_off_*.wav` | [DynoJet Scion FR-S](https://freesound.org/s/183654/) by dezoris | Scion FR-S (Toyota 86) |

Made from the preview files by `tools/engine_audio/build_loops.py`: the script follows the revs through each recording, stretches time so they hold still, and joins whole engine cycles into loops. Where a recording has only one side, the other is made from it by changing its tone. The Kiri ’86 idles with the WRX's recording. `loops.json` lists each loop's revs and number of cycles.
