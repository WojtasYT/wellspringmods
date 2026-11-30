# GEOMETRIA_PROJEKT — Matematyka wad w baseline/v9/v11 i projekt geometrii `sift_worldgen_v12`

Wszystkie pomiary 3D pochodzą ze skompilowanego symulatora szumów Mojanga w C (`sim_c.so` / `NormalNoise` / `ShiftedNoise` z pełnym odwzorowaniem `cache_2d`, `flat_cache` i trójliniowej interpolacji `interpolated` `4×4×4`) uruchomionego w rozdzielczości **1×1×1 blok** na rzeczywistych plikach `density_function/*.json` i `noise/*.json`.

---

## 1. Historia wad w `ws_26/27/29`, `v8`–`v9` oraz `v11`

### 1.1. Odwrócony stożek, ostre cięcie klifowe i pionowe plasterkowanie w `ws_26/27/29`
W bazowym `sift_towers.json` (`M` w przepaściach, `L` mesy, `S` iglice) występowały trzy sprzężone usterki:
1. **Inwersja czapy (`-0.14 * taper_cap`):** przy wierzchołku próg malał zamiast rosnąć, tworząc lewitujące pierścienie ponad węższym trzonem.
2. **Pionowe cięcie przez `0.12 * sift_detail(xz=1, y=0.8)`:** duża amplituda 3D szumu `detail` (zwłaszcza u podstawy i na zwężonym końcu) rozrywała kolumny na wiszące odłamki.
3. **Twarde cięcie krawędziowe `mass_cut`:** pionowa ściana odcinająca `sift_towers` wzdłuż `sift_mass = ±0.15` zostawiała pionowe odłupane pół-filary wiszące przy krawędziach klifów.

### 1.2. Kwantyzacja `flat_cache` i rozlew `interpolated(min(ground, carve))`
- Kwantyzacja `flat_cache` (komórki `4×4`) na `sift_top`/`sift_floor`/`sift_tier_field` tworzyła kanciaste schodki `4×4` na ścianach.
- `interpolated` na `min(sift_ground, sift_carve)` rozlewa ujemne wartości `sift_carve` (rzędu `-15`) na `1–4` sąsiednie bloki poza wycięciem, obniżając brzegi wyrw na równinach.

### 1.3. Dlaczego pokrywa `v9` oraz `v11` nie przeszły testu
- **`v9`:** nakładał pokrywę wszędzie dla `sift_mass < 0.12` poza `interpolated` → **237/261 lewitujących płatów nad otchłanią**.
- **`v11` (podziemia zaakceptowane, powierzchnia i filary odrzucone):**
  - umieszczenie `sift_surface_cap` **wewnątrz `interpolated`** na wysokości `sift_top + 0.6` wybrzuszało pagórki, sklejało płyty na wysokość `4–6` bloków i zaklejało `~90–100%` otworów;
  - usunięcie 3D `sift_detail` z `sift_towers` sprawiło, że filary straciły naturalną skalistą sylwetkę i miały płaskie czubki.

---

## 2. Projekt geometrii `sift_worldgen_v12` (4 filary)

### Filar 1: Przywrócone i naprawione klasyczne filary (`sift_towers.json`)
Zachowane wszystkie 3 klasyczne gałęzie (`M`, `L`, `S`) z pełną teksturą `sift_detail(xz=0.9, y=0.24)` na trzonie oraz trzema poprawkami spójności:
- **Gładka kara krawędziowa zamiast twardego cięcia:** `mass_edge_pen = 1.8 * clamp(...)` płynnie cofa próg wgłąb wyspy (lub poza krawędź przepaści dla `M`), eliminując odłupane bryły na urwiskach.
- **Dodatnia korona szczytowa:** `crown = tip_taper_amp * t_tip²` (`+0.32` w `M`/`L`, `+0.30` w `S`) gładko zamyka szczyt iglicy, zamiast go poszerzać.
- **Tłumienie `sift_detail` przy korzeniu i czubku:** `det_w = detail_amp * t_mid * t_det_fade`, dzięki czemu środkowa partia ma dziką, poszarpaną fakturę kamienia, a korzeń i wierzchołek pozostają w **100% zakotwiczone (`0` lewitujących wokseli na 4 seedach)**.

### Filar 2: Nowy, rzadki, pochylony podtyp iglicy (`sift_spire_new.json`)
- **Forma:** *Krzywy żebrowany kieł* (*Crooked Stepped Fang-Obelisk*) — lekko pochylony (`shifted_noise` z odchyleniem `0.18 * h * dir`), o dwóch wyraźnych kamiennych uskokach (`h = +10`, `h = +24`), podłużnych żebrach `sift_spire_new_rib` z `sift_fin(xz=2.6)` i ostrym szczycie `0.26 * t_sp_tip²`.
- **Rozmieszczenie i izolacja:** pojawia się rzadko (**1.22% – 3.70% kolumn** na wyspach dla `sift_mass >= 0.16`, z dala od rdzeni `L`/`S`), wyizolowany jako osobna gałąź na `y ∈ [62, 200)` w `sift_final_density.json`.

