# GEOMETRIA_PROJEKT — Matematyka wad w baseline/v9 i projekt geometrii `sift_worldgen_v11`

Wszystkie pomiary 3D pochodzą z dokładnego symulatora szumów Mojanga (`NormalNoiseSim` / `ImprovedNoise` z pełnym odwzorowaniem `cache_2d`, `flat_cache` i trójliniowej interpolacji `interpolated` `4×4×4`) uruchomionego w Pythonie na rzeczywistych plikach `density_function/*.json` i `noise/*.json`.

---

## 1. Dlaczego baseline (`ws_27_11` / `0.1.4`) oraz `v8`–`v9` psuły geometrię

### 1.1. Odwrócony stożek i pionowe cięcie w bazowym `sift_towers.json` (`69%` uszkodzonych kolumn)
W oryginalnym `sift_towers.json` występują trzy gałęzie: `M` (kolumny w przepaściach, `sift_mass < -0.12`), `L` (mesy na wyspach, `sift_mass > 0.15`) oraz `S` (smukłe iglice na wyspach, `sift_mass > 0.15`).  
Wszystkie trzy zawierały tę samą parę błędów w progu kształtu:
$$\text{próg}(x,y,z) = p_0 + a \cdot \text{taper\_up}(y) - 0.14 \cdot \text{taper\_cap}(y) + 0.12 \cdot \text{sift\_detail}(x, 0.8y, z)$$
1. **Inwersja kapelusza (`-0.14 * taper_cap`):** `taper_up` zwężał trzon kolumny do góry (`+0.14` lub `+0.08`), ale w górnych 8 blokach `taper_cap` **odejmował `-0.14`**, poszerzając próg z powrotem szerzej niż trzon poniżej. W efekcie wokół każdego słupa powstawał pierścień materii istniejący **wyłącznie przy szczycie** — bez żadnego podparcia pod spodem (lewitujące bryły).
2. **Pionowe plasterkowanie (`0.12 * sift_detail(xz=1, y=0.8)`):** `sift_detail` ma `firstOctave = -3`, więc przy `y_scale = 0.8` oscyluje co 4–8 bloków w osi Y z amplitudą rzędu `±0.15`, rozrywając cienkie trzonki na wiszące w powietrzu odłamki (widoczne wprost na `image-13.png` i `image-14.png`).

Zmierzone statystyki bazowego `sift_towers.json` na siatce `[-160..160]` co 4 bloki (`6400` kolumn, `seed=12345`):

| Gałąź (`ws_27_11`) | Kolumn | Lewitujące nad podłożem (%) | Przerwy pionowe / pocięcie (%) | Śr. wys. | Maks. wys. |
| --- | ---: | ---: | ---: | ---: | ---: |
| `M` (przepaści) | 32 | **15.6%** | **43.8%** | 33.9 | 84 |
| `L` (mesy) | 278 | **10.8%** | **57.6%** | 39.4 | 54 |
| `S` (smukłe iglice) | 476 | **39.1%** | **25.6%** | 17.5 | 30 |

### 1.2. Kwantyzacja `flat_cache` + 12-blokowe skoki `sift_top` → płaskie ściany 4×4
- Od 2026-10-11 (`sift_v12_final.zip` → `ws_27_11` / `0.1.4`) w `sift_top.json`, `sift_floor.json` i `sift_tier_field.json` zamieniono `cache_2d` na `flat_cache` (jedna wartość dla całej komórki `4×4` XZ), w połączeniu ze skokowymi progami wysokości `72 / 84 / 96 / 108` co 12 bloków.
- W obszarach stromych (`sift_ground` + `sift_carve` z okrągłymi dziurami `sift_cavern`) skutkuje to prostymi pionowymi krawędziami równoległymi do osi lub pod kątem 45° oraz schodkowymi kwadratowymi półkami `4×4` (`image-15.png` `crop15_wall.png`, przekrój `(-140, 8)` w `eval3d.py`).
- Dodatkowo na zrzutach `image-13` (`v8`) i `image-15` (`v9`) nakładały się szybkie podmiany chunków między wersjami `v5–v9` w tym samym świecie testowym (granice między starymi chunkami a nowo wygenerowanymi).

### 1.3. Porażka pokrywy `v9` (`sift_surface_cap`) — lewitujące płaskie płaty na `image-14.png`
- `v9` nakładał cienką warstwę `sift_surface_cap` na `y ∈ [68, 112)` wszędzie tam, gdzie `sift_mass < 0.12`, wycinając ją jedynie funkcją `sift_tower_column` dla `sift_mass > -0.12`.
- Skutek zmierzony w `eval3d.py` (`[-128..128]` co 4 bloki, `seed=12345`):
  - `v9` pokrył 261 otwartych kolumn (`open: 675 → 414`), ale aż **237 z nich (`91%`) to cienkie lewitujące płaskie daszki zawieszone nad głęboką otwartą otchłanią (`thin_float_over_abyss = 237` vs `4` w baseline)**, dokładnie odpowiadające lewitującym płatom na `image-14.png`!
  - Co więcej, z powodu użycia `sift_top` z `flat_cache` poza `interpolated`, każdy fragment tej pokrywy miał postać płaskich kanciastych płytek `4×4`, z przerwami przy krawędziach klifów.

