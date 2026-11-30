========================================================================
WellSpring - Sift Worldgen v11 (poprawka generatora wymiaru wellspring:thesift)
========================================================================

ZAKRES PACZKI (21 plikow density_function/*.json + automatyczna naprawa biomu Pitcher):
- 12 zmodyfikowanych plikow density_function/*.json:
  * sift_towers.json        - naprawione klasyczne iglice/mesy (M, L, S):
                              monotoniczne zwezanie w gore + poszerzona stopa u podstawy,
                              usuniete odwracajace sie nawisy -0.14*taper_cap i 0.12*detail(y=0.8)
                              (0 pływajacych wokseli zamiast ~69% posiekanych kolumn).
  * sift_top.json, sift_floor.json, sift_tier_field.json, sift_cav_flat.json,
    sift_cap_m.json, sift_cap_l.json, sift_cap_s.json
                            - zamiana flat_cache (siatka 4x4) na gladkie cache_2d.
  * sift_carve.json, sift_cave_struct.json, sift_bridges.json
                            - cache_2d na szumach 2D (y_scale=0), bez zmiany ksztaltu jaskin.
  * sift_final_density.json - przeniesienie sift_surface_cap oraz sift_cave_struct do
                              minecraft:interpolated; dodana izolowana galaz sift_spire_new.

- 9 nowych plikow modularnych density_function/*.json:
  * sift_tw_m_mask.json, sift_tw_l_mask.json, sift_tw_s_mask.json
  * sift_spire_new.json, sift_spire_new_mask.json, sift_spire_new_cap.json, sift_spire_new_rib.json
    (nowy, rzadki ~1.5-2% typ iglicy: zebrowany monolit ostrozwezajacy sie ku gorze;
     latwy do wylaczenia jednym usunieciem galezi sift_spire_new z sift_final_density.json)
  * sift_surface_cap.json, sift_cap_thick.json
    (cienka ~2.4-2.8-blokowa pokrywa wylacznie nad otworami/szczelinami na wyspach
     sift_mass >= -0.105; ZERO plaskich dachow nad otwarta otchlania; jaskinie pod y=62 nietkniete)

- Automatyczna naprawa ukrytego bledu MCreatora w biomach Siftu (Pitcher / Biomtorch / Roseatebarrens):
  * W workspace 29.11.2026 elementy Pitcher.mod.json i Biomtorch.mod.json mialy nadal
    ustawione "spawnParticles": true + "CUSTOM:Siftnights" (usuniety dawniej element na rzecz
    SiftMotes.java). Poniewaz Pitcher mial locked_code=false, 'Rebuild workspace' w MCreatorze
    nadpisywal data/wellspring/worldgen/biome/pitcher.json wpisem wellspring:deleted_mod_element,
    co blokowalo ladowanie rejestrow Minecrafta 26.1.2.
  * Instalator automatycznie wylacza spawnParticles i czysci odwolanie do usunietych czasteczek
    w elements/*.mod.json oraz usuwa ewentualny wpis wellspring:deleted_mod_element z biome/*.json
    (z pelnym backupem przed zmiana).

NIETKNIETE:
- ThesiftPortalBlock.java, ThesiftPortalShape.java, ThesiftTeleporter.java
- Wszystkie tekstury (w tym chiseledrama), dimension/thesift.json, struktury.

INSTALACJA (PowerShell w Windows):
  powershell -ExecutionPolicy Bypass -File .\INSTALACJA_SIFT_WORLDGEN_V11.ps1 -Workspace "C:\Users\Jakub\MCreatorWorkspaces\wellspring"

PODGLAD BEZ ZMIAN (Dry Run):
  powershell -ExecutionPolicy Bypass -File .\INSTALACJA_SIFT_WORLDGEN_V11.ps1 -Workspace "C:\Users\Jakub\MCreatorWorkspaces\wellspring" -DryRun

COFNIECIE ZMIAN (Rollback):
  powershell -ExecutionPolicy Bypass -File .\INSTALACJA_SIFT_WORLDGEN_V11.ps1 -Workspace "C:\Users\Jakub\MCreatorWorkspaces\wellspring" -Rollback "_backup_sift_worldgen_v11_RRRRMMDD_GGMMSS"

STATUS WERYFIKACJI:
- Zweryfikowano statycznie w Pythonie (dokladny symulator Perlin/NormalNoise Mojanga
  + flood-fill 3D na 4 seedach + audyt przedzialowy MIN/MAX):
  * 0 ostrzezen MIN/MAX non-overlapping (przyczyna 450k warn w v8 usunieta)
  * 10,794 wywolan szumu/chunk zamiast 472,332 w baseline i 517,644 w v9 (~43.8x mniej)
  * 0 pływajacych wokseli 3D w klasycznych i nowych iglicach na seedach 1, 42, 12345, 99999
  * 0 nowych lewitujacych plat nad otchlania na seedach 1, 42, 12345, 99999
- NIE URUCHAMIANO kompilacji Gradle/MCreator ani klienta Minecraft 26.1.2 w tym srodowisku
  (wymagany Rebuild workspace + test na SWIEZYM swiecie po stronie uzytkownika).
