# Rozwiązywanie problemów

Archolos się nie uruchamia, sam się wyłącza albo źle wygląda? Ten skrypt sprawdza grę **ze Steam lub GOG** i pomaga ją naprawić.
Może też zainstalować pluginy, renderery i narzędzia, które poprawiają grafikę i sterowanie.

!!! info "Narzędzie fanowskie"
    Stworzone przez HRY, fana, a nie przez autorów gry. W grze nic się nie zmienia, dopóki nie wybierzesz tego w menu,
    a żaden plik gry nie jest usuwany: wszystko, co zostaje przeniesione lub zastąpione, trafia do [folderu kopii zapasowej](#cofanie-zmian).

## Uruchomienie skryptu

Najpierw zamknij grę. Potem użyj jednego z dwóch sposobów. Oba uruchamiają ten sam skrypt.

### Jednym poleceniem (zalecane)

Nie trzeba samodzielnie pobierać pliku, a skrypt jest zawsze w najnowszej wersji.

1. Naciśnij ++win+r++, wpisz `powershell` i naciśnij ++enter++.
2. Skopiuj to polecenie, wklej je do nowego okna za pomocą ++ctrl+v++ i naciśnij ++enter++:

    ``` { .powershell .wrap }
    irm https://made-by-hry.github.io/Gothic-Stash/assets/sources/archolos_troubleshooting/ArcholosTroubleshooting.ps1 | iex
    ```

!!! warning "uBlock Origin blokuje przycisk kopiowania?"
    Ostrzega wtedy przed atakiem „ClickFix” i niczego nie kopiuje. ClickFix to oszustwo: strona nakłania do wklejenia polecenia,
    które instaluje złośliwe oprogramowanie. Powyższe polecenie wygląda podobnie, bo pobiera skrypt z internetu i od razu go uruchamia.
    uBlock Origin nie potrafi ocenić, czy ten skrypt jest dobry, czy zły.

    Dlatego uruchamiaj takie polecenie tylko wtedy, gdy ufasz stronie, z której pochodzi:

    - **Ufasz tej stronie:** zaznacz polecenie myszą i skopiuj je za pomocą ++ctrl+c++.
    - **Nie masz pewności:** [pobierz skrypt](#z-pobranego-pliku) i zajrzyj do pliku, zanim go uruchomisz.

### Z pobranego pliku

W ten sposób możesz najpierw przeczytać skrypt albo zachować go na później.

1. Pobierz skrypt, na przykład do folderu Pobrane:

    [ArcholosTroubleshooting.ps1](../assets/sources/archolos_troubleshooting/ArcholosTroubleshooting.ps1){ .md-button download="ArcholosTroubleshooting.ps1" }

2. Otwórz folder z tym plikiem. Kliknij pasek adresu w oknie folderu, wpisz `powershell` i naciśnij ++enter++.
3. Skopiuj te dwie linie, wklej je do nowego okna za pomocą ++ctrl+v++ i naciśnij ++enter++.
   Pierwsza linia zezwala na skrypty, ale tylko w tym oknie:

    ```powershell
    Set-ExecutionPolicy -Scope Process Bypass -Force
    .\ArcholosTroubleshooting.ps1
    ```

### Jeśli skrypt się nie uruchamia

| Problem | Rozwiązanie |
|---|---|
| Wkleja się coś innego niż polecenie | uBlock Origin zablokował przycisk kopiowania, [patrz wyżej](#jednym-poleceniem-zalecane) |
| Skrypt informuje, że potrzebuje Windows PowerShell 5.1 | To okno to PowerShell 7. Naciśnij ++win+r++, wpisz `powershell` i uruchom skrypt tam |
| „Uruchamianie skryptów jest wyłączone w tym systemie” | Dotyczy to tylko pobranego pliku. Uruchom obie linie z kroku 3 w tym samym oknie |
| Uruchamia się stara wersja | Usuń stary plik, zanim ponownie pobierzesz skrypt |
| Blokuje go inteligentna kontrola aplikacji (Smart App Control) | Najpierw zdecyduj o [kroku 4 zalecanej konfiguracji](#zalecana-konfiguracja) |
| Nie może czegoś pobrać | Sprawdź połączenie z internetem i czy zapora nie blokuje programu PowerShell |

## Co wybrać

Skrypt najpierw pyta o swój język: polski, angielski lub niemiecki. Enter wybiera proponowany.
Potem znajduje grę, sprawdza jej pliki i pokazuje to menu. Wpisz numer i naciśnij ++enter++:

```
Co chcesz zrobić?
  1. Sprawdź pliki gry
  2. Konfiguracja zalecana przez autorów gry, krok po kroku
  3. Dodatki polecane przez HRY: pluginy, renderer DirectX 11 i ustawienia
  4. Więcej opcji: języki, inne pluginy, narzędzia, odinstalowanie
  5. Przenieś nieoczekiwane pliki poza folder gry
```

Pozycja 5 jest widoczna tylko wtedy, gdy skrypt znalazł nieoczekiwane pliki. Na tej stronie **4 → 2** oznacza: wybierz 4 w menu,
a potem 2 w następnym.

| Problem lub cel | Wybierz | Szczegóły |
|---|---|---|
| Gra się nie uruchamia albo sama się wyłącza | **2** | [Zalecana konfiguracja](#zalecana-konfiguracja) |
| Gra kończy się błędem „Access Violation” | **2**, potem **4 → 10** | [DEP i High DPI](#dep-i-high-dpi) |
| Gra nie może znaleźć `GOTHIC.DAT` | **4 → 1** | [Języki gry](#jezyki-gry) |
| Obraz jest nieostry albo nie mieści się na ekranie | **4 → 10** | [DEP i High DPI](#dep-i-high-dpi) |
| Rozdzielczość lub inne ustawienia się nie zapisują | **1** | [Ustawienia się nie zapisują](#ustawienia-sie-nie-zapisuja) |
| Ustawienia są zepsute | **3 → 6** | [Ustawienia bazowe](#ustawienia-bazowe) |
| Może brakować plików albo zostały pliki po modach | **1** | [Sprawdzanie plików gry](#sprawdzanie-plikow-gry) |
| Trudno sterować myszą albo Alt+Tab sprawia problemy | **4 → 6** | [GRawInput](#grawinput) |
| Chcesz lepszej grafiki albo renderer sprawia problemy | **4 → 4** | [Renderery](#renderery) |
| Masz renderer DirectX 11 i kartę graficzną AMD | **4 → 6** | [DXVK](#dxvk) |
| Chcesz wszystko, co poleca HRY | **3** | [Polecane dodatki](#polecane-dodatki) |
| Chcesz dodać lub zaktualizować pluginy | **4 → 2** | [Pluginy](#pluginy) |
| Chcesz grać w innym języku | **4 → 1** | [Języki gry](#jezyki-gry) |
| Chcesz usunąć to, co zainstalował skrypt | **4 → 7** | [Cofanie zmian](#cofanie-zmian) |
| Skrypt nie znajduje gry albo znajduje niewłaściwą | **4 → 8** | Podaj pełną ścieżkę do folderu gry |

## Zalecana konfiguracja

**Menu: 2.** O to proszą autorzy gry. Skrypt pokazuje, co znajduje na twoim komputerze, i przy każdym kroku proponuje pomoc.
Enter pomija krok.

1. **Zainstaluj grę całkowicie od nowa.** Najpierw skopiuj zapisy gry w inne miejsce. Żeby uniknąć dużego pobierania, skrypt może
   zamiast tego przenieść nieoczekiwane pliki, a Steam lub GOG Galaxy naprawi resztę po kroku 3.
2. **Nie dodawaj Union samodzielnie.** Wersja 2.0 gry już go zawiera.
3. **Dodaj grę do wykluczeń programu Windows Defender.** Wybierasz, czego nie będzie już sprawdzał ani blokował:
   całego folderu gry, jak proszą autorzy, albo tylko plików programów gry. Druga opcja jest bezpieczniejsza,
   bo dodane później pluginy i renderery są nadal sprawdzane.
4. **Wyłącz inteligentną kontrolę aplikacji (Smart App Control):** Zabezpieczenia Windows > Sterowanie aplikacjami i przeglądarką >
   Ustawienia inteligentnej kontroli aplikacji > Wyłączone. Skrypt tylko otwiera tę stronę.
5. **Zainstaluj ponownie biblioteki Visual C++** z pakietu
   [All-in-One](https://github.com/abbodi1406/vcredist/releases/tag/v0.107.0). Przygotowuje go abbodi1406, a nie Microsoft.
6. **Upewnij się, że gra ma twój język.** Zobacz [Języki gry](#jezyki-gry).

!!! tip "Wypróbuj grę po kroku 3"
    Niektórym graczom wystarczyło samo wykluczenie. Skrypt pyta, czy gra teraz działa, i jeśli tak, kończy w tym miejscu.

!!! warning "Kroki 4 i 5 zmieniają cały komputer"
    Ponowne włączenie inteligentnej kontroli aplikacji może nie być możliwe bez zresetowania systemu Windows.

Kroki 3 i 5 wymagają uprawnień administratora. Windows sam o nie poprosi, więc nie uruchamiaj skryptu jako administrator.

## Sprawdzanie plików gry

**Menu: 1.** Skrypt robi to też przy każdym uruchomieniu.

| Wynik | Znaczenie | Co zrobić |
|---|---|---|
| `BRAKUJE` | Gra powinna mieć ten plik | Napraw grę w Steam lub GOG Galaxy, patrz niżej |
| `NIEOCZEKIWANY` | Nie należy do gry: mod albo pozostałość | Nic, jeśli gra działa. W przeciwnym razie pozycja 5 w menu |

- **Naprawa w Steam:** prawy przycisk myszy na grze > Właściwości > Zainstalowane pliki > Sprawdź spójność plików gry.
- **Naprawa w GOG Galaxy:** przycisk obok Graj > Zarządzaj instalacją > Zweryfikuj / Napraw.
- **Pozycja 5 przenosi też mody dodane przez ciebie.** Zapisy gry i dodatki zainstalowane przez ten skrypt zostają.
- „Utworzone przez grę” to liczba dzienników i podobnych plików. Są normalne.
- Skrypt porównuje nazwy, więc nie zauważy uszkodzonego pliku o poprawnej nazwie. Tylko w wersji ze Steam podaje też,
  które pliki programów w folderze `System` zostały podmienione.

**Kopia folderu `System` (tylko Steam):** jeśli niczego nie brakuje i nic nie zostało podmienione, pozycja 1 proponuje zapisanie
czystego folderu jako `system.zip`. Zgódź się, chyba że uważasz, że pliki w nim były zmieniane. Jeśli później jakiś mod coś zepsuje,
**4 → 11** przywróci ten folder.

### Ustawienia się nie zapisują

Zmieniasz rozdzielczość, a przy następnym uruchomieniu wraca stara? Możliwe, że gra nie może zapisać ustawień.
Skrypt informuje o tym, jeśli przy `Gothic.ini`, `SystemPack.ini` lub `UserSettings.ini` renderera znajdzie jedną z tych przyczyn:

| Wynik | Co zrobić |
|---|---|
| Tylko do odczytu | Skrypt pyta, czy to wyłączyć. Zgódź się, chyba że to ty chronisz w ten sposób swoje ustawienia |
| Brak prawa zapisu | Prawy przycisk myszy na folderze gry > Właściwości > Zabezpieczenia > Edytuj > Użytkownicy > Modyfikacja > Zezwalaj |

Nie uruchamiaj w tym celu skryptu jako administrator, bo może on wtedy mieć prawo zapisu tam, gdzie gra go nie ma.

## DEP i High DPI

**Menu: 4 → 10.** Dwa ustawienia Windows dla `Gothic2.exe`. Nie należą do konfiguracji zalecanej przez autorów i większość graczy
ich nie potrzebuje. Skrypt pokazuje oba i proponuje tylko to, co na twoim komputerze coś zmienia.

| Ustawienie | Kiedy ma znaczenie | Co może zrobić skrypt |
|---|---|---|
| DEP, ochrona pamięci | Gra kończy się błędem „Access Violation” | Wyłączyć DEP dla gry albo pokazać, gdzie zrobić to w Windows. Tylko jeśli gra ulega awarii, bo potem jest słabiej chroniona |
| High DPI | Obraz jest nieostry albo nie mieści się na ekranie | Sprawić, żeby Windows nie powiększał gry |

Żeby to cofnąć, wybierz to samo jeszcze raz. Po przeniesieniu folderu gry trzeba ustawić to ponownie.

## Polecane dodatki

**Menu: 3.** To HRY poleca do gry. Wszystko zostało przetestowane z Archolos, ale nie pochodzi od autorów gry.
Najpierw uruchom grę bez dodatków, żeby było wiadomo, skąd bierze się ewentualny późniejszy problem.

| Dodatek | Co robi |
|---|---|
| `Union_MarvinHelper` | Rozszerza konsolę i tryb Marvin |
| `Union_QuickLoot` | Zbiera łupy bez otwierania ekwipunku |
| `zUtilities` | Wiele opcji rozgrywki, ustawianych w menu gry |
| [`GRawInput`](#grawinput) | Pobiera sygnały myszy i klawiatury bezpośrednio z Windows |
| [`GD3D11-RB`](#renderery) | Renderer DirectX 11 |
| [Ustawienia bazowe](#ustawienia-bazowe) | Zastępują twoje ustawienia bezpiecznym punktem wyjścia |

Potem wybierasz, co chcesz:

```
  1. Wszystko: pluginy, GRawInput, renderer i ustawienia bazowe
  2. Wszystko oprócz ustawień bazowych
  3. Tylko pluginy
  4. Tylko GRawInput
  5. Tylko renderer
  6. Tylko ustawienia bazowe
```

Żeby później zaktualizować dodatki, wybierz to samo jeszcze raz. HRY poleca też [DXVK](#dxvk), głównie dla kart graficznych AMD.
Nie działa na każdym komputerze, więc instaluje się go osobno.

### Ustawienia bazowe

**Menu: 3 → 6.** To pliki, na których opiera się strona [Niestandardowa konfiguracja](custom_config.md). Zastępują `Gothic.ini`,
`SystemPack.ini` oraz, jeśli masz renderer DirectX 11, jego plik `UserSettings.ini`.

- **Wszystkie twoje ustawienia zostają zresetowane**, także klawisze, głośność i pluginy. Stare pliki trafiają do [folderu kopii zapasowej](#cofanie-zmian).
- **Wybierasz wersję polską, angielską lub niemiecką.** Różnią się ustawieniami języka i klawiatury.
  Angielska jest dla wszystkich innych języków. Jeśli grasz po angielsku na niemieckiej klawiaturze, wybierz niemiecką.
- Rozdzielczość to potem 1920x1080. Zmienisz ją w grze.
- Jeśli chcesz samodzielnie wybrać ustawienia, użyj strony [Niestandardowa konfiguracja](custom_config.md).

## Renderery

**Menu: 4 → 4.** Renderery nie działają tak samo na każdym komputerze. Jeśli jeden sprawia problemy, wypróbuj inny:

| Renderer | Informacje |
|---|---|
| [`GD3D11-RB`](https://github.com/Rebrond/GD3D11-RB/releases) | **Polecany przez HRY**, przetestowany z Archolos. Od Rebrond. Autor podaje, że przy zmianach pomagały narzędzia AI |
| [`GD3D11-SaiyansKing`](https://github.com/SaiyansKing/GD3D11/releases) | Od SaiyansKing. Na nim opiera się GD3D11-RB |
| [`GD3D11-kirides`](https://github.com/kirides/GD3D11/releases) | Od kirides. Zawiera obejście [awarii przy zapisywaniu gry](https://github.com/kirides/GD3D11/issues/614) w Archolos 2.0 |
| [`GD3D11-fyryNy`](https://github.com/fyryNy/GD3D11/releases) | Od fyryNy |
| [`LegacyAltRenderer`](https://github.com/SaiyansKing/Gothic-LegacyAltRenderer/releases) | Od SaiyansKing. **To nie DirectX 11**, tylko [alternatywa](#bez-directx-11), jeśli żaden z pozostałych nie działa |

Spośród rendererów DirectX 11 HRY przetestował tylko pierwszy.

- Zainstalowany może być tylko jeden renderer. Wybrany zastępuje poprzedni, ale dopiero po pobraniu i sprawdzeniu.
- Zawsze instalowane jest najnowsze wydanie, także testowe. Żeby zaktualizować renderer, wybierz go ponownie.
- Jeśli po zmianie grafika wygląda źle, usuń `System\GD3D11\UserSettings.ini`.
- GD3D11-RB ma opcjonalne pluginy. Wybierzesz je w **4 → 5**.

### Bez DirectX 11

Jeśli nie działa żaden renderer DirectX 11, HRY poleca `LegacyAltRenderer`. Po uruchomieniu gry otwiera on okno, w którym wybierasz
sposób jej działania. **HRY poleca tam DirectX12**, który wymaga Windows 10 lub 11.

Rozdzielczość ustaw w `System\Gothic.ini`, w `zVidResFullscreenX` i `zVidResFullscreenY`. Po zmianie w grze ekran może pozostać czarny.

## Pluginy

**Menu: 4 → 2.** Pokazuje listę pluginów Union z [sefaris.eu](https://sefaris.eu/union/plugins). Podaj numery lub nazwy albo `rec`,
czyli wszystkie polecane. Żeby zaktualizować plugin, zainstaluj go ponownie.

**Ustawienia od HRY** dla zUtilities, Union_QuickLoot, Union_MarvinHelper i zGamePad są opcjonalne: **4 → 3** dodaje je do `Gothic.ini`.

!!! warning "Pluginy i narzędzia uruchamiają w grze własny kod"
    Skrypt sprawdza, skąd pochodzi pobrany plik. Nie oceni, czy plugin jest bezpieczny i czy działa z Archolos.
    Przetestowane zostały tylko polecane.

## Narzędzia

**Menu: 4 → 6.** Dwa narzędzia polecane przez HRY. To nie są pluginy Union. Żeby zaktualizować narzędzie, zainstaluj je ponownie.

### GRawInput

[GRawInput](https://github.com/SaiyansKing/GRawInput/releases) pobiera sygnały myszy i klawiatury bezpośrednio z Windows. Pomaga przy
szybkich myszach, Alt+Tab i nakładkach. Jeśli mysz jest z nim za szybka lub za wolna, zmień `SpeedMultiplierX` i `SpeedMultiplierY`
w `System\GRawInput.ini`.

### DXVK

[DXVK](https://github.com/doitsujin/dxvk/releases) uruchamia renderer DirectX 11 przez Vulkan. Według HRY to zwykle najlepszy wybór dla
kart graficznych AMD. **Bez [renderera DirectX 11](#renderery) nic nie robi**, więc najpierw zainstaluj renderer.

Skrypt pokazuje twoją kartę graficzną i wersję Vulkan w jej sterowniku. Wybierz pasującą wersję DXVK:

| DXVK | Wymaga | Dla jakich kart graficznych |
|---|---|---|
| 3, najnowsze wydanie | Vulkan 1.4 | Nowe. Dla kart Radeon RX 5000 i 6000 autorzy polecają wersję 2 |
| 2.7.1 | Vulkan 1.3 | Także dla kart Radeon RX 5000 i 6000, ale nie dla RX 400, RX 500 i Vega |
| 2.6.2 | Vulkan 1.3 | Także dla kart Radeon RX 400, RX 500 i Vega |
| 1.10.3 | Vulkan 1.1 | Starsze |

- Jeśli jedna wersja sprawia problemy, wypróbuj starszą. Zastąpi ona obecną.
- **Gra się nie uruchamia albo źle wygląda?** Usuń DXVK w **4 → 7**. Nie działa na każdym komputerze, a jego autorzy
  [oficjalnie nie wspierają Windows](https://github.com/doitsujin/dxvk/wiki/Windows).

## Języki gry

**Menu: 4 → 1.** Nie każdy język jest na każdej gałęzi Steam. Skrypt pokazuje aktualny stan i kroki potrzebne do zmiany.
Jeśli gra zgłasza, że nie może znaleźć `GOTHIC.DAT`, przyczyną może być język bez plików. Stan na 22 grudnia 2026:

| Język | Gdzie w niego zagrać na Steam |
|---|---|
| polski, angielski, niemiecki, czeski, węgierski | Gałąź podstawowa |
| hiszpański, włoski, rosyjski, ukraiński | Gałąź `crowdin` |
| hiszpański (Ameryka Łacińska) | Gałąź `v1.2.11`, stara wersja bez aktualizacji 2.0 |
| francuski | Niedostępny |

- **Zmiana gałęzi w Steam:** prawy przycisk myszy na grze > Właściwości > Wersje gry i bety. Najpierw zrób kopię zapisów gry,
  bo zapis może nie działać w innej wersji.
- **Zmiana języka w Steam:** Właściwości > Ogólne.
- **GOG** ma pięć języków z pierwszego wiersza: przycisk obok Graj > Zarządzaj instalacją > Konfiguruj > Język.

## Wersja z GOG

Pluginy, renderery, narzędzia i ustawienia działają tak samo jak w wersji ze Steam. Różnice są takie:

- **Do sprawdzenia plików skrypt potrzebuje listy z GOG.** Ma mniej niż 1 MB, a skrypt pyta, zanim ją pobierze.
- **GOG nie ma listy dla każdej wersji.** Skrypt używa wtedy listy najnowszej wersji. Pokazuje tylko różnice
  i nie przenosi żadnych plików.
- Skrypt nie może otworzyć GOG Galaxy, ale podpowiada, gdzie kliknąć.
- Nie może porównać plików gry z oryginałami i nie proponuje utworzenia `system.zip`.
- Jeśli masz obie wersje, skrypt wybiera tę ze Steam. Żeby użyć drugiej, wybierz **4 → 8**.

Obsługę GOG przetestowano z prawdziwą listą plików z GOG, ale jeszcze nie z prawdziwą instalacją.

## Cofanie zmian

**Pluginy, narzędzia lub renderer:** **4 → 7** usuwa je i przywraca pliki, które zastąpiły. Zrób to najpierw.

**DEP i High DPI:** **4 → 10** proponuje cofnięcie tego, co jest ustawione.

**Wszystko inne** jest w folderze kopii zapasowej obok folderu gry, na przykład `TheChroniclesOfMyrtana_removed\<data>`.
Skopiuj zawartość tych folderów z powrotem do folderu gry:

| Folder | Co w nim jest |
|---|---|
| `unexpected` | Pliki przeniesione poza folder gry |
| `overwritten` | Twoje stare ustawienia i pliki zastąpione przy przywracaniu folderu `System` |
| `replaced` | Pliki zastąpione przez plugin, narzędzie lub renderer. Przywraca je **4 → 7** |
| `uninstalled` | Pliki usuniętych pluginów, narzędzi i rendererów |

**Wykluczenia w Windows Defender:** Zabezpieczenia Windows > Ochrona przed wirusami i zagrożeniami > Zarządzaj ustawieniami >
Dodaj lub usuń wykluczenia.

## Opcje wiersza polecenia

Jeśli korzystasz z menu, nie są potrzebne. Żeby dodać opcje, użyj tej dłuższej formy polecenia i wpisz je na końcu.
Ten przykład pokazuje po polsku, które pliki zostałyby przeniesione:

``` { .powershell .wrap }
& ([scriptblock]::Create((irm https://made-by-hry.github.io/Gothic-Stash/assets/sources/archolos_troubleshooting/ArcholosTroubleshooting.ps1))) -Cleanup -WhatIf -ScriptLanguage Polish
```

To samo z [pobranym plikiem](#z-pobranego-pliku):

```powershell
.\ArcholosTroubleshooting.ps1 -Cleanup -WhatIf -ScriptLanguage Polish
```

!!! warning "`-Cleanup` i `-RestoreSystem` nie pytają o zgodę"
    Zaczynają działać od razu, więc najpierw zobacz podgląd z opcją `-WhatIf`.

??? note "Lista opcji"
    | Opcja | Menu | Co robi |
    |---|---|---|
    | `-Steps` | 2 | Zalecana konfiguracja, krok po kroku |
    | `-RecommendedExtras [all lub settings]` | 3 | Dodatki polecane przez HRY. `all` instaluje wszystko, `settings` tylko ustawienia bazowe |
    | `-Cleanup` | 5 | Przenosi nieoczekiwane pliki poza folder gry |
    | `-Language [nazwa]` | 4 → 1 | Języki gry na każdej gałęzi i jak je zmienić |
    | `-Plugins [nazwy]` | 4 → 2 | Instaluje lub aktualizuje pluginy, `rec` oznacza polecane |
    | `-PluginConfig [nazwy]` | 4 → 3 | Ustawienia pluginów od HRY, `all` oznacza wszystkie zainstalowane |
    | `-Renderer [nazwa]` | 4 → 4 | Instaluje lub aktualizuje renderer: `RB`, `SaiyansKing`, `kirides`, `fyryNy` lub `LegacyAltRenderer` |
    | `-RendererPlugins [nazwy]` | 4 → 5 | Instaluje GD3D11-RB z opcjonalnymi pluginami: nazwy, `all` lub `none` |
    | `-Tools [nazwy]` | 4 → 6 | Instaluje lub aktualizuje `GRawInput` lub `DXVK`. Można dodać wersję: `DXVK-3`, `DXVK-2.7.1`, `DXVK-2.6.2` lub `DXVK-1.10.3` |
    | `-Uninstall <nazwy>` | 4 → 7 | Usuwa pluginy, narzędzia lub renderer, `all` oznacza wszystko |
    | `-GameDir <ścieżka>` | 4 → 8 | Używa tego folderu gry |
    | `-ScriptLanguage <nazwa>` | 4 → 9 | Język skryptu: `Polish`, `English` lub `German` |
    | `-Compatibility` | 4 → 10 | Pokazuje DEP i High DPI i proponuje ich zmianę |
    | `-RestoreSystem` | 4 → 11 | Przywraca folder `System` z pliku `system.zip` |
    | `-WhatIf` | | Podgląd innych opcji, bez wprowadzania zmian |
    | `-Ignore <ścieżki>` | | Pliki, których skrypt ma nie ruszać, np. `'Data\Plugins\zUtilities.vdf'`. `*` pasuje do wszystkiego |
    | `-UnpackTo <ścieżka>` | | Razem z `-Renderer`: tylko rozpakowuje renderer do tego folderu |
    | `-Help` | | Wszystkie opcje z przykładami, po angielsku |

    Kilka nazw lub ścieżek oddziel przecinkami. Bez nazwy opcje z `[ ]` pokazują listę i pytają o wybór.

## Nadal nie działa?

Poproś o pomoc i dołącz dziennik, `ArcholosTroubleshooting.log`. Żeby go znaleźć, wpisz `%LOCALAPPDATA%\ArcholosTroubleshooting` w pasku
adresu okna folderu. Jeśli skrypt został pobrany, dziennik jest obok niego. Zawsze jest po angielsku, żeby inni mogli go przeczytać.
Najpierw go przejrzyj, bo ścieżki folderów mogą zawierać twoją nazwę użytkownika Windows.

Możesz też zajrzeć do [Technicznego FAQ](technical_faq.md) albo utworzyć własną [konfigurację](custom_config.md).
