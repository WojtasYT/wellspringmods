# ANALIZA_WORLDGEN — Porównanie 3 zestawów, przyczyna 450k ostrzeżeń MIN, koszt chunkgen i procedura weryfikacji

Data: **2026-11-29**  
Pakiet docelowy: `sift_worldgen_v11/` (`sift_worldgen_v11.zip`, SHA-256: `6c7e19c19f216d4c3654f183e32c7ea0d135aed05f56bc3c30982b3029655819`)

---

## 1. Porównanie trzech zestawów odniesienia

| Kryterium | WellSpring `ws_27_11` / `0.1.4` (baseline) | WellSpring `ws_29_11` / `v9` | `mielon's-the-sift-1.1.0` (inspiracja) | **Nowe `sift_worldgen_v11`** |
| --- | --- | --- | --- | --- |
| Wysokość wymiaru | `min_y = -64, height = 384`, `size_v = 1` | `min_y = -64, height = 384`, `size_v = 1` | `min_y = 0, height = 256`, `size_v = 2` | `min_y = -64, height = 384`, `size_v = 1` (bez zmian `dimension`) |
| Węzły AST / szumy w `final_density` | 1 788 węzłów / 279 szumów (głęb. 24) | 1 984 węzłów / 307 szumów (głęb. 25) | 324 węzłów / 51 szumów (głęb. 20) | 2 276 węzłów / 381 szumów (głęb. 29) z **197 `cache_2d`** i **2 `interpolated`** |
| Wywołania szumów / chunk (`16×16×190`) | **472 332** (`276 584` 2D + `195 748` 3D) | **517 644** (`321 896` 2D + `195 748` 3D) | N/D (Java features + `interpolated`) | **10 794** (`4 976` 2D + `5 818` 3D) — **43.8× mniej!** |
| Monolity / iglice | `sift_towers`: **69% kolumn z przerwami lub oderwaną czapą** (`-0.14*taper_cap` + `0.12*detail`) | Dziedziczy wady `sift_towers` + wycięcie w `v8` | Java `SiftMonolithFeature` (`hasStableFootprint`), `SiftDrySpikeFeature`, `SiftArchFeature` | Klasyczne `sift_towers` naprawione (**0 lewitujących wokseli**) + nowy rzadki żebrowany monolit `sift_spire_new` (**1.56%**, **0 lewitujących wokseli**) |
| Pokrywa powierzchniowa | Brak | `sift_surface_cap` na `y ∈ [68,112)` poza `interpolated` → **237/261 lewitujących płatów nad otchłanią** | Brak problemu (odmienna mapa wysokości) | Selektywna `sift_surface_cap` wewnątrz `interpolated` (`sift_mass >= -0.105`) → **0 nowych płatów nad otchłanią**, śr. grubość `2.4–2.8` bl. |
| Kwantyzacja `flat_cache` | `flat_cache` (od 2026-10-11 w `sift_top`/`floor`/`tier_field`) → schodki `4×4` | `flat_cache` + płaska pokrywa → ostre ściany `4×4` | `cache_2d` / `interpolated` | Zamienione na `cache_2d` (gładkie linie brzegowe co 1 blok) |
| Portal / tekstury | Oryginał sprzed v1 | Zmienione 3 klasy portalu (`ThesiftPortal*`) | Osobny mod | **Nietknięte** (zachowuje dowolny portal z workspace, zero zmian tekstur) |

*(Uwaga: wcześniejszy workspace `calosc` z 2026-10-03 miał `cache_2d` na `sift_top`/`floor`/`tier_field`, ale już wtedy zawierał błąd `sift_towers` i brak bramkowania `sift_final_density`.)*

---

## 2. Diagnoza ~450 000 ostrzeżeń `Creating a MIN function between two non-overlapping inputs`

