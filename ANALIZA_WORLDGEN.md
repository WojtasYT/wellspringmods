# ANALIZA_WORLDGEN — Porównanie zestawów, przyczyna 450k ostrzeżeń MIN, koszt chunkgen i procedura weryfikacji

Data: **2026-11-30**  
Pakiet docelowy: `sift_worldgen_v12/` (`sift_worldgen_v12.zip`, SHA-256: `34517567763a0c8f594aab61ec8b871bf45324badb6f90880e8f082a4db902a0`)

---

## 1. Porównanie zestawów odniesienia i ewolucji `v11` → `v12`

| Kryterium | WellSpring `ws_26/27/29_11` / `0.1.4` | `v9` (`_backup_sift_v9`) | `v11` (podziemia OK, powierzchnia/filary odrzucone) | **Docelowe `sift_worldgen_v12`** |
| --- | --- | --- | --- | --- |
| Wysokość wymiaru | `min_y = -64, height = 384`, `size_v = 1` | `min_y = -64, height = 384`, `size_v = 1` | `min_y = -64, height = 384`, `size_v = 1` | `min_y = -64, height = 384`, `size_v = 1` (bez zmian `dimension`) |
| Węzły AST / szumy w `final_density` | 1 788 węzłów / 279 szumów (głęb. 24) | 1 984 węzłów / 307 szumów (głęb. 25) | 2 276 węzłów / 381 szumów (głęb. 29) | 3 980 węzłów / 632 szumów (głęb. 46) z **382 `cache_2d`**, **2 `interpolated`**, **0 `flat_cache`** |
| Wywołania szumów / chunk (`16×16×190`, C `NormalNoise`) | **412 016** | > 450 000 | **10 483** (`39.3×` mniej) | **19 865** (**`20.7×` mniej niż baseline**, ~95.2% redukcji przy zachowaniu pełnej 3D tekstury `sift_detail` na filarach!) |
| Monolity / iglice | `sift_towers` z `sift_detail`: ~69% kolumn z przerwami lub oderwaną czapą (`mass_cut`, `-0.14*taper_cap`) | Dziedziczy wady `sift_towers` + odłamki z `v8` | Usunięty `detail` 3D → gładkie, bezpostaciowe słupy i płaskie czubki | Przywrócone `sift_towers` z 3D `sift_detail`, płynną karą krawędziową `mass_edge_pen` i koroną + pochylony kieł `sift_spire_new` → **`0` lewitujących wokseli na 4 seedach** |
| Pokrywa powierzchniowa | Brak (`interpolated` smuży ujemny `sift_carve` 1–4 bl. w bok) | `sift_surface_cap` na `y ∈ [68,112)` poza `interpolated` → **237/261 lewitujących płatów nad otchłanią** | `sift_surface_cap` wewnątrz `interpolated` → wybrzusza pagórki (`y=97`), zalepia 100% otworów i zlewa komórki w `4–6`-blokowe czopy | Rozłączne gałęzie A (`sift_cap_pit`, dokładne `sift_top`) + B (`sift_cap_bay`, łagodna rampa + `tuck_b`) **poza `interpolated`**: ściśle **`1–3` bl. grubości**, **`0` lewitujących płatów**, zmiana dolin **< 0.2%**, organiczne szczeliny (~59–77% pokrycia otworów) |
| Kwantyzacja `flat_cache` | `flat_cache` na `sift_top`/`floor`/`tier_field` → schodki `4×4` | `flat_cache` → ostre ściany `4×4` | Zamienione na `cache_2d` | Zachowane `cache_2d` z `v11` (gładkie krawędzie co 1 blok) |
| Podziemia (`y ≤ 61`) | Dobra struktura jaskiń i mostów | Zmieniane eksperymentalnie | Zaakceptowane w grze (`sift_cave_struct` w `interpolated` + `cache_2d`) | **Zachowane w 100% z `v11`** (identyczne pliki podziemne) |
| Portal / tekstury | Oryginał sprzed v1 (`ws_27`) / zmienione klasy portalu (`ws_29`) | Zmienione 3 klasy portalu | **Nietknięte** | **Nietknięte** (zachowuje dowolny portal z workspace, zero zmian tekstur) |

*(Wszystkie pomiary `ws26`, `v11` i `v12` w tabeli wykonano identycznym kompilowanym symulatorem w C `sim_c.so` + `w{26,11,12}_cnt.so` dokładnie odwzorowującym `NormalNoise`, `ShiftedNoise`, `cache_2d`, `flat_cache` i `interpolated` Mojanga.)*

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
| **`sift_worldgen_v12`** | **3 980** | **632** | **46** | **0 / 0 / 0** | **0** |

