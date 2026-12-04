========================================================================
WellSpring - Sift Worldgen v13 (przywrócenie płaskich czap filarów, kłowe iglice i zasklepienie wyrw)
========================================================================

CO POPRAWIA v13 WZGLĘDEM v12, v11 I BAZOWEGO 0.1.4 / ws_29:
1. Przywrócone i naprawione klasyczne filary WellSpring (sift_towers.json):
   - Przywrócona ikoniczna sylwetka z 0.1.4: pionowy schodkowany trzon + płaski,
     wyraźnie przewieszony o +2 bloki kapelusz grzybowy/mesowy na szczycie
     (zamiast zaokrąglonych gór z v12).
   - Usunięte wszystkie przyczyny lewitujących pierścieni z 0.1.4/ws_29:
     * kierunkowy, 2-krokowy strażnik spójności (sift_tw_{m,l,s}_guard) łączący
       maskę filaru i przesunięty w osi ±X/±Z szum sift_mass_{px1..nz2} — gwarantuje
       ciągłe połączenie przewieszonego kapelusza z trzonem nawet tuż przy klifach sift_mass;
     * łagodna baza wysokości czap sift_cap_base_slow (bez 12-blokowych uskoków sift_tier
       rozrywających czapę względem trzonu);
     * wygaszanie detalu 3D/2D tuż przed szyjką (t_det_off) i na cienkich krawędziach
       (det_mask_fade) oraz płynna kara mass_2d_pen;
     * uziemienie filarów L i S aż do dna y=4 (identycznie jak M i 0.1.4).

2. Smukła iglica w stylu mielon (sift_spire_new.json):
   - Wąski trzon (~3-5 bloków, sift_sky xz=2.25) zwieńczony płaskim, szerokim
     kapeluszem grzybowym na ok. 3.1-4.9% kolumn powierzchni wysp.
   - Kierunkowy strażnik spójności sift_spire_new_guard oraz korzeń do y=4
     (brak wiszących końcówek nawet bezpośrednio nad szczelinami |sift_crack|).

3. Pełne zasklepienie dziur na wyspach i wielkich kraterów (sift_surface_cap.json):
   - Działa poza minecraft:interpolated (skala 1x1x1 + cache_2d).
   - Pokrywa 100% otworów na wyspach (island_H), 100% średnich zapadlisk (basin_med)
     i 100% głębokich kraterów do sift_mass >= -0.45 (basin_HUGE) na 5 niezależnych seedach.
   - Jednocześnie pozostawia otwarte wąskie szczeliny F (|sift_crack| < 0.115 & cav >= 0.005)
     i niemal nie podnosi normalnych dolin (~0.7-2.4% krawędziowych wygładzeń).

4. Podziemia z v11/v12 ZACHOWANE W 100%:
   - Identyczne pliki jaskiń i warstw podziemnych (sift_cave_struct w interpolated
     oraz cache_2d w sift_bridges, sift_carve, sift_cav_flat, sift_floor, sift_tier_field, sift_top).

ZAKRES PACZKI (40 plików density_function/*.json + auto-naprawa biomu Pitcher):
- 9 zmodyfikowanych plików:
  * sift_bridges.json, sift_carve.json, sift_cav_flat.json, sift_cave_struct.json,
    sift_floor.json, sift_tier_field.json, sift_top.json (z v11/v12)
  * sift_towers.json (v13: schodkowany trzon + płaski przewieszony kapelusz + kierunkowy guard)
  * sift_final_density.json (v13: cave_struct w interpolated; surface_cap poza interpolated;
    sift_spire_new w [4..200), sift_towers w [0..220))
- 31 nowych plików pomocniczych:
  * sift_smooth_h.json, sift_cap_base_slow.json, sift_mass_{px1,nx1,pz1,nz1,px2,nx2,pz2,nz2}.json
  * sift_tw_{m,l,s}_{mask,guard}.json, sift_tw_cap_{m,l,s}.json, sift_tw_flute2d.json
  * sift_spire_new{,_mask,_guard,_cap}.json
  * sift_surface_cap.json, sift_cap_{y,thick,crack2d,det2d,lid2d,chasm2d}.json
- Skrypt automatycznie archiwizuje i usuwa nieaktualne pliki v5..v12 (w tym z v12:
  sift_cap_{bay,pit,y_b,y_island}.json oraz sift_spire_new_{dir_x,dir_z,rib}.json)
  i automatycznie naprawia wpis deleted_mod_element w biomach.

NIETKNIĘTE:
- ThesiftPortalBlock.java, ThesiftPortalShape.java, ThesiftTeleporter.java
- Wszystkie tekstury (w tym chiseledrama), dimension/thesift.json, struktury.

INSTALACJA (PowerShell w Windows):
  1) Podgląd bez zmian (Dry Run):
     powershell -ExecutionPolicy Bypass -File .\INSTALACJA_SIFT_WORLDGEN_V13.ps1 -Workspace "C:\Users\Jakub\MCreatorWorkspaces\wellspring" -DryRun
  2) Instalacja (działa zarówno na czystym baseline 26/27/29.11, jak i bezpośrednio na v11/v12):
     powershell -ExecutionPolicy Bypass -File .\INSTALACJA_SIFT_WORLDGEN_V13.ps1 -Workspace "C:\Users\Jakub\MCreatorWorkspaces\wellspring"
  3) W MCreatorze: Build -> Rebuild workspace.
  4) Test w ŚWIEŻYM świecie (lub min. 500 bloków od wcześniej wygenerowanych chunków).

COFNIĘCIE ZMIAN (Rollback):
  powershell -ExecutionPolicy Bypass -File .\INSTALACJA_SIFT_WORLDGEN_V13.ps1 -Workspace "C:\Users\Jakub\MCreatorWorkspaces\wellspring" -Rollback "_backup_sift_worldgen_v13_RRRRMMDD_GGMMSS"

STATUS WERYFIKACJI (symulator Mojanga w C / 5 seedów: 1, 42, 12345, 99999, 777 + audyt AST):
- 0 ostrzeżeń MIN/MAX non-overlapping (mult = 1.00, 0.50, 0.25) na całej ścieżce sift_final_density
- 0 wewnętrznych i brzegowych lewitujących wokseli 3D w sift_towers, sift_spire_new
  i sift_surface_cap na siatce 257x257 (R=128, y=4..210) i pasach granicznych dla 5 seedów
  (w porównaniu do 1091..2819 lewitujących wokseli na R=96 w bazowym 0.1.4)
- Pokrycie dziur (5 seedów, krok 2): island_H = 100% (12/12, 2/2, 27/27, 12/12, 8/8),
  basin_med = 100%, basin_HUGE = 100% (0/0, 54/54, 149/149, 0/0, 392/392),
  szczeliny F otwarte (139/140, 54/54, 66/70)
- NIE URUCHAMIANO kompilacji Gradle/MCreator ani klienta Minecraft 26.1.2 w tym środowisku
  (wymagany Rebuild workspace + test w grze po stronie użytkownika).
