# GEOMETRIA_PROJEKT — Matematyka wad w baseline/v9/v11/v12 i projekt geometrii `sift_worldgen_v13`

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

## 2. Projekt geometrii `sift_worldgen_v13` (4 filary)

### Filar 1: Klasyczne filary WellSpring z płaską przewieszoną czapą (`sift_towers.json`, `image-2.png`)
Zachowane 3 klasyczne gałęzie (`M` w basenach, `L` na płaskowyżach, `S` mniejsze filary) z pełnym schodkowaniem i kapeluszem z `0.1.4` (`+taper_up` w szyjce, `-mush_amp * t_cap * guard` na górze), naprawione u źródeł:
- **Kierunkowy 2-krokowy strażnik spójności (`sift_tw_{m,l,s}_guard` + `sift_mass_{px1..nz2}`):** czapa przewiesza się maksymalnie do 2 bloków w kierunku `±X/±Z` wyłącznie wtedy, gdy zarówno sam punkt, jak i ogniwo pośrednie i trzon w tym samym kierunku spełniają jednocześnie próg maski oraz bezpieczny zapas `sift_mass`.
- **Łagodna baza wysokości czap (`sift_cap_base_slow`):** bez 12-blokowych uskoków `sift_tier` rozrywających czapy przy krawędziach poziomów (`|∇cap| < 0.25 bl./bl.`).
- **Wygaszanie detalu przy szyjce (`t_det_off`) i cienkich ściankach (`det_mask_fade`):** zero przewężeń przed czapą i uziemienie aż do `y=4`.

### Filar 2: Smukła iglica w stylu `mielon` z grzybowym kapeluszem (`sift_spire_new.json`, `image-1.png`)
- **Forma:** smukły trzon (`sift_sky` w skali `xz=2.25`, ok. `3–5` bloków szerokości) zwieńczony płaskim przewieszonym kapeluszem grzybowym (`t_sp_cap`, `sp_mush = -0.168`, `sift_spire_new_guard`) i zakotwiczony do `y=4`, żeby nawet nad otwartymi szczelinami `|sift_crack|` nie wisiał w powietrzu.
- **Rozmieszczenie:** ok. `3.09%–4.93%` kolumn powierzchni wysp (`sift_mass >= 0.22`).

### Filar 3: Pokrywa powierzchniowa (`sift_surface_cap.json`) poza `interpolated`
Umieszczona **poza `interpolated`** na `y ∈ [62, 114)` na wygładzonej rampie `sift_smooth_h`:
- Przykrywa zarówno wyrwy na krawędziach wysp (`hole_active = max(0.145 - sift_mass, sift_cav + 0.24)`), jak i średnie zapadliska oraz wielkie kratery aż do `sift_mass >= -0.468` (`basin_HUGE`).
- Ostre cięcie `is_fissure` (`|sift_crack| < 0.115 & sift_cav >= 0.005`) utrzymuje otwarte wąskie szczeliny `F` oraz wolne krawędzie zewnętrznej pustki.

### Filar 4: Zachowane podziemia i `cache_2d` z `v11`/`v12`
- Identyczne z `v11`/`v12`: `sift_cave_struct` w `interpolated` + `sift_bridges`, `sift_carve`, `sift_cav_flat`, `sift_floor`, `sift_tier_field`, `sift_top` na `cache_2d` (`0` `flat_cache`).

---

## 3. Wyniki pełnego skanu 3D `1×1×1` w C (`R=128`, `257×257`, `y=4..210`, 5 seedów)

| Seed | Kolumn (`R=128`) | Wewn. lewit. `towers` | Wewn. lewit. `spire_new` | Wewn. lewit. `surface_cap` | Pasy graniczne (4 krawędzie) | `island_H` (`krok 2`) | `basin_med` / `basin_HUGE` | Szczeliny `F` otwarte |
| ---: | ---: | ---: | ---: | ---: | ---: | --- | --- | --- |
| `1` | 66 049 | **0** | **0** | **0** | — | **12 / 12 (100%)** | **733/733** / 0/0 | **139 / 140** |
| `42` | 66 049 | **0** | **0** | **0** | **0** | **2 / 2 (100%)** | **1272/1272** / **54/54** | 0 / 0 |
| `12345` | 66 049 | **0** | **0** | **0** | — | **27 / 27 (100%)** | **1714/1714** / **149/149** | **54 / 54** |
| `99999` | 66 049 | **0** | **0** | **0** | **0** | **12 / 12 (100%)** | **676/676** / 0/0 | **66 / 70** |
| `777` | 66 049 | **0** | **0** | **0** | **0** | **8 / 8 (100%)** | **1617/1617** / **392/392** | 0 / 0 |