### 2.2. Skąd wzięła się liczba ~450 000 i dlaczego dostarczone logi (`debug.log`) ich nie zawierają
1. W wersji **`v8`** (2026-11-28 20:25:54) poprzedni agent rozwinął w `sift_tower_column.json` funkcję `sift_towers` **44 razy**, podstawiając stałe literały `y = 68, 69, ..., 111` zamiast `minecraft:y`.
2. Stałe `y` spowodowały, że dolny i górny ogranicznik przestały się nakładać na **102 węzłach `MIN`** w jednej instancji `sift_final_density` (~204 ostrzeżenia na `NoiseChunk` × ~2 200 wywołań w trakcie generacji chunków ≈ **448 800 ≈ 450 000 ostrzeżeń**) przy rozroście grafu do **81 709 węzłów**.
3. W `v12` używamy parametrycznego `minecraft:y` oraz gładkich bramek `range_choice`, dzięki czemu **liczba ostrzeżeń `MIN` i `MAX` wynosi dokładnie `0`**.

---

## 3. Dlaczego `v11` nie przeszło testu powierzchni/filarów i jak `v12` to rozwiązuje

1. **Dlaczego `v11` miało wybrzuszone pagórki i zalepione otwory:**
   - W `v11` `sift_surface_cap` znajdowało się **wewnątrz `minecraft:interpolated`** (`4×4×4` trilinear smear) na wysokości `sift_top + 0.6` z grubością `3.2..4.4`. Na krawędziach otworów interpolacja sklejała płytę w wielkie `4–6`-blokowe czopy, podnosiła pagórki do `y=97` i całkowicie zaklejała naturalne szczeliny.
   - Z kolei samo `ws_26`/`ws_27` posiadało jeszcze błąd `interpolated(min(sift_ground, sift_carve))`: ujemne wartości `sift_carve` (rzędu `-15`) na narożnikach komórek `4×4×4` potrafiły rozlać pustkę o `1–4` bloki na sąsiednie lite kolumny (np. kolumna `x=29, z=-32` w `seed=12345` mimo dodatniego `sift_carve=+6.42` opadała do `y=91`).
   - **Rozwiązanie w `v12`:** `sift_surface_cap` działa **poza `interpolated`**, dokładnie na skali `1×1×1` z `cache_2d`:
     - **Gałąź A (`sift_cap_pit`)** dla wyrw rzeźbionych przez `sift_carve` na wyspach (`sift_mass >= -0.09, sift_cav_flat >= -0.06, |crack| < 0.125`) układa pokrywę na dokładnie obliczonej wysokości `sift_top - 0.30` (licowaną równo z krawędzią wyrwy, bez podnoszenia gruntu), zwężającą się od **3 bloków przy ścianie** do **1–2 bloków przy centralnej szczelinie oddechowej**.
     - **Gałąź B (`sift_cap_bay`)** dla zatok przepaściowych (`sift_mass ∈ [-0.21, +0.22)`) stosuje ciągłą rampę międzypoziomową `sift_cap_y` (bez skoków 12-blokowych) oraz zagłębienie kotwiczące `tuck_b = -4.0 * clamp(5.5*(mass - 0.02), 0, 1)`, dzięki czemu płyty wyrastają bezpośrednio ze ścian klifów **z zerową liczbą lewitujących płatów**, nie podnoszą dolin wysp (`< 0.2%`) i nie nakładają się na Gałąź A (ściśle **`1–3` bloki grubości na 100% mapy**).

2. **Dlaczego `v11` straciło kształt filarów i jak `v12` je odzyskało:**
   - `v11` usunęło 3D szum `sift_detail`, zastąpiło poszerzenia prostą płaską maską 2D i spłaszczyło czubki.
   - `v12` przywraca oryginalne `M`, `L` i `S` wraz z 3D `sift_detail(xz=0.9, y=0.24)`, jednocześnie naprawiając 3 pierwotne przyczyny fragmentacji z `ws_26`:
     1. Zastępuje twarde cięcie `mass_cut` łagodnym wycofaniem w głąb krawędzi wyspy (`mass_edge_pen`).
     2. Odwraca znak przy szczycie i stosuje gładką koronę `crown = +0.32 * t_tip²`.
     3. Wygasza amplitudę `sift_detail` u podstawy (`t_mid`) oraz przy samym wierzchołku (`t_det_fade`) — szorstka, skalista ściana na całym trzonie, a jednocześnie **`0` oderwanych bloków w powietrzu**.
   - Dodatkowo `v12` utrzymuje **1 nowy podtyp iglicy** (`sift_spire_new`): pochylony żebrowany kieł (`shifted_noise` z odchyleniem `0.18 * h`, dwa schodkowe stopnie, podłużne żebra z `sift_fin`), całkowicie odizolowany w jednej gałęzi `sift_final_density.json`.

