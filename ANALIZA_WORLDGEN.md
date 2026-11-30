# ANALIZA_WORLDGEN — Porównanie zestawów, przyczyna 450k ostrzeżeń MIN, koszt chunkgen i procedura weryfikacji

Data: **2026-11-30**  
Pakiet docelowy: `sift_worldgen_v13/` (`sift_worldgen_v13.zip`, SHA-256: `51c09afa2bb807767366af05d82db247789c467ddaf6b64c604b73238777d245`)

---

## 1. Porównanie zestawów odniesienia i ewolucji `v11` → `v12` → `v13`

| Kryterium | WellSpring `ws_26/27/29_11` / `0.1.4` | `v11` (podziemia OK, góra odrzucona) | `v12` (zaokrąglone szczyty, bez kapeluszy) | **Docelowe `sift_worldgen_v13`** |
| --- | --- | --- | --- | --- |
| Wysokość wymiaru | `min_y = -64, height = 384`, `size_v = 1` | `min_y = -64, height = 384`, `size_v = 1` | `min_y = -64, height = 384`, `size_v = 1` | `min_y = -64, height = 384`, `size_v = 1` (bez zmian `dimension`) |
| Zakres AST `sift_final_density` (`mult=1.0 / 0.25`) | `[-40.67, 17.82]` / `[-12.90, 17.42]` | `[-40.67, 17.82]` / `[-12.90, 17.42]` | `[-40.67, 44.19]` / `[-12.90, 17.42]` | **`[-40.67, 17.82]` / `[-12.90, 17.42]`** (identyczny zakres bazowy!) |
| Szumy na chunk (`16×16×256` C/Mojang AST) | 232 oktaw `2D` + 110 `interpolated` + **54 niebuforowane szumy 3D na całej wysokości** | 162 oktawy `2D` + **34 `interpolated`** + `0` szumów 3D | 192 oktawy `2D` + **34 `interpolated`** + 5 warunkowych 3D | **558 oktaw `cache_2d` (1×/kolumna)** + **34 `interpolated`** + tylko 4 warunkowe detale 3D (brak ciężkiej generacji `3D_raw` z `0.1.4`) |
| Monolity / iglice | `sift_towers` z `sift_detail`: **`1091..2819` lewitujących wokseli na R=96** (`-0.14*taper_cap`, `mass_cut`, skoki `sift_tier`) | Usunięty `detail` 3D i czapy → gładkie słupy | Korona `+0.32*t_tip²` → zaokrąglone stożki/góry zamiast płaskich czap WellSpring | Przywrócone schodkowane filary `M/L/S` z płaskim przewieszonym kapeluszem (`+2` bl.) + smukła iglica `sift_spire_new` (`xz=2.25`) z grzybową czapą → **`0` wewnętrznych/granicznych lewitujących wokseli na 5 seedach (`R=128`)** |
| Pokrywa powierzchniowa | Brak (`interpolated` smuży ujemny `sift_carve`, dziury i kratery otwarte) | `sift_surface_cap` w `interpolated` → wybrzuszone pagórki i zalepione szczeliny | Rozłączna poza `interpolated`, ale bez pełnego pokrycia `island_H`/`basin_HUGE` | **Poza `interpolated` (`1×1×1`)**: **100% pokrycia `island_H`, `basin_med` i `basin_HUGE`** na 5 seedach, przy otwartych szczelinach `F` i zmianie dolin `0.7–2.4%` |
| Kwantyzacja `flat_cache` | `flat_cache` na `sift_top`/`floor`/`tier_field` → schodki `4×4` | Zamienione na `cache_2d` | Zachowane `cache_2d` | Zachowane `cache_2d` (brak `flat_cache`) |
| Podziemia (`y ≤ 61`) | Dobra struktura jaskiń i mostów | Zaakceptowane w grze | **Zachowane w 100% z `v11`** | **Zachowane w 100% z `v11`/`v12`** |
| Portal / tekstury | Oryginał / zmienione w `ws_29` | **Nietknięte** | **Nietknięte** | **Nietknięte** |

---

## 2. Diagnoza ~450 000 ostrzeżeń `Creating a MIN function between two non-overlapping inputs`

### 2.1. Mechanizm w kodzie Mojanga (potwierdzony audytem AST)
Podczas inicjalizacji `NoiseRouter` / `NoiseChunk`, klasa `DensityFunctions.TwoArgumentSimpleFunction.create(MIN, a, b)` wylicza przedziały `[minValue(), maxValue()]` obu argumentów. Jeżeli `a.minValue() > b.maxValue()` lub `b.minValue() > a.maxValue()`, wypisuje ostrzeżenie:
`Creating a MIN function between two non-overlapping inputs: ...`

Audyt przedziałowy wszystkich wersji w repozytorium (dla `y ∈ [-4064, 4062]` oraz mnożników `NormalNoise.maxValue()` `1.0`, `0.5`, `0.25`):

