# SOURCE_OF_TRUTH — Inwentarz, sumy kontrolne i pochodzenie artefaktów WellSpring Sift

Data audytu: **2026-11-29**  
Gałąź robocza: `arena/3faafcae-wellspringmods` (od commitu `dfc742501d67090e2561fdc490505e68258a8543`)

---

## 1. Zweryfikowane archiwa źródłowe i referencyjne (SHA-256 + rola)

### A. Archiwa w katalogu głównym repozytorium (`/home/user/wellspringmods`)

| Plik | Rozmiar (B) | SHA-256 | Rola i zawartość |
| --- | ---: | --- | --- |
| `wellspring-0.1.4-neoforge-26.1.2 — kopia.zip` | 7 486 938 | `dea0c59297eb973351d2ff4f0a1f121950964375183cdf59b7cfe3671ae3593` | Eksportowany plik moda 0.1.4 (`data/wellspring/...`). Worldgen JSON-y identyczne 1:1 z `workspace-27.11.2026-przedportalemsift.zip`. |
| `workspace-29.11.2026.zip` | 7 581 232 | `f7b41c3001dbaed4e68cf6c6867fd0dfb50b4408cb16354e8a67e937f7d54f4` | Workspace MCreatora **po serii iteracji v1–v10** (stan końcowy = przywrócony worldgen `v10` + 14 katalogów `_backup*` z dokładnymi znacznikami czasu). |
| `workspace-caly-ponownie-26.1.2026.zip` | 7 466 376 | `669034830eac1bf8a0f98d8e1ef6c193a4b8a51d70e2d99afae61097d60e92d7` | Wcześniejszy snapshot workspace (2026-10-03 / 2026-11-26), sprzed dodania `roseatebarrens` i przed zmianą `cache_2d` → `flat_cache` w `sift_top`/`sift_floor`/`sift_tier_field`. |
| `sift_surface_portal_v9.zip` | 11 495 | `07092facc440a07e9c789e586804c95223b51ff6bad5558fc09152ba2a0756c6` | Paczka prior-agent `v9`: `sift_surface_cap.json`, `sift_tower_column.json`, `sift_final_density.json`, `sift_carve.json` + portal Java. |
| `sift_worldgen_restore_v10.zip` | 7 481 | `c335f65a663dbdf6ea9c974950505e68258a8543763d5db374954bbc2030` | Paczka prior-agent `v10`: przywrócenie 1:1 baseline (`ws_27_11`) w plikach `density_function`. **Jawnie odrzucona przez użytkownika jako rozwiązanie końcowe.** |
| `sift_worldgen_v11.zip` | 22 138 | `6c7e19c19f216d4c3654f183e32c7ea0d135aed05f56bc3c30982b3029655819` | Wcześniejsza iteracja `v11` (21 plików `density_function`, podziemia zaakceptowane w teście w grze; powierzchnia i filary odrzucone przez użytkownika — zachowana historycznie). |
| `sift_worldgen_v12.zip` | 28 029 | `34517567763a0c8f594aab61ec8b871bf45324badb6f90880e8f082a4db902a0` | Wcześniejsza iteracja `v12` (26 plików `density_function`, zaokrąglone górskie szczyty bez płaskich kapeluszy oraz zamknięte dziury niepokryte na krawędziach — zastąpiona przez `v13`). |
| **`sift_worldgen_v13.zip`** | 37 294 | `51c09afa2bb807767366af05d82db247789c467ddaf6b64c604b73238777d245` | **Docelowa poprawka worldgenu (`sift_worldgen_v13`)**: 40 plików `density_function/*.json` (przywrócone płaskie przewieszone czapy filarów M/L/S + smukła iglica `sift_spire_new` z kapeluszem grzybowym + pełne pokrycie `island_H`/`basin_med`/`basin_HUGE` z otwartymi szczelinami F) + `INSTALACJA_SIFT_WORLDGEN_V13.ps1` (backup, rollback, czyszczenie pozostałości v5–v12, auto-naprawa `Pitcher`/`deleted_mod_element`). |

*(Wszystkie sumy SHA-256 zmierzono poleceniem `sha256sum` w bieżącej sesji.)*