---

## 2. Projekt geometrii `sift_worldgen_v11` (4 skoordynowane filary)

### Filar 1: Naprawa i ochrona klasycznych iglic/mes (`sift_towers.json`)
- **Zasada matematyczna (Twierdzenie o pionowej spójności):** jeżeli dla każdej kolumny `(x, z)` próg kształtu $T(x, y, z)$ jest funkcją **niemalejącą** względem $y$ w $[y_{\text{base}}, y_{\text{cap}}]$, to każdy solidny blok na wysokości $y$ ma również solidny blok na każdej wysokości $y' \in [y_{\text{base}}, y]$ — **zero wiszących czap i zero pionowych przerw**.
- Zastosowano w każdej z trzech gałęzi (`M`, `L`, `S`):
  - **Poszerzona stopa u podstawy (root flare):** obniżenie progu o `-0.07` (w `S`: `-0.06`) przy samym gruncie (`y ≈ base`), płynnie zanikające w górnych ~7–8 blokach — kolumny naturalnie „wrastają” w teren.
  - **Monotoniczne zwężanie w górę:** wzrost progu o `+0.12` w górę trzonu, gładko łączący się z wysokością czubka `sift_cap_{m,l,s}` (`cache_2d`).
  - **Skalna faktura 2D zamiast 3D cięcia:** delikatny detal `0.025–0.035 * sift_detail(y_scale=0)` zsumowany w buforach `cache_2d` (`sift_tw_{m,l,s}_mask`), co nadaje nieregularny skalny przekrój bez rozrywania trzonu na odłamki.
  - **Delikatne wzmocnienie `S`:** próg startowy `0.43` (z `0.46` w baseline, z korzeniem `0.37`) — lekko częstsze, smukłe, w 100% zakotwiczone iglice.
  - **Szybkie bramkowanie `range_choice`:** każda gałąź jest odcinana już na masce 2D (`sift_mass` + `sift_tw_*_mask`), więc ~85% kolumn w ogóle nie wchodzi w obliczenia wysokościowe `Y`.

### Filar 2: Nowy, rzadki, wyraźnie odmienny podtyp iglicy (`sift_spire_new.json`)
- **Nazwa koncepcyjna:** *Żebrowany monolit ostrostożkowy* (*Fluted Gothic Buttress Spire*).
- **Kontrola i izolacja:** osobna gałąź w `sift_final_density.json` na `y ∈ [62, 180)`, korzystająca z `sift_spire_new_mask.json`, `sift_spire_new_cap.json`, `sift_spire_new_rib.json`. Aby wyłączyć ten typ iglicy w 100%, wystarczy usunąć jedno odwołanie do `wellspring:sift_spire_new` z `sift_final_density.json`.
- **Rozmieszczenie (rzadkość i separacja od istniejących iglic):**
  - Wyłącznie na litych wyspach (`sift_mass >= 0.15`) poza rdzeniami klasycznych mes `L` (`sift_tw_l_mask < 0.31`) i iglic `S` (`sift_tw_s_mask < 0.39`).
  - Niezależne pole `cache_2d(noise(sift_sky, xz=1.45, y=0)) > 0.45` (rdzeń `>= 0.54`) daje pokrycie **~1.4%–1.9% kolumn** wobec ~11.4% klasycznych wież (**oryginalne wieże dominują ok. 6–8×**).
- **Odróżnialna sylwetka:**
  - Szeroka stopa przyporowa u podstawy (`-0.09` przy `sift_top`), bardzo wysokie smukłe zwężenie (`+0.15` do wysokości `sift_top + 16 + 52 * clamp(...)`, szczyty sięgające nawet ~66 bloków nad wyspą) oraz **wyżłobione w głąb żebrowania (`sift_spire_new_rib`)**: `clamp(-0.24 * (0.28 - |sift_fin(xz=2.8, y=0)|), -0.052, 0)`.
  - Ponieważ żebrowanie jest **ściśle niedodatnie (`<= 0`) i niezależne od `Y` (`y_scale=0`)**, nigdy nie tworzy oderwanych bloków w powietrzu i zachowuje **pełną monotoniczność pionową (`0` lewitujących wokseli)**.

