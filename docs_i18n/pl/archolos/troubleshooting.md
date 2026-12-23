# Rozwiązywanie problemów

Archolos się nie uruchamia, sam się wyłącza albo źle wygląda? Ten skrypt sprawdza grę **ze Steam lub GOG** i pomaga ją naprawić.
Może też zainstalować pluginy, renderer DirectX 11 oraz GRawInput do obsługi myszy.

!!! info "Narzędzie fanowskie"
    Stworzone przez HRY, fana, a nie przez autorów gry. W grze nic się nie zmienia, dopóki nie wybierzesz tego w menu,
    a żaden plik gry nie jest usuwany: wszystko, co zostaje przeniesione lub zastąpione, trafia do [folderu kopii zapasowej](#cofanie-zmian).

## Uruchomienie skryptu

1. Zamknij grę.
2. Naciśnij ++win+r++, wpisz `powershell` i naciśnij ++enter++.
3. Skopiuj to polecenie, wklej je do niebieskiego lub czarnego okna za pomocą ++ctrl+v++ i naciśnij ++enter++:

    ```powershell
    irm https://made-by-hry.github.io/Gothic-Stash/assets/sources/archolos_troubleshooting/ArcholosTroubleshooting.ps1 | iex
    ```

4. Wybierz język skryptu: polski, angielski lub niemiecki. Enter wybiera proponowany.

Skrypt znajdzie grę, sprawdzi jej pliki i pokaże to menu. Wpisz numer i naciśnij ++enter++:

```
Co chcesz zrobić?
  1. Sprawdź pliki gry
  2. Konfiguracja zalecana przez autorów gry, krok po kroku
  3. Dodatki polecane przez HRY: pluginy, renderer DirectX 11 i ustawienia
  4. Więcej opcji: języki, inne pluginy, odinstalowanie
  5. Przenieś nieoczekiwane pliki poza folder gry
```

Pozycja 5 jest widoczna tylko wtedy, gdy skrypt znalazł nieoczekiwane pliki.

??? question "Skrypt się nie uruchamia albo nie znajduje gry"
    | Problem | Rozwiązanie |
    |---|---|
    | Skrypt informuje, że potrzebuje Windows PowerShell 5.1 | To okno to PowerShell 7. Otwórz **Windows PowerShell** z menu Start |
    | „Uruchamianie skryptów jest wyłączone w tym systemie” | Dotyczy to tylko pobranego pliku. Użyj polecenia powyżej albo zobacz następną ramkę |
    | Blokuje go inteligentna kontrola aplikacji (Smart App Control) | Najpierw zdecyduj o [kroku 4 zalecanej konfiguracji](#zalecana-konfiguracja) |
    | Nie może czegoś pobrać | Sprawdź połączenie z internetem i czy zapora nie blokuje programu PowerShell |
    | Nie znajduje gry albo znajduje niewłaściwą | Wybierz 4, potem 7 i podaj pełną ścieżkę do folderu gry |

??? note "Uruchomienie z pobranego pliku"
    1. Otwórz folder gry. Steam: prawy przycisk myszy na grze > Zarządzaj > Przeglądaj pliki lokalne.
       GOG Galaxy: przycisk obok Graj > Zarządzaj instalacją > Pokaż folder.
    2. Zapisz w nim plik [ArcholosTroubleshooting.ps1](../assets/sources/archolos_troubleshooting/ArcholosTroubleshooting.ps1).
       Wszystko inne, czego potrzebuje, skrypt pobierze z tej strony.
    3. Kliknij pasek adresu w oknie folderu, wpisz `powershell` i naciśnij ++enter++.
    4. Zezwól na skrypty tylko w tym oknie i uruchom skrypt:

    ```powershell
    Set-ExecutionPolicy -Scope Process Bypass -Force
    .\ArcholosTroubleshooting.ps1
    ```

## Co wybrać

**4 → 2** oznacza: wybierz 4 w menu, a potem 2 w następnym.

| Problem lub cel | Wybierz | Szczegóły |
|---|---|---|
| Gra się nie uruchamia albo sama się wyłącza | **2** | [Zalecana konfiguracja](#zalecana-konfiguracja) |
| Może brakować plików albo zostały pliki po modach | **1** | [Sprawdzanie plików gry](#sprawdzanie-plikow-gry) |
| Ustawienia są zepsute | **3 → 5** | [Ustawienia bazowe](#ustawienia-bazowe) |
| Chcesz wszystko, co poleca HRY | **3** | [Polecane dodatki](#polecane-dodatki) |
| Chcesz lepszej grafiki albo renderer sprawia problemy | **4 → 4** | [Renderery DirectX 11](#renderery-directx-11) |
| Trudno sterować myszą albo Alt+Tab sprawia problemy | **4 → 2** | [GRawInput](#pluginy-i-grawinput) |
| Chcesz dodać lub zaktualizować pluginy | **4 → 2** | [Pluginy i GRawInput](#pluginy-i-grawinput) |
| Chcesz grać w innym języku | **4 → 1** | [Języki gry](#jezyki-gry) |
| Chcesz usunąć to, co zainstalował skrypt | **4 → 6** | [Cofanie zmian](#cofanie-zmian) |

## Zalecana konfiguracja

**Menu: 2.** O to proszą autorzy gry. Skrypt pokazuje, co znajduje na twoim komputerze, i przy każdym kroku proponuje pomoc.
Enter pomija krok.

1. **Zainstaluj grę całkowicie od nowa.** Najpierw skopiuj zapisy gry w inne miejsce. Żeby uniknąć dużego pobierania, skrypt może
   zamiast tego przenieść nieoczekiwane pliki, a Steam lub GOG Galaxy naprawi resztę po kroku 3.
2. **Nie dodawaj Union samodzielnie.** Wersja 2.0 gry już go zawiera.
3. **Dodaj grę do wykluczeń programu Windows Defender.** Możesz wybrać cały folder gry, jak proszą autorzy,
   albo tylko pliki programów gry. Druga opcja jest bezpieczniejsza, bo wszystko inne jest nadal sprawdzane.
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
- Skrypt porównuje tylko nazwy. Nie zauważy uszkodzonego pliku o poprawnej nazwie.

W wersji ze Steam skrypt proponuje też zapisanie czystego folderu `System` jako `system.zip`. Zgódź się, chyba że uważasz, że pliki
w nim były zmieniane. Jeśli później jakiś mod coś zepsuje, **4 → 9** przywróci ten folder.

## Polecane dodatki

**Menu: 3.** To HRY poleca do gry. Wszystko zostało przetestowane z Archolos, ale nie pochodzi od autorów gry.
Najpierw uruchom grę bez dodatków, żeby było wiadomo, skąd bierze się ewentualny późniejszy problem.

| Dodatek | Co robi |
|---|---|
| `Union_MarvinHelper` | Rozszerza konsolę i tryb Marvin |
| `Union_QuickLoot` | Zbiera łupy bez otwierania ekwipunku |
| `zUtilities` | Wiele opcji rozgrywki, ustawianych w menu gry |
| `GRawInput` | Pobiera sygnały myszy i klawiatury bezpośrednio z Windows |
| `GD3D11-RB` | Renderer DirectX 11 |
| Ustawienia bazowe | Zastępują twoje ustawienia bezpiecznym punktem wyjścia |

Potem wybierasz, co chcesz:

```
  1. Wszystko: pluginy, renderer i ustawienia bazowe
  2. Pluginy i renderer, bez ustawień bazowych
  3. Tylko pluginy
  4. Tylko renderer
  5. Tylko ustawienia bazowe
```

GRawInput jest tu liczony jako plugin. Żeby później zaktualizować dodatki, wybierz to samo jeszcze raz.

### Ustawienia bazowe

**Menu: 3 → 5.** To pliki, na których opiera się strona [Niestandardowa konfiguracja](custom_config.md). Zastępują `Gothic.ini`,
`SystemPack.ini` oraz, jeśli masz renderer, jego plik `UserSettings.ini`.

- **Wszystkie twoje ustawienia zostają zresetowane**, także klawisze, głośność i pluginy. Stare pliki trafiają do [folderu kopii zapasowej](#cofanie-zmian).
- Rozdzielczość to potem 1920x1080. Zmienisz ją w grze.
- Jeśli chcesz samodzielnie wybrać ustawienia, użyj strony [Niestandardowa konfiguracja](custom_config.md).

## Renderery DirectX 11

**Menu: 4 → 4.** Renderery nie działają tak samo na każdym komputerze. Jeśli jeden sprawia problemy, wypróbuj inny:

| Renderer | Informacje |
|---|---|
| [`GD3D11-RB`](https://github.com/Rebrond/GD3D11-RB/releases) | **Polecany przez HRY**, przetestowany z Archolos. Od Rebrond. Autor podaje, że przy zmianach pomagały narzędzia AI |
| [`GD3D11-SaiyansKing`](https://github.com/SaiyansKing/GD3D11/releases) | Od SaiyansKing. Na nim opiera się GD3D11-RB |
| [`GD3D11-kirides`](https://github.com/kirides/GD3D11/releases) | Od kirides. Zawiera obejście [awarii przy zapisywaniu gry](https://github.com/kirides/GD3D11/issues/614) w Archolos 2.0 |
| [`GD3D11-fyryNy`](https://github.com/fyryNy/GD3D11/releases) | Od fyryNy |

Trzy ostatnie nie były testowane przez HRY.

- Zainstalowany może być tylko jeden renderer. Wybrany zastępuje poprzedni, ale dopiero po pobraniu i sprawdzeniu.
- Zawsze instalowane jest najnowsze wydanie, także testowe. Żeby zaktualizować renderer, wybierz go ponownie.
- Jeśli po zmianie grafika wygląda źle, usuń `System\GD3D11\UserSettings.ini`.
- GD3D11-RB ma opcjonalne pluginy. Wybierzesz je w **4 → 5**.

## Pluginy i GRawInput

**Menu: 4 → 2.** Pokazuje listę do wyboru: pluginy Union z [sefaris.eu](https://sefaris.eu/union/plugins) oraz
[GRawInput](https://github.com/SaiyansKing/GRawInput/releases) z GitHuba. Podaj numery lub nazwy albo `rec`, czyli wszystkie
polecane. Żeby zaktualizować plugin, zainstaluj go ponownie.

- **GRawInput** pomaga przy szybkich myszach, Alt+Tab i nakładkach. Jeśli mysz jest z nim za szybka lub za wolna,
  zmień `SpeedMultiplierX` i `SpeedMultiplierY` w `System\GRawInput.ini`.
- **Ustawienia od HRY** dla zUtilities, Union_QuickLoot, Union_MarvinHelper i zGamePad są opcjonalne: **4 → 3** dodaje je do `Gothic.ini`.

!!! warning "Pluginy uruchamiają w grze własny kod"
    Skrypt sprawdza, skąd pochodzi pobrany plik. Nie oceni, czy plugin jest bezpieczny i czy działa z Archolos.
    Przetestowane zostały tylko polecane.

## Języki gry

**Menu: 4 → 1.** Nie każdy język jest na każdej gałęzi Steam. Skrypt pokazuje aktualny stan i kroki potrzebne do zmiany.
Stan na 22 grudnia 2026:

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

Pluginy, renderery i ustawienia działają tak samo jak w wersji ze Steam. Różnice są takie:

- **Do sprawdzenia plików skrypt potrzebuje listy z GOG.** Ma mniej niż 1 MB, a skrypt pyta, zanim ją pobierze.
- **GOG nie ma listy dla każdej wersji.** Skrypt używa wtedy listy najnowszej wersji. Pokazuje tylko różnice
  i nie przenosi żadnych plików.
- Skrypt nie może otworzyć GOG Galaxy, ale podpowiada, gdzie kliknąć.
- Nie może porównać plików gry z oryginałami i nie proponuje utworzenia `system.zip`.
- Jeśli masz obie wersje, skrypt wybiera tę ze Steam. Żeby użyć drugiej, wybierz **4 → 7**.

Obsługę GOG przetestowano z prawdziwą listą plików z GOG, ale jeszcze nie z prawdziwą instalacją.

## Cofanie zmian

**Pluginy, GRawInput lub renderer:** **4 → 6** usuwa je i przywraca pliki, które zastąpiły. Zrób to najpierw.

**Wszystko inne** jest w folderze kopii zapasowej obok folderu gry, na przykład `TheChroniclesOfMyrtana_removed\<data>`.
Skopiuj zawartość tych folderów z powrotem do folderu gry:

| Folder | Co w nim jest |
|---|---|
| `unexpected` | Pliki przeniesione poza folder gry |
| `overwritten` | Twoje stare ustawienia i pliki zastąpione przy przywracaniu folderu `System` |
| `replaced` | Pliki zastąpione przez plugin lub renderer. Przywraca je **4 → 6** |
| `uninstalled` | Pliki usuniętych pluginów i rendererów |

**Wykluczenia w Windows Defender:** Zabezpieczenia Windows > Ochrona przed wirusami i zagrożeniami > Zarządzaj ustawieniami >
Dodaj lub usuń wykluczenia.

## Opcje wiersza polecenia

Jeśli korzystasz z menu, nie są potrzebne. Żeby dodać opcje do polecenia, użyj tej formy. Ten przykład pokazuje po polsku, które
pliki zostałyby przeniesione:

```powershell
& ([scriptblock]::Create((irm https://made-by-hry.github.io/Gothic-Stash/assets/sources/archolos_troubleshooting/ArcholosTroubleshooting.ps1))) -Cleanup -WhatIf -ScriptLanguage Polish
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
    | `-Plugins [nazwy]` | 4 → 2 | Instaluje lub aktualizuje pluginy i GRawInput, `rec` oznacza polecane |
    | `-PluginConfig [nazwy]` | 4 → 3 | Ustawienia pluginów od HRY, `all` oznacza wszystkie zainstalowane |
    | `-Renderer [nazwa]` | 4 → 4 | Instaluje lub aktualizuje renderer: `RB`, `SaiyansKing`, `kirides` lub `fyryNy` |
    | `-RendererPlugins [nazwy]` | 4 → 5 | Instaluje GD3D11-RB z opcjonalnymi pluginami: nazwy, `all` lub `none` |
    | `-Uninstall <nazwy>` | 4 → 6 | Usuwa pluginy lub renderer, `all` oznacza wszystko |
    | `-GameDir <ścieżka>` | 4 → 7 | Używa tego folderu gry |
    | `-ScriptLanguage <nazwa>` | 4 → 8 | Język skryptu: `Polish`, `English` lub `German` |
    | `-RestoreSystem` | 4 → 9 | Przywraca folder `System` z pliku `system.zip` |
    | `-WhatIf` | | Podgląd innych opcji, bez wprowadzania zmian |
    | `-Ignore <ścieżki>` | | Pliki, których skrypt ma nie ruszać, np. `'Data\Plugins\zUtilities.vdf'`. `*` pasuje do wszystkiego |
    | `-UnpackTo <ścieżka>` | | Razem z `-Renderer`: tylko rozpakowuje renderer do tego folderu |
    | `-Help` | | Wszystkie opcje z przykładami, po angielsku |

    Kilka nazw lub ścieżek oddziel przecinkami. Bez nazwy opcje z `[ ]` pokazują listę i pytają o wybór.

## Nadal nie działa?

Poproś o pomoc i dołącz dziennik. Zawsze jest po angielsku, żeby inni mogli go przeczytać:
`%LOCALAPPDATA%\ArcholosTroubleshooting\ArcholosTroubleshooting.log` albo obok skryptu, jeśli został pobrany.
Najpierw go przejrzyj, bo ścieżki folderów mogą zawierać twoją nazwę użytkownika Windows.

Możesz też zajrzeć do [Technicznego FAQ](technical_faq.md) albo utworzyć własną [konfigurację](custom_config.md).
