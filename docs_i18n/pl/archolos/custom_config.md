---
render_macros: true
---

# Niestandardowa konfiguracja

Chcesz uruchomić Archolos bez potrzeby rozwiązywania problemów z [FAQ](technical_faq.md)?  
W takim razie użyj tej strony do wygenerowania sprawnej, zalecanej konfiguracji, która najprawdopodobniej rozwiąże wszystkie* twoje problemy.  
Konfiguracja będzie oparta o [najnowsze wydanie](https://github.com/Made-by-HRY/Gothic-Stash/releases/latest/).


## Ustawienia ekranu

Ustaw rozdzielczość gry i wybierz między trybem okna a pełnym ekranem.
W trybie okna możesz też wyśrodkować okno na ekranie, podaj w tym celu rozdzielczość swojego ekranu.

{{ settings_table("resolution:text", "resolution:select", "startupWindowed") }}

{{ settings_details("centerWindow", "screenResolution:text", "screenResolution:select") }}


## Ustawienia myszy

Korzystasz z nowej myszki z wysoką częstotliwością próbkowania (polling rate) i dużym DPI? W takim razie domyślne ustawienia myszy nie będą optymalne.
Ustaw `Czułość myszy` na `3` i zobacz, o ile lepiej będzie się grało. Poza tym
możesz spróbować całkiem ominąć domyślny system myszy za pomocą [GRawInput](https://github.com/SaiyansKing/GRawInput/releases/latest).

{{ settings_table("mouseSensitivity", "mouseRotationScale", "mouseSmoothing") }}


## Interfejs i rozgrywka

Opcje gry, kliknij ⊕ obok opcji, żeby zobaczyć, co robi.

{{ settings_table("invCatG1Mode", "playVideos", "showUnreadDocsIndicator", "showSummonUI", "showEnableVomit", "showFoodBonus", "itemHighlight") }}


## Różne ustawienia

Parę innych ustawień, które możesz chcieć zmienić.

{{ settings_table("fpsLimit", "fpsLimitDx11", "fpsLimitGame", "invMaxColumns", "showWeaponTrails", "hideFocus", "hideTakeAnimation") }}


## Pluginy Union

Gra dodaje sekcje konfiguracji swoich pluginów Union do pliku `Gothic.ini` przy pierwszym uruchomieniu.
Wybierz pluginy, których sekcja ma zostać dodana od razu, z domyślnymi wartościami, żeby edytować je przed grą.
Ich teksty (np. komunikaty szybkiego zapisu) i tak doda gra, w języku twojej wersji gry.

{{ settings_table("pluginZUtilities", "pluginQuickLoot", "pluginMarvinHelper", "pluginZGamepad", select_all=True) }}

Ustawienia wybranego pluginu pojawią się poniżej, z wypełnionymi domyślnymi wartościami.
Pola z klawiszami używają nazw klawiszy silnika gry, np. `KEY_F` lub `MOUSE_BUTTONRIGHT`, ich pełna lista jest w
[zInput_Const.h](https://gitlab.com/union-framework/gothic-api/-/blob/main/ZenGin/Gothic_II_Addon/API/zInput_Const.h).

{{ plugin_fields_table("zUtilities") }}

{{ plugin_fields_table("quickLoot") }}

{{ plugin_fields_table("marvinHelper") }}

{{ plugin_fields_table("zGamepad") }}


## Pobierz ZIP

Po ustawieniu wszystkich opcji powyżej według własnych upodobań wciśnij przycisk dla swojej wersji gry.  
Proszę o cierpliwość, skrypty muszą przetworzyć wszystkie ustawienia i zmodyfikować zalecaną konfigurację, może to chwilę potrwać.

Twoje ustawienia są takie same w obu plikach ZIP. Ten dla wersji Add-in/ModDB ma tylko dodatkowe podfoldery w `ZENResources` dla renderera DirectX 11,
po jednym dla każdej wersji językowej, których wersja Steam/GOG nie potrzebuje.

[Pobierz dla Steam/GOG](#pobierz-zip){ .md-button .md-button--primary data-download="steamGog" }
[Pobierz dla Add-in/ModDB](#pobierz-zip){ .md-button .md-button--primary data-download="addIn" }
{ .download-buttons }

{{ custom_config_scripts() }}