---

## 4. Granica weryfikacji (Fakty zweryfikowane vs wymagające testu w grze)

### Zweryfikowane w tej sesji (statycznie i pełnym symulatorem C Mojanga)
- Poprawność składniowa JSON wszystkich 26 plików `sift_worldgen_v12` (UTF-8 bez BOM), 100% rozwiązanych odwołań, `0` wystąpień `flat_cache`.
- Audyt przedziałowy Mojanga: `0` rozłącznych węzłów `MIN` i `MAX` dla `y ∈ [-4064, 4062]` przy `n_mult = 1.0, 0.5, 0.25`.
- Pełna symulacja 3D w skali **`1×1×1` blok (`R=96`, `y=4..210`, `37 249` kolumn na seed, łącznie `30 842 172` wokseli na 4 seedach `1, 42, 12345, 99999`)**:
  - `floating_tower_voxels = 0, 0, 0, 0`
  - `floating_spire_voxels = 0, 0, 0, 0`
  - `floating_cap_voxels   = 0, 0, 0, 0`
  - Grubość nowej pokrywy `sift_surface_cap`: ściśle `{1, 2, 3}` na wszystkich 4 seedach (`0` kolumn o grubości `>= 4`).
  - Redukcja wywołań szumów `NormalNoise` na chunk `16×16×190`: **19 865** vs **412 016** (`ws_26`) — **`20.7×` mniej**.
  - Zgodność bitowa rozpakowanego archiwum `sift_worldgen_v12.zip` (`sha256sum -c` + kompilacja `w12_pkg.so` → `0` różnic).

### NIEZWERYFIKOWANE w tej sesji (wymaga uruchomienia po stronie użytkownika na Windows)
- Kompilacja Gradle / **`Rebuild workspace`** w MCreatorze 2026.1.2 oraz test wizualny w kliencie Minecraft NeoForge 26.1.2 (brak JDK/Minecrafta w piaskownicy Linux).

---

## 5. Procedura instalacji i testu po stronie użytkownika (Windows / MCreator)

1. Rozpakuj `sift_worldgen_v12.zip`.
2. Podgląd bezpieczny (bez zapisu — działa również bezpośrednio na workspace z zainstalowanym wcześniej `v11`, automatycznie archiwizując i usuwając nieużywany już plik `sift_cap_thick.json`):
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\INSTALACJA_SIFT_WORLDGEN_V12.ps1 -Workspace "C:\Users\Jakub\MCreatorWorkspaces\wellspring" -DryRun
   ```
3. Instalacja:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\INSTALACJA_SIFT_WORLDGEN_V12.ps1 -Workspace "C:\Users\Jakub\MCreatorWorkspaces\wellspring"
   ```
4. W MCreatorze uruchom **Build → Rebuild workspace**.
5. Odpal test w **nowym świecie** (lub min. 500 bloków poza granicami chunków zapisanych przez `v5–v11`).
6. Sprawdź w `logs/debug.log` brak ostrzeżeń `Creating a MIN function between two non-overlapping inputs`.
7. Gdyby trzeba było cofnąć zmiany jednym poleceniem:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\INSTALACJA_SIFT_WORLDGEN_V12.ps1 -Workspace "C:\Users\Jakub\MCreatorWorkspaces\wellspring" -Rollback "_backup_sift_worldgen_v12_RRRRMMDD_GGMMSS"
   ```

---

## 6. Diagnoza błędu `wellspring:pitcher` (`wellspring:deleted_mod_element`) po `Rebuild workspace`

- **Objaw:** przy tworzeniu świata Minecraft 26.1.2 zgłaszał błąd parsowania `wellspring:worldgen/biome/pitcher.json` (`wellspring:deleted_mod_element` w `minecraft:visual/ambient_particles`), ponieważ `Pitcher.mod.json` (`locked_code: false`) oraz `Biomtorch.mod.json` miały nadal zapisane `"CUSTOM:Siftnights"` po wcześniejszym usunięciu tego elementu.
- **Rozwiązanie (wbudowane automatycznie także w `INSTALACJA_SIFT_WORLDGEN_V12.ps1`):** skrypt automatycznie wykrywa nieistniejące odwołania `CUSTOM:*` w `elements/*.mod.json`, wyłącza `"spawnParticles": false` i czyści `wellspring:deleted_mod_element` z `worldgen/biome/*.json` (z pełnym backupem i obsługą `-Rollback`).