### Filar 3: Dwu-gałęziowa, rozłączna pokrywa powierzchniowa (`sift_surface_cap.json`) poza `interpolated`
Umieszczona **poza `interpolated`** na `y ∈ [64, 114)`, złożona z dwóch ściśle rozłącznych gałęzi (`1–3` bloki grubości wszędzie, `0` warstw `>= 4` bl.):
1. **Gałąź A — wyrwy na wyspach (`sift_cap_pit.json`):**
   - Aktywna dla `sift_mass >= -0.09`, `sift_cav_flat >= -0.06`, `|sift_crack| < 0.125`.
   - Wysokość `sift_cap_y_island = sift_top - 0.30 + 0.15 * det_2d` — licuje się dokładnie z gruntem wyspy bez podnoszenia dolin i niweluje artefakt rozlewania `interpolated` w `sift_carve`.
   - Grubość `1.38..2.90` bloku (`3` bloki zakotwiczenia przy ścianach → `2` na środku → `1` na nawisie szczeliny), z wijącą się szczeliną oddechową w środku.
2. **Gałąź B — zatoki na krawędziach przepaści (`sift_cap_bay.json`):**
   - Aktywna wyłącznie **poza domeną Gałęzi A** dla `sift_mass ∈ [-0.225, +0.22)` (`cache_2d` na wszystkich szumach 2D).
   - Ciągła rampa `sift_cap_y` (nachylenie bez 12-blokowych skoków) + `tuck_b = -4.0 * clamp(5.5*(sift_mass - 0.02), 0, 1)` chowająca płytę w skale klifu, co zapobiega podnoszeniu normalnych dolin (`< 0.2%`) i usuwa wszystkie lewitujące płaty przy ścianach klifów.

### Filar 4: Zachowane podziemia i `cache_2d` z `v11`
- Identyczne z `v11`: `sift_cave_struct` w `interpolated` + `sift_bridges`, `sift_carve`, `sift_cav_flat`, `sift_floor`, `sift_tier_field`, `sift_top` na `cache_2d` (`0` `flat_cache`).

---

## 3. Wyniki pełnego skanu 3D `1×1×1` w C (`R=96`, `y=4..210`, 4 niezależne seedy)

| Seed | Kolumn (`R=96`) | Lewitujące `sift_towers` | Lewitujące `sift_spire_new` | Lewitujące `sift_surface_cap` | Grubość nowej pokrywy (`thick_hist`) | Pokrycie otworów `ws_26` (krok 2) | Podniesione normalne doliny |
| ---: | ---: | ---: | ---: | ---: | --- | ---: | ---: |
| `1` | 37 249 | **0** | **0** | **0** | `{1: 217, 2: 2150, 3: 8519}` (`0` ≥ 4) | 350 / 454 (**77.1%**) | 6 / 58 |
| `42` | 37 249 | **0** | **0** | **0** | `{1: 399, 2: 2721, 3: 8785}` (`0` ≥ 4) | 432 / 736 (**58.7%**) | 16 / 186 |
| `12345` | 37 249 | **0** | **0** | **0** | `{1: 354, 2: 3153, 3: 9456}` (`0` ≥ 4) | 580 / 833 (**69.6%**) | 21 / 187 |
| `99999` | 37 249 | **0** | **0** | **0** | `{1: 315, 2: 3580, 3: 18115}` (`0` ≥ 4) | 411 / 629 (**65.3%**) | 8 / 121 |

### Przykładowe przekroje 1-blokowe z `seed=12345` (`+` = `sift_surface_cap`, `#` = teren bazowy `ws_26`)

1. **Wyrwa na granicy chunków `z=-32`, `x=24..39` (granica chunka `31|32`):**
```text
y= 96 | #.......|........
y= 95 | #####+++|+..++###
y= 94 | #####+++|+...####
y= 93 | #####+..|....####
y= 92 | #####...|....####
```
Pokrywa przechodzi płynnie przez granicę chunka `31|32` bez szwu, jest licowana równo na `y=95` (`sift_top`), zwęża się z `3 → 2 → 1` i zostawia wąską centralną szczelinę oddechową.

2. **Niższy taras w wyrwie `z=-44`, `x=-8..36`:**
```text
y= 91 | ............#######..............++++++######
y= 90 | .........##########....++++++++++++++++######
y= 89 | ........############+++++++++++++......######
y= 88 | ...####+############++++...............######
y= 87 | #####+++############...................######
```
Pokrywa łagodnie opada ze ściany po prawej w dół na `y=88..91` z zachowaniem grubości `1–3` bloki i wolnej szczeliny po lewej.