### 2.1. Mechanizm w kodzie Mojanga (potwierdzony audytem AST)
Podczas inicjalizacji `NoiseRouter` / `NoiseChunk`, klasa `DensityFunctions.TwoArgumentSimpleFunction.create(MIN, a, b)` wylicza przedziały `[minValue(), maxValue()]` obu argumentów. Jeżeli `a.minValue() > b.maxValue()` lub `b.minValue() > a.maxValue()`, wypisuje ostrzeżenie:
`Creating a MIN function between two non-overlapping inputs: ...`

Audyt przedziałowy wszystkich wersji w repozytorium (dla `y ∈ [-4064, 4062]` oraz mnożników `NormalNoise.maxValue()` `1.0`, `0.5`, `0.25`):

| Wersja | Węzły AST | Szumy | Głęb. | `MIN` rozłączne (`mult=1.0 / 0.5 / 0.25`) | `MAX` rozłączne |
| --- | ---: | ---: | ---: | ---: | ---: |
| `ws_27_11` (baseline) | 1 788 | 279 | 24 | **0 / 0 / 0** | 0 |
| `v5`, `v6`, `v7` | 1 855–1 936 | 289–299 | 26 | **0 / 0 / 0** | 0 |
| **`v8` (`sift_tower_column`, 1.47 MB)** | **81 709** | **11 838** | **83** | **102 / 102 / 102** | **0** |
| `v9` (`ws_29_11`) | 1 984 | 307 | 25 | **0 / 0 / 0** | 0 |
| **`sift_worldgen_v11`** | **2 276** | **381** | **29** | **0 / 0 / 0** | **0** |

### 2.2. Skąd wzięła się liczba ~450 000 i dlaczego dostarczone logi (`debug.log`) ich nie zawierają
1. W wersji **`v8`** (2026-11-28 20:25:54) poprzedni agent rozwinął w `sift_tower_column.json` funkcję `sift_towers` **44 razy**, podstawiając stałe literały `y = 68, 69, ..., 111` zamiast `minecraft:y`.
2. Stałe `y` spowodowały, że dolny i górny ogranicznik w `M`, `S` i `L` (`0.5*(y - floor+6)` vs `-0.8*(y - cap)`) przestały się nakładać na **102 węzłach `MIN`** w jednej instancji `sift_final_density` (co daje ~204 ostrzeżenia na `NoiseChunk` × ~2 200 wywołań w trakcie generacji chunków ≈ **448 800 ≈ 450 000 ostrzeżeń**) przy jednoczesnym rozrostu grafu do **81 709 węzłów**.
3. **Uczciwa uwaga o logach z `uploads/`:** załączone w handoffie pliki `uploads/debug.log` i `uploads/latest.log` pochodzą z **27 listopada 2026 (21:38–21:39)** — czyli sprzed wprowadzenia `v5–v9` (28–29 listopada) i zawierają `0` ostrzeżeń `MIN`. Wyjaśnienie ~450k ostrzeżeń dla `v8` pochodzi z dokładnej analizy statycznej pliku `sift_tower_column.json` z `v8` oraz reguł `TwoArgumentSimpleFunction.create`.

---

## 3. Dlaczego baseline (`0.1.4`) był wolny przy generacji chunków i jak `v11` to naprawia