### Filar 3: Cienka, selektywna pokrywa otworów powierzchniowych (`sift_surface_cap.json`)
- **Zakres działania:** wyłącznie na wyspach i krawędziach zagłębień (`sift_mass >= -0.105`) na wysokości `y ∈ [64, 114)`. **Nigdy nad otwartą przepaścią (`sift_mass < -0.105`)** — wielkie przepaście między wyspami pozostają w 100% otwarte.
- **Respektowanie kanionów i jaskiń:**
  - Dla `sift_mass < 0.04` kaniony `abs(sift_chasm) <= 0.09` pozostają otwarte.
  - Średnioskalowa bramka `cache_2d(noise(sift_lid, xz=3.2, y=0)) > -0.22` zostawia **~10%–48% otworów** jako organiczne świetliki / wejścia do jaskiń (spójnie na wszystkich seedach), a **wszystkie głębsze jaskinie poniżej `sift_top - 4` (`y < 62` i pod wyspami) są w 100% nienaruszone**.
- **Wyrównanie do siatki `interpolated` (`4×4×4`):**
  - `sift_surface_cap` jest złączone bezpośrednio z `min(sift_ground, sift_carve)` **wewnątrz** `minecraft:interpolated`.
  - Ponieważ wartości `sift_top` (`72, 84, 96, 108`) leżą na wielokrotnościach `4` w osi Y, górna granica pokrywy została ustawiona na `sift_top + 0.6`, a grubość `sift_cap_thick` na `3.2..4.4` bloku — dzięki temu próbkowanie `4×4×4` nigdy nie gubi pokrywy między płaszczyznami Y i po interpolacji daje **gładką warstwę o średniej grubości 2.4–2.8 bloku** licowaną z terenem.

### Filar 4: Usunięcie kwantyzacji `flat_cache`
- W `sift_top.json`, `sift_floor.json`, `sift_tier_field.json`, `sift_cav_flat.json`, `sift_cap_m.json`, `sift_cap_l.json` i `sift_cap_s.json` zamieniono `minecraft:flat_cache` na `minecraft:cache_2d` (dokładne próbkowanie co 1 blok w `(x, z)` bez `4×4` schodkowych klifów i kanciastych półek).

---

## 3. Weryfikacja wieloseedowa i przekroje 1-blokowe (Python / Mojang `NormalNoise`)

### 3.1. Test 3D spójności (flood-fill 6-sąsiedztwem w `[-48..48]`, `y=4..165`) oraz statystyki pokrywy (`[-96..96]` co 4)

| Seed | Klasyczne `sift_towers` (woksele / **lewitujące**) | Nowe `sift_spire_new` (woksele / **lewitujące**) | Otwory na wyspach pokryte (`m >= -0.105`) | Śr. grubość pokrywy | **NOWE** płaskie płaty nad przepaścią | Podziemne kolumny jaskiń pod wyspami |
| ---: | --- | --- | ---: | ---: | ---: | ---: |
| `1` | 35 126 / **0** | 809 / **0** | 90 / 98 (92%) | 2.7 bl. | **0** | 311 |
| `42` | 18 332 / **0** | 2 557 / **0** | 34 / 42 (81%) | 2.4 bl. | **0** | 405 |
| `12345` | 30 856 / **0** | 1 365 / **0** | 70 / 86 (81%) | 2.8 bl. | **0** | 354 |
| `99999` | 16 976 / **0** | 2 484 / **0** | 13 / 25 (52%) | 2.5 bl. | **0** | 132 |

*(Porównanie pokrycia w `[-128..128]` na `seed=12345`: klasyczne `sift_towers` = **481 / 4225 (11.38%)**, `float_base = 0`, `gaps = 0`, `max_h = 84`, `max_y = 153`; nowe `sift_spire_new` = **66 / 4225 (1.56%)**, `float_base = 0`, `gaps = 0`, `avg_h = 20.5`, `max_h = 66`, `max_y = 155`.)*

### 3.2. Przekrój 1-blokowy pionowy X–Y nowego żebrowanego monolitu `(120, 118)` (`seed=12345`, `N` = `sift_spire_new`, `#` = teren)

```text
y=157 | ............N............
y=154 | ...........NNN...........
y=150 | ..........NNNNN..........
y=142 | .........NNNNNNNN........
y=130 | ........NNNNNNNNNN.......
y=120 | .......NNNNNNNNNNNN......
y=110 | .......NNNNNNNNNNNNN.....
y=102 | ......NNNNNNNNNNNNNNNNNN.
y= 96 | #####NNNNNNNNNNNNNNNNNNNN
y= 92 | #####NNNNNNNNNNNNNNNNNNNN
y= 88 | #########################
```

### 3.3. Przekrój na granicy chunków `Z=0`, `X=0..35` (granice `15|16` i `31|32`, `seed=12345`)

```text
--- BASELINE ---
y= 84 | ....############|##..............|....   <- wyrwa na powierzchni
y= 72 | ################|########...##...|....   <- wąska dziura (x=24..26)

--- SIFT_WORLDGEN_V11 ---
y= 84 | ################|#####...........|....   <- ciągła gładka powierzchnia
y= 72 | ################|##############..|....   <- dziura (x=24..26) przykryta gładko, zero szwu na 15|16
```