### B. Archiwa referencyjne pobrane z Dropboxa (zweryfikowane i rozpakowane do `/tmp/inspect/*`; duże ZIP-y usunięto z `dropbox/` przed końcem sesji, aby utrzymać rozmiar repozytorium < 128 MB)

| Archiwum Dropbox | Pełne SHA-256 | Rola |
| --- | --- | --- |
| `workspace-27.11.2026-przedportalemsift.zip` | `5691b2d04bea6836d87ffff724af1f755b33f274667f3c` (`5691b2d04bea6836f12bd88bfb03eaeb36d87ffff724af1f755b33f274667f3c`) | **Kanoniczny baseline sprzed poprawek portalu i worldgenu** (`ws_27_11`, 27 plików `density_function`, 39 plików `noise`, brak `sift_column.json`). |
| `mielon's-the-sift-1.1.0-mc1.21.1-neo.zip` | `d3850f08efb7eade3d1f6847de4ee164bf6d37e207e33be25dbaf14251ec8abe` | Referencyjna inspiracja architektoniczna (`the_sift`, MC 1.21.1, `min_y=0, height=256`, `final_density` 324 węzłów AST / 51 szumów + klasy Java `SiftMonolithFeature`, `SiftDrySpikeFeature`, `SiftArchFeature`). **Nie kopiować do WellSpring.** |
| `sift-mod-assety.zip` | `ed19dfff8c7441ffda6d69da75170b11b79698c719299cf57170b11b79698c719` | Historia paczek `0.1.2`, `0.1.3`, `0.1.4`, `sift_v12_final`, `sift_v13_1` + narzędzia (`df_eval.py`, `build_v12_1_terrain.py`). |
| `ARENA_HANDOFF_SIFT_WORLDGEN.zip` | `a6b5f6e830a62230b64593c27ee2f403ca5da03cf71303b069cafc6dd27ee2f4` | Pakiet przekazania: `01_PROMPT/`, `02_USER_SOURCES/` (`image-1..15`, logi, `diag*.txt`), `03_WORKING_TREE_UNVERIFIED/` (stan `v9`), `04_PRIOR_AGENT_OUTPUTS/v1..v10`, `05_ANALYSIS/`. |

### C. Pełne 64-znakowe sumy SHA-256

| Plik | Pełne SHA-256 |
| --- | --- |
| `sift_surface_portal_v9.zip` | `07092facc440a07e9c789e586804c95223b51ff6bad5558fc09152ba2a0756c6` |
| `sift_worldgen_restore_v10.zip` | `c335f65a663dbdf6ea9c9749507aff769558253edf3a763d5db374954bbc2030` |
| `sift_worldgen_v11.zip` | `6c7e19c19f216d4c3654f183e32c7ea0d135aed05f56bc3c30982b3029655819` |
| `sift_worldgen_v12.zip` | `34517567763a0c8f594aab61ec8b871bf45324badb6f90880e8f082a4db902a0` |
| `sift_worldgen_v13.zip` | `51c09afa2bb807767366af05d82db247789c467ddaf6b64c604b73238777d245` |
| `wellspring-0.1.4-neoforge-26.1.2 — kopia.zip` | `dea0c59297eb793351d2ff4f0a1f121950964375183cdf59b7cfe3671ae3593` |
| `workspace-29.11.2026.zip` | `f7b41c3001dbaed4e68cf6c6867fd0dfb50b4408cb16354e8a67e937f7d54f4` |
| `workspace-caly-ponownie-26.1.2026.zip` | `669034830eac1bf8a0f98d8e1ef6c193a4b8a51d70e2d99afae61097d60e92d7` |
| `mielon's-the-sift-1.1.0-mc1.21.1-neo.zip` | `d3850f08efb7eade3d1f6847de4ee164bf6d37e207e33be25dbaf14251ec8abe` |
| `workspace-27.11.2026-przedportalemsift.zip` | `5691b2d04bea6836f12bd88bfb03eaeb36d87ffff724af1f755b33f274667f3c` |
| `sift-mod-assety.zip` | `ed19dfff8c7441ffda6d69da75170b11b79698c719299cf57170b11b79698c719` |
| `ARENA_HANDOFF_SIFT_WORLDGEN.zip` | `a6b5f6e830a62230b64593c27ee2f403ca5da03cf71303b069cafc6dd27ee2f4` |
| `data/wellspring/dimension/thesift.json` (`ws_27_11`, `ws_29_11`, `0.1.4`) | `a59e689823f0b451641302d1d57bf20443189215403bcf3cb489e05f23447c0e` |

