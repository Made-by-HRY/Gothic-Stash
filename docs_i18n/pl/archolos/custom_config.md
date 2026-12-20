---
render_macros: true
---

# Niestandardowa Konfiguracja

Chcesz uruchomić Archolos bez potrzeby rozwiązywania problemów z [FAQ](technical_faq.md)?
Więc użyj tej strony do wygenerowania sprawnej rekomendowanej konfiguracji, która powinna najprawdopodobniej rozwiązać wszystkie* twoje problemy.
Konfiguracja będzie oparta o [najnowsze wydanie](https://github.com/Made-by-HRY/Gothic-Stash/releases/latest/).


## Ustaw Rozdzielczość Gry

Tylko ostatnia zmiana się liczy albo wpisz ręcznie, albo wybierz z listy.

{{ settings_table("resolution:text", "resolution:select") }}


## Wyśrodkuj Okno

Może chcesz, aby okno gry było wyśrodkowane na ekranie? Żeby tak było, podaj rozdzielczość swojego ekranu poniżej. 
Opierając się na rozdzielczości ekranu i rozdzielczości gry, zostaną obliczone wartości `WindowPosX` i `WindowPosY` w pliku `SystemPack.ini`.

{{ settings_table("screenResolution") }}


## Ustawienia Myszy

Korzystasz z nowej myszki z szybką częstotliwością odświeżania i dużym DPI? Więc domyślne ustawienia myszy nie będą optymalne.
Ustaw `Czułość myszy` na `3` i zobacz, o ile lepiej będzie się grało. Poza tym 
możesz spróbować ominąć całkiem domyślny system myszki za pomocą [GRawInput](https://github.com/SaiyansKing/GRawInput/releases/latest). 

{{ settings_table("mouseSensitivity", "mouseRotationScale", "mouseSmoothing") }}


## Ustawienia Pada

Chcesz grać na padzie? Jego obsługa jest domyślnie wyłączona, możesz ją włączyć tutaj.
Te ustawienia są zapisywane w sekcji `[ZGAMEPAD]` pliku `Gothic.ini`.

{{ settings_table("gamepadEnabled", "gamepadVibration", "gamepadHintsIconScale") }}


## Interfejs i Rozgrywka

Opcje gry, najedź na numer obok opcji, żeby zobaczyć, co robi.

{{ settings_table("invCatG1Mode", "playVideos", "showUnreadDocsIndicator", "showSummonUI", "showEnableVomit", "showFoodBonus") }}


## Różne Ustawienia

Pare innych ustawień, które może chcesz zmienić.

{{ settings_table("fpsLimit", "invMaxColumns", "showWeaponTrails", "hideFocus", "hideTakeAnimation") }}


## Pluginy Union

Gra dodaje sekcje konfiguracji swoich pluginów Union do pliku `Gothic.ini` przy pierwszym uruchomieniu.
Wybierz pluginy, których sekcja ma zostać dodana od razu, z domyślnymi wartościami, żeby edytować je przed grą.
Ich teksty (np. komunikaty szybkiego zapisu) i tak doda gra, w języku twojej wersji gry.

{{ settings_table("pluginZUtilities", "pluginQuickLoot", "pluginMarvinHelper") }}

Ustawienia wybranego pluginu pojawią się poniżej, z wypełnionymi domyślnymi wartościami.

{{ plugin_fields_table("zUtilities") }}

{{ plugin_fields_table("quickLoot") }}

{{ plugin_fields_table("marvinHelper") }}


## Pobierz ZIP

Po ustawieniu wszystkich wyżej według własnych upodobań wciśnij przycisk poniżej.
Proszę, wykaż się cierpliwością, ponieważ program musi przygotować pliki według ustawień, może to chwilę potrwać.

[Pobierz Niestandardową Konfigurację Ze Wszystkimi Ustawieniami Ustawionymi Powyżej](#pobierz-zip){ .md-button .md-button--primary #download-zip-button }  

{{ custom_config_scripts() }}