1. **Problem baseline:** `sift_towers`, `sift_cave_struct`, `sift_bridges` i `sift_ziggurat` znajdowały się **poza `minecraft:interpolated`**, a użyte w nich szumy 2D (`y_scale = 0`, m.in. `sift_mesa_mask`, `sift_tower_b`, `sift_pillar`, `sift_hollow`, `sift_arch`, `sift_crack`) **nie były owinięte w `cache_2d`**. Dla każdego pojedynczego bloku w `y ∈ [0, 190)` (`48 640` bloków/chunk) Minecraft przeliczał wielooktawowe szumy 2D i 3D od nowa — łącznie **472 332 wywołań `NormalNoise` na chunk** (w `v9` nawet **517 644**).
2. **Rozwiązanie w `v11` (bez zniekształceń przybliżeniowych dla cienkich iglic):**
   - Wszystkie szumy 2D (`y_scale = 0`) w `sift_towers`, `sift_spire_new`, `sift_cave_struct`, `sift_carve`, `sift_bridges` oraz `sift_surface_cap` zostały owinięte w **`cache_2d`** (1 ewaluacja na kolumnę XZ zamiast do 190×).
   - Gałęzie `M`, `L`, `S` oraz `sift_spire_new` mają **wstępne bramkowanie `range_choice` na swoich maskach `cache_2d`** — w ~85–90% kolumn bez iglic obliczenia Y są natychmiast pomijane (`-1.0`), a same iglice nadal ewaluują się co 1 blok (zachowując ostre, smukłe czubki zamiast kanciastych klocków `4×4`).
   - `sift_surface_cap` oraz `sift_cave_struct` zostały umieszczone wewnątrz `minecraft:interpolated` (`4×4×4` — **64× mniej próbek**).
   - **Zmierzony efekt w symulatorze Mojanga (`16×16×190`):** spadek liczby wywołań szumów z **472 332** (baseline) / **517 644** (`v9`) do **10 794** (`v11`) — **redukcja 43.8×** (97.7% mniej ewaluacji szumu na chunk).

---

## 4. Granica weryfikacji (Fakty zweryfikowane vs niezweryfikowane w grze)

### Zweryfikowane w tej sesji (statycznie i symulacyjnie)
- Identyczność/różnice archiwów i plików Java/JSON (SHA-256 i `diff -rq`).
- Poprawność składniowa JSON wszystkich 21 plików `sift_worldgen_v11`, brak UTF-8 BOM, 100% rozwiązanych referencji do `density_function` i `noise`.
- Audyt przedziałowy Mojanga: `0` rozłącznych węzłów `MIN` i `MAX` dla `y ∈ [-4064, 4062]` przy `n_mult = 1.0, 0.5, 0.25`.
- Symulacja 3D w Pythonie na 4 seedach (`1, 42, 12345, 99999`): `0` lewitujących wokseli dla `sift_towers` i `sift_spire_new`, `0` nowych płatów nad otchłanią dla `sift_surface_cap`, 43.8× redukcja liczby wywołań `NormalNoise` na chunk.

### NIEZWERYFIKOWANE w tej sesji (wymaga uruchomienia po stronie użytkownika na Windows)
- **Kompilacja Gradle / `Rebuild workspace` w MCreatorze 2026.1.2** oraz uruchomienie klienta/serwera Minecraft NeoForge 26.1.2 (brak JDK/Minecrafta w piaskownicy Linux).
- Rzeczywisty czas wejścia przez portal Sift i FPS generowania chunków w silniku gry (zmierzona w Pythonie redukcja `43.8×` dotyczy liczby wywołań `NormalNoise` dla jednego chunka `final_density`, nie uwzględnia jeszcze narzutu dekoratorów drzew `configured_feature` / `preliminary_surface_level` / oświetlenia w silniku Minecrafta).

---

## 5. Reprodukowalna procedura testu po stronie użytkownika (Windows / MCreator)

1. Rozpakuj `sift_worldgen_v11.zip`.
2. Uruchom najpierw podgląd bezpieczny (bez zapisu):
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\INSTALACJA_SIFT_WORLDGEN_V11.ps1 -Workspace "C:\Users\Jakub\MCreatorWorkspaces\wellspring" -DryRun
   ```
3. Zainstaluj (tworzy automatyczny backup `_backup_sift_worldgen_v11_<data>`, instaluje 21 plików `density_function`, usuwa pozostałości `v5–v9`, naprawia odwołania `CUSTOM:Siftnights` / `wellspring:deleted_mod_element` w biomach i weryfikuje brak zmian portalu):
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\INSTALACJA_SIFT_WORLDGEN_V11.ps1 -Workspace "C:\Users\Jakub\MCreatorWorkspaces\wellspring"
   ```