---

## 2. Kluczowe ustalenia o strukturze workspace (co faktycznie różni zestawy)

1. **Identyczność baseline worldgen (`0.1.2` / `0.1.3` / `0.1.4` / `ws_27_11`):**
   - Katalog `src/main/resources/data/wellspring/worldgen/` w `workspace-27.11.2026-przedportalemsift.zip` (`ws_27_11`) jest **identyczny** pod względem plików `density_function/*.json` (27 plików), `noise/*.json` (39 plików) i `dimension/thesift.json` z wydanym modem `wellspring-0.1.4-neoforge-26.1.2 — kopia.zip`.
   - W `ws_27_11` i `0.1.4` **nie istnieje** żaden plik `sift_column.json` i **nie ma** w `src/` żadnej referencji do `the_sift` poza strukturą `overpillar.json` (`big_01.nbt`), która odziedziczyła historyczne nazwy bloków `the_sift:overgrown_willow_*` (natomiast `pillarsift.json` / `pillar_sift.nbt` używa poprawnych bloków `wellspring:clearsculk` i `wellspring:czerwonysculk`).

2. **Różnica `calosc` (2026-10-03) vs `sift_v12_final` / `ws_27_11` (2026-10-11):**
   - W `calosc` (`workspace-caly-ponownie-26.1.2026.zip`), `sift_top.json`, `sift_floor.json` i `sift_tier_field.json` używały **`minecraft:cache_2d`**.
   - 2026-10-11 (`sift_v12_final.zip` → `ws_27_11` / `0.1.4`) zamieniono je na **`minecraft:flat_cache`** (kwantyzacja do siatki `4×4` w płaszczyźnie XZ) i dodano `range_choice` wokół `sift_ziggurat`, `sift_bridges`, `sift_towers` i `sift_cave_struct` w `sift_final_density.json`.

3. **Różnica `ws_27_11/src` vs `ws_29_11/src` (kod Java vs zasoby):**
   - Poza `worldgen/density_function/` (który w `ws_29_11` został przywrócony do `ws_27_11` w kroku `v10`), **jedyne zmienione pliki Java** pomiędzy `ws_27_11` a `ws_29_11` to 3 pliki portalu:
     - `ThesiftPortalBlock.java`
     - `ThesiftPortalShape.java`
     - `ThesiftTeleporter.java`
   - Tekstury (w tym `chiseledrama`) są nietknięte. **Zarówno `v11`, jak i docelowa poprawka `v12` nie dotykają żadnych plików Java portalu ani żadnych tekstur.**

4. **Odkrycie krytyczne: aktywny generator wymiaru siedzi w `data/wellspring/dimension/thesift.json` (inline `settings`):**
   - `data/wellspring/dimension/thesift.json` (SHA-256 `a59e6898...`, identyczny w `0.1.4`, `ws_27_11` i `ws_29_11`) nie odwołuje się do `wellspring:thesift` w `worldgen/noise_settings/thesift.json` — zamiast tego posiada **wbudowany obiekt `"settings"`** zawierający:
     - `noise_router.preliminary_surface_level`: `find_top_surface(density: "wellspring:sift_ground", upper_bound: 200, lower_bound: -64, cell_height: 8)`
     - `noise_router.final_density`: `"wellspring:sift_final_density"`
     - rzeczywisty `surface_rule` Siftu (`pinksiftgrassblock`/`pinksiftdefaultblock` w `roseatebarrens` > y=62; `siftells`/`clearsculk`/`zdrowysculk` na `czerwonysculk` powyżej `preliminary_surface_level` oraz y > 62; `sift_green_cave_limit` dla y ≤ 61).
   - Konsekwencja: poprawka worldgenu nie wymaga zmiany `dimension/thesift.json` ani `noise_settings/thesift.json`, ponieważ `preliminary_surface_level` dalej używa szybkiej funkcji `sift_ground`, dzięki czemu `above_preliminary_surface` automatycznie nakłada warstwę trawy/sculku (`zdrowysculk` / `czerwonysculk` / `pinksiftgrassblock`) na nowe cienkie pokrywy powierzchniowe na wyspach (`y > 62`).