| Wersja | Węzły AST | Szumy | Głęb. | `MIN` rozłączne (`mult=1.0 / 0.5 / 0.25`) | `MAX` rozłączne |
| --- | ---: | ---: | ---: | ---: | ---: |
| `ws_27_11` / `ws_26` (baseline) | 1 788 | 279 | 24 | **0 / 0 / 0** | 0 |
| `v5`, `v6`, `v7` | 1 855–1 936 | 289–299 | 26 | **0 / 0 / 0** | 0 |
| **`v8` (`sift_tower_column`, 1.47 MB)** | **81 709** | **11 838** | **83** | **102 / 102 / 102** | **0** |
| `v9` (`ws_29_11`) | 1 984 | 307 | 25 | **0 / 0 / 0** | 0 |
| `sift_worldgen_v11` | 2 276 | 381 | 29 | **0 / 0 / 0** | 0 |
| `sift_worldgen_v12` | 3 980 | 632 | 46 | **0 / 0 / 0** | 0 |
| **`sift_worldgen_v13`** | — | — | — | **0 / 0 / 0** (`final_density` & wszystkie nowe pliki) | 0 |

### 2.2. Skąd wzięła się liczba ~450 000 i dlaczego dostarczone logi (`debug.log`) ich nie zawierają
1. W wersji **`v8`** (2026-11-28 20:25:54) poprzedni agent rozwinął w `sift_tower_column.json` funkcję `sift_towers` **44 razy**, podstawiając stałe literały `y = 68, 69, ..., 111` zamiast `minecraft:y`.
2. Stałe `y` spowodowały, że dolny i górny ogranicznik przestały się nakładać na **102 węzłach `MIN`** w jednej instancji `sift_final_density` (~204 ostrzeżenia na `NoiseChunk` × ~2 200 wywołań w trakcie generacji chunków ≈ **448 800 ≈ 450 000 ostrzeżeń**) przy rozroście grafu do **81 709 węzłów**.
3. W `v12`/`v13` używamy parametrycznego `minecraft:y` oraz gładkich bramek `range_choice`, dzięki czemu **liczba ostrzeżeń `MIN` i `MAX` na ścieżce `sift_final_density` wynosi dokładnie `0`**.

---

## 3. Dlaczego `v11`/`v12` nie przeszły testów wizualnych i jak `v13` to rozwiązuje

1. **Dlaczego `v11` i `v12` nie odpowiadały zrzutom referencyjnym (`image-1.png` / `image-2.png`):**
   - W `v11` `sift_surface_cap` działało **wewnątrz `minecraft:interpolated`**, przez co wybrzuszało pagórki i zaklejało szczeliny, a `sift_towers` nie miało detalu ani czap.
   - W `v12` pokrywa została wyprowadzona poza `interpolated`, ale gałęzie `v12` nadal pomijały pojedyncze dziury `island_H` przy krawędziach klifów (rozlew `interpolated`), a dodatnia korona `+0.32*t_tip²` zamieniła ikoniczne płaskie grzybowe kapelusze WellSpring w zaokrąglone szczyty górskie.

2. **Rozwiązanie w `sift_worldgen_v13` — przywrócenie płaskich czap WellSpring + smukłe kłowe iglice + 100% pokrycia wyrw i kraterów:**
   - **Klasyczne filary `M`, `L`, `S` (`sift_towers.json`):** pionowy schodkowany trzon (`+taper_up` w szyjce) + płaski, wyraźnie przewieszony o `+2` bloki kapelusz grzybowy/mesowy na szczycie (`-mush_amp * t_cap * guard`), bez błędów `0.1.4`:
     1. Kierunkowy, 2-krokowy strażnik spójności (`sift_tw_{m,l,s}_guard`) łączący maskę filaru i przesunięty w osiach `±X/±Z` szum `sift_mass_{px1..nz2}` (zamiast uśrednionego `min2`/`max2`, który zrywał mosty od drugiej strony klifu).
     2. Łagodna baza wysokości czap `sift_cap_base_slow` (bez 12-blokowych uskoków `sift_tier` rozrywających czapy względem własnego trzonu).
     3. Wygaszanie detalu `sift_detail` przed szyjką (`t_det_off`) oraz na cienkich krawędziach (`det_mask_fade`), plus uziemienie `L`/`S` aż do `y=4` (jak `M` i `0.1.4`).
   - **Smukła iglica z płaskim kapeluszem grzybowym (`sift_spire_new.json`):** `sift_sky` w skali `xz=2.25` (smukły trzon `~3–5` bl., `3.09%–4.93%` powierzchni na 5 seedach) z szerokim kapeluszem na `sift_spire_new_guard` i korzeniem do `y=4` (brak wiszących końcówek nawet nad szczelinami `|sift_crack|`).
   - **Pokrywa powierzchniowa (`sift_surface_cap.json`) poza `interpolated`:** łagodna rampa `sift_smooth_h - 1.3 - 1.8*size_basin`, `basin_edge >= -0.468`, `hole_active = max(0.145 - sift_mass, sift_cav + 0.24)` oraz ostre cięcie szczelin oddechowych `F` (`|crack| < 0.115 & cav >= 0.005`) — **100% pokrycia `island_H`, `basin_med` i `basin_HUGE`** przy otwartych szczelinach `F` i zmianie dolin `0.7–2.4%`.