4. W MCreatorze uruchom **Build → Rebuild workspace**.
5. Odpal test w **nowym świecie** (lub przeteleportuj się min. 500 bloków poza granice chunków wygenerowanych wcześniej przez `v5–v9`).
6. Sprawdź w `logs/debug.log` (lub `latest.log`), że **nie pojawia się** `Creating a MIN function between two non-overlapping inputs`.
7. Zweryfikuj wizualnie w wymiarze `wellspring:thesift`:
   - klasyczne smukłe iglice i mesy (`sift_towers`) są zakotwiczone w gruncie bez wiszących w powietrzu odłamków;
   - rzadkie wysokie żebrowane iglice (`sift_spire_new`) pojawiają się sporadycznie na wyspach i płynnie zwężają ku górze;
   - otwory na wyspach mają cienkie, gładko wtopione pokrywy z trawą/sculkiem, wielkie przepaście pozostają otwarte, a pod ziemią dalej są liczne organiczne jaskinie i mosty;
   - portal Sift i tekstura `chiseledrama` działają tak jak przed instalacją.
8. Gdyby było potrzebne natychmiastowe cofnięcie zmian:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\INSTALACJA_SIFT_WORLDGEN_V11.ps1 -Workspace "C:\Users\Jakub\MCreatorWorkspaces\wellspring" -Rollback "_backup_sift_worldgen_v11_RRRRMMDD_GGMMSS"
   ```

---

## 6. Diagnoza błędu ładowania rejestrów `wellspring:pitcher` (`wellspring:deleted_mod_element`) po `Rebuild workspace`

- **Objaw:** przy tworzeniu świata Minecraft 26.1.2 zgłasza błąd parsowania `wellspring:worldgen/biome/pitcher.json`:
  `Unknown registry key in ResourceKey[minecraft:root / minecraft:particle_type]: wellspring:deleted_mod_element` w `minecraft:visual/ambient_particles`.
- **Źródło problemu (uśpione w `workspace-29.11.2026.zip` i `0.1.4`):** stary element cząsteczek MCreatora `Siftnights` został wcześniej usunięty i zastąpiony przez `SiftMotes.java` (`wellspring:sift_mote`), jednak w `elements/Pitcher.mod.json` i `elements/Biomtorch.mod.json` pozostały pola `"spawnParticles": true` i `"particleToSpawn": "CUSTOM:Siftnights"` (a w `Roseatebarrens.mod.json` `"particleToSpawn": "CUSTOM:Siftnights"` przy `spawnParticles: false`). Poprzednio usunięto `ambient_particles` wyłącznie ręcznie z `pitcher.json` i `biomtorch.json` (zostawiając `*.json.bak`), przy czym `Biomtorch` miał `locked_code: true`, a **`Pitcher` miał `locked_code: false`**.
- **Dlaczego wystąpił po instalacji `v11`:** samo `sift_worldgen_v11` nie zmienia biomów, ale uruchomienie **Rebuild workspace** w MCreatorze regeneruje wszystkie odblokowane elementy (`locked_code: false`) z `elements/*.mod.json` — przez co MCreator odtworzył blok `minecraft:visual/ambient_particles` z `wellspring:deleted_mod_element` w `pitcher.json`.
- **Rozwiązanie (wbudowane automatycznie w `INSTALACJA_SIFT_WORLDGEN_V11.ps1`):** skrypt wyłącza `"spawnParticles": false` i podmienia brakujące `"CUSTOM:Siftnights"` na `"ASH"` w `elements/{Pitcher,Biomtorch,Roseatebarrens}.mod.json` oraz usuwa `wellspring:deleted_mod_element` z `worldgen/biome/*.json` (z backupem i pełną obsługą `-Rollback`).