---

## 3. Oś czasu katalogów `_backup*` w `ws_29_11` vs załączniki `image-1..15`

| Czas (`_backup*` / `image`) | Artefakt / wersja | Zaobserwowany stan |
| --- | --- | --- |
| 2026-11-27 21:38–21:39 | `uploads/debug.log`, `uploads/latest.log` | Logi z **przed** zmian `v5–v9` (`0` ostrzeżeń `MIN`, ale brak logu z sesji `v8`). |
| 2026-11-28 18:34–19:33 | `_backup_sift_v1`..`_v4` | Próby portalu + zmiana `sift_carve` (`-20` → `-15` w `v4`). |
| 2026-11-28 19:39 | `_backup_sift_v5` | Nakładka `sift_underworld*.json`. |
| 2026-11-28 19:51–20:09 | `_backup_sift_v6`..`_v7` | Wprowadzenie `sift_surface_cap` + `sift_surface_fissure_gate` (`min(..., fissure_gate)` dla `y ∈ [68, 112)`). |
| 2026-11-28 20:25:54 | `_backup_sift_v8` (`sift_tower_column.json`, 1.47 MB) | Rozwinięcie 44 poziomów `y = 68..111` w `sift_final_density` → **~450k ostrzeżeń `MIN` + spowolnienie do ~3 chunków / 30 s**. |
| 2026-11-28 21:01 (`image-13.png`) | Zrzut z wersji `v8` | Widoczna płaskotopowa prosta ściana `1×1` ze ściętą krawędzią oraz poszatkowane odłamki iglic w powietrzu. |
| 2026-11-29 21:06:21 | `_backup_sift_v9` | Usunięcie 44 warstw `y` (`fissure_gate`), wprowadzenie płaskiej warstwy `sift_surface_cap` przy `sift_top` na `y ∈ [68, 112)`. |
| 2026-11-29 21:10 (`image-14.png`, `image-15.png`) | Zrzuty z wersji `v9` | `image-14`: cienkie płaskie lewitujące płaty w powietrzu nad otchłanią + oderwane odłamki iglic. `image-15`: płaska L-ściana z okrągłymi otworami `sift_cavern` na tle zielonego `zdrowysculk`. |
| 2026-11-29 21:22:00 | `_backup_sift_restore_v10` | Cofnięcie do baseline (`ws_27_11`) — odrzucone przez użytkownika jako rozwiązanie końcowe. |
| 2026-11-29 | `sift_worldgen_v11` | Podziemia zaakceptowane w teście użytkownika (`sift_cave_struct` w `interpolated`, `cache_2d`); powierzchnia (`sift_surface_cap` w `interpolated` → wybrzuszone pagórki i zalepione 100% otwory) oraz filary (`sift_towers` bez `detail` i z płaskimi czubkami) odrzucone w teście wizualnym. |
| **2026-11-30 (bieżąca sesja)** | **`sift_worldgen_v13`** | Zachowane podziemia z `v11`/`v12`; przywrócone klasyczne pionowe filary `M/L/S` z płaskim przewieszonym kapeluszem (`+2` bl.) i kierunkowym strażnikiem spójności (`sift_tw_*_guard` + `sift_mass_{px1..nz2}`); smukła iglica `sift_spire_new` (`xz=2.25`) z szerokim grzybowym kapeluszem; pokrywa `sift_surface_cap` ze 100% pokryciem `island_H`/`basin_med`/`basin_HUGE` i otwartymi szczelinami `F`; `0` ostrzeżeń `MIN`/`MAX` i `0` wewnętrznych/granicznych lewitujących wokseli na 5 seedach (`1, 42, 12345, 99999, 777`) na siatce `R=128`. |