---

## 4. Granica weryfikacji (Fakty zweryfikowane vs wymagające testu w grze)

### Zweryfikowane w tej sesji (statycznie i pełnym symulatorem C Mojanga)
- Poprawność składniowa JSON wszystkich 40 plików `sift_worldgen_v13` (UTF-8 bez BOM), 100% rozwiązanych odwołań, `0` wystąpień `flat_cache`.
- Audyt przedziałowy Mojanga na całej ścieżce `sift_final_density`: `0` rozłącznych węzłów `MIN` i `MAX` dla `n_mult = 1.0, 0.5, 0.25`.
- Pełna symulacja 3D BFS w skali **`1×1×1` blok (`R=128`, `257×257`, `y=4..210` + pasy graniczne 48-blokowe na 4 krawędziach dla 5 seedów `1, 42, 12345, 99999, 777`)**:
  - `INTERIOR float_tower_voxels = 0 / 0 / 0 / 0 / 0`
  - `INTERIOR float_spire_voxels = 0 / 0 / 0 / 0 / 0`
  - `INTERIOR float_cap_voxels   = 0 / 0 / 0 / 0 / 0`
  - `Boundary 48-block cross-verify (42, 99999, 777) = 0 / 0 / 0`
  - Pełne pokrycie dziur (`R=128`, krok 2, 5 seedów): `island_H = 100%` (`12/12, 2/2, 27/27, 12/12, 8/8`), `basin_med = 100%` (`733/733, 1272/1272, 1714/1714, 676/676, 1617/1617`), `basin_HUGE = 100%` (`0/0, 54/54, 149/149, 0/0, 392/392`), szczeliny `F` otwarte (`139/140, 54/54, 66/70`).
  - Zgodność bitowa rozpakowanego archiwum `sift_worldgen_v13.zip` (`sha256sum -c` + kompilacja `w13_pkg.so` → `max_diff = 0.000000000000`).

### NIEZWERYFIKOWANE w tej sesji (wymaga uruchomienia po stronie użytkownika na Windows)
- Kompilacja Gradle / **`Rebuild workspace`** w MCreatorze 2026.1.2 oraz test wizualny w kliencie Minecraft NeoForge 26.1.2 (brak JDK/Minecrafta w piaskownicy Linux).

---

## 5. Procedura instalacji i testu po stronie użytkownika (Windows / MCreator)

1. Rozpakuj `sift_worldgen_v13.zip`.
2. Podgląd bezpieczny (bez zapisu — działa zarówno na czystym `ws26/27/29`, jak i bezpośrednio na `v11`/`v12`, automatycznie archiwizując i usuwając nieaktualne pliki `v5..v12`):
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\INSTALACJA_SIFT_WORLDGEN_V13.ps1 -Workspace "C:\Users\Jakub\MCreatorWorkspaces\wellspring" -DryRun
   ```
3. Instalacja:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\INSTALACJA_SIFT_WORLDGEN_V13.ps1 -Workspace "C:\Users\Jakub\MCreatorWorkspaces\wellspring"
   ```
4. W MCreatorze uruchom **Build → Rebuild workspace**.
5. Odpal test w **nowym świecie** (lub min. 500 bloków poza granicami chunków zapisanych przez `v5–v12`).
6. Sprawdź w `logs/debug.log` brak ostrzeżeń `Creating a MIN function between two non-overlapping inputs`.
7. Gdyby trzeba było cofnąć zmiany jednym poleceniem:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\INSTALACJA_SIFT_WORLDGEN_V13.ps1 -Workspace "C:\Users\Jakub\MCreatorWorkspaces\wellspring" -Rollback "_backup_sift_worldgen_v13_RRRRMMDD_GGMMSS"
   ```

---

## 6. Diagnoza błędu `wellspring:pitcher` (`wellspring:deleted_mod_element`) po `Rebuild workspace`

- **Objaw:** przy tworzeniu świata Minecraft 26.1.2 zgłaszał błąd parsowania `wellspring:worldgen/biome/pitcher.json` (`wellspring:deleted_mod_element` w `minecraft:visual/ambient_particles`), ponieważ `Pitcher.mod.json` (`locked_code: false`) oraz `Biomtorch.mod.json` miały nadal zapisane `"CUSTOM:Siftnights"` po wcześniejszym usunięciu tego elementu.
- **Rozwiązanie (wbudowane automatycznie także w `INSTALACJA_SIFT_WORLDGEN_V13.ps1`):** skrypt automatycznie wykrywa nieistniejące odwołania `CUSTOM:*` w `elements/*.mod.json`, wyłącza `"spawnParticles": false` i czyści `wellspring:deleted_mod_element` z `worldgen/biome/*.json` (z pełnym backupem i obsługą `-Rollback`).
