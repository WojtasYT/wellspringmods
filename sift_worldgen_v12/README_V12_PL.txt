========================================================================
WellSpring - Sift Worldgen v12 (poprawka powierzchni, filarow i jaskin wellspring:thesift)
========================================================================

CO POPRAWIA v12 WZGLEDEM v11 I BAZOWEGO 0.1.4 / ws_26 / ws_29:
1. Podziemia z v11 ZACHOWANE W 100%:
   - Bez zmian zachowane jaskinie, mosty, zigguraty i warstwy ponizej y=62
     (sift_cave_struct w minecraft:interpolated + cache_2d w sift_bridges,
      sift_carve, sift_cav_flat, sift_floor, sift_tier_field, sift_top).
   - Usunieta kwantyzacja 4x4 (flat_cache -> cache_2d) na wszystkich mapach 2D.

2. Przywrocona i naprawiona klasyczna generacja filarow (sift_towers.json):
   - Przywrocono wszystkie 3 oryginalne galezie (M w przepasciach, L mesy, S smukle
     iglice) wraz z poszarpana 3D tekstura kamienia (sift_detail).
   - Usunieto wady oryginalu (twarde ucinanie mass_cut na krawedziach klifow,
     odwrocone poszerzanie czapy przy szczycie i rozrywajace 0.12*detail u podstawy/wierzcholka).
   - Rezultat na 4 niezaleznych seedach (1, 42, 12345, 99999):
     ZERO lewitujacych blokow filarow, postrzepione naturalne wierzcholki bez plaskich scian.

3. Nowy rzadki podtyp iglic (sift_spire_new.json - krzywy zebrowany kiel):
   - Rzadkie (~1.2-3.7% powierzchni wysp) pochylone monolity o dwoch kamiennych stopniach,
     zebrowaniu bocznym i ostrym koronie szczytowej; ZERO lewitujacych blokow na 4 seedach.
   - Izolowana galaz - mozna wylaczyc jednym usunieciem sift_spire_new z sift_final_density.json.

4. Cienka pokrywa powierzchniowa nad wyrwami i zatokami (sift_surface_cap.json):
   - Przeniesiona POZA minecraft:interpolated (dzieki czemu dokladnie zachowuje 1-3 bloki
     grubosci zamiast 4-6-blokowych wybrzuszen i sklejonych komorek z v11).
   - Galaz A (sift_cap_pit): przykrywa otwory wyrzezbione przez sift_carve na wyspach
     na dokladnej wysokosci terenu sift_top (zero podniesionych dolin!), ze skrecajaca
     szczelina oddechowa szer. ok. 1-2 blokow w srodku i zwezeniem 3->2->1 ku krawedzi.
   - Galaz B (sift_cap_bay): czesciowo zasklepia krawedziowe zatoki przepasci (sift_mass
     do -0.21) bez nawisow nad otwarta otchlania i ze schodzacym gleboko w skale
     kotwiczeniem (tuck_b), dzieki czemu nie podnosi normalnych dolin na wyspach
     (zmiana dolin < 0.2%) i daje 0 lewitujacych platow na 4 seedach.
   - Rozlaczne domeny A i B: grubosc nowej pokrywy na calej mapie to wylacznie 1..3 bloki.

ZAKRES PACZKI (26 plikow density_function/*.json + auto-naprawa biomu Pitcher):
- 9 zmodyfikowanych plikow:
  * sift_bridges.json, sift_carve.json, sift_cav_flat.json, sift_cave_struct.json,
    sift_floor.json, sift_tier_field.json, sift_top.json (z v11)
  * sift_towers.json (v12: przywrocony detail + plynne przyciagniecie krawedzi + szczyty)
  * sift_final_density.json (v12: cave_struct w interpolated; surface_cap poza interpolated;
    sift_spire_new w [62..200))
- 17 nowych plikow modularnych:
  * sift_tw_{m,l,s}_mask.json
  * sift_spire_new{,_cap,_dir_x,_dir_z,_mask,_rib}.json
  * sift_surface_cap.json, sift_cap_{pit,bay,y,y_b,y_island,det2d,crack2d}.json
- Skrypt automatycznie archiwizuje i usuwa nieaktualne pliki v5..v11 (w tym sift_cap_thick.json
  z v11 oraz pozostalosci v5..v9) i automatycznie naprawia wpis deleted_mod_element w biomach.

NIETKNIETE:
- ThesiftPortalBlock.java, ThesiftPortalShape.java, ThesiftTeleporter.java
- Wszystkie tekstury (w tym chiseledrama), dimension/thesift.json, struktury.

INSTALACJA (PowerShell w Windows):
  1) Podglad bez zmian (Dry Run):
     powershell -ExecutionPolicy Bypass -File .\INSTALACJA_SIFT_WORLDGEN_V12.ps1 -Workspace "C:\Users\Jakub\MCreatorWorkspaces\wellspring" -DryRun
  2) Instalacja (dziala zarowno na czystym baseline 26/27/29.11, jak i bezposrednio na v11):
     powershell -ExecutionPolicy Bypass -File .\INSTALACJA_SIFT_WORLDGEN_V12.ps1 -Workspace "C:\Users\Jakub\MCreatorWorkspaces\wellspring"
  3) W MCreatorze: Build -> Rebuild workspace.
  4) Test w SWIEZYM swiecie (lub min. 500 blokow od wczesniej wygenerowanych chunkow).

COFNIECIE ZMIAN (Rollback):
  powershell -ExecutionPolicy Bypass -File .\INSTALACJA_SIFT_WORLDGEN_V12.ps1 -Workspace "C:\Users\Jakub\MCreatorWorkspaces\wellspring" -Rollback "_backup_sift_worldgen_v12_RRRRMMDD_GGMMSS"

STATUS WERYFIKACJI (symulator Mojanga w C / 30.8M wokseli na 4 seedach + audyt AST):
- 0 ostrzezen MIN/MAX non-overlapping (mult = 1.00, 0.50, 0.25)
- 19,865 wywolan szumu/chunk zamiast 412,016 w baseline ws26 (~20.7x mniej)
- 0 lewitujacych wokseli 3D w sift_towers, sift_spire_new i sift_surface_cap na seedach 1, 42, 12345, 99999
- Grubosc nowej pokrywy na calej mapie scisle 1..3 bloki (zero warstw >= 4 bl.)
- NIE URUCHAMIANO kompilacji Gradle/MCreator ani klienta Minecraft 26.1.2 w tym srodowisku
  (wymagany Rebuild workspace + test w grze po stronie uzytkownika).
