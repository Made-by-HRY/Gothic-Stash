# Rozwiązywanie problemów

Skrypt PowerShell dla **wersji Archolos ze Steama**. Znajduje brakujące pliki i pliki, które nie należą do folderu gry,
prowadzi przez konfigurację zalecaną przez twórców gry oraz instaluje pluginy Union i renderer DirectX 11.

!!! info "Narzędzie fanowskie"
    Stworzone przez HRY, fana, a nie przez twórców gry. Nic się nie zmieni bez twojej zgody i żaden plik gry nie jest usuwany:
    wszystko, co zostaje przeniesione lub zastąpione, trafia do folderu `TheChroniclesOfMyrtana_removed` obok folderu gry.

## Uruchomienie

Naciśnij ++win+r++, wpisz `powershell` i naciśnij ++enter++. Otworzy się **Windows PowerShell**, PowerShell 7 nie działa.
Wklej to polecenie za pomocą ++ctrl+v++ i naciśnij ++enter++:

```powershell
irm https://made-by-hry.github.io/Gothic-Stash/assets/sources/archolos_troubleshooting/ArcholosTroubleshooting.ps1 | iex
```

!!! tip "Uruchamianie skryptów jest wyłączone w tym systemie?"
    Windows uruchamia tylko te pliki skryptów PowerShell, na które pozwalają zasady wykonywania, domyślnie często żadne.
    Polecenie powyżej tego nie dotyczy, bo uruchamia tekst skryptu, a nie plik. Pobrany plik `.ps1` już tak:
    zezwól na skrypty tylko w otwartym oknie PowerShell, po jego zamknięciu nic się nie zmienia:

    ```powershell
    Set-ExecutionPolicy -Scope Process Bypass -Force
    ```

    Jeśli Windows zgłosi, że Inteligentna kontrola aplikacji zablokowała skrypt, zobacz [Zalecana konfiguracja](#zalecana-konfiguracja).

Skrypt sam znajdzie grę w bibliotekach Steama i najpierw zapyta o swój język: polski, angielski lub niemiecki.
Proponuje język, który gra ma ustawiony w Steamie (a jeśli nie zna go, język Windowsa), więc zwykle wystarczy Enter:

```
Język tego skryptu:
  1. Polski (zalecany, bo gra jest w tym języku)
  2. English
  3. Deutsch
```

Potem sprawdzi grę i pokaże menu:

```
Co chcesz zrobić?
  1. Sprawdź pliki gry
  2. Przenieś nieoczekiwane pliki poza folder gry
  3. Konfiguracja zalecana przez autorów gry, krok po kroku
  4. Dodatki polecane przez HRY: pluginy i renderer DirectX 11
  5. Więcej opcji: języki, inne pluginy, odinstalowanie
```

Żeby od razu podać opcje, np. podgląd czyszczenia po polsku, użyj tej formy:

```powershell
& ([scriptblock]::Create((irm https://made-by-hry.github.io/Gothic-Stash/assets/sources/archolos_troubleshooting/ArcholosTroubleshooting.ps1))) -Cleanup -WhatIf -ScriptLanguage Polish
```

??? note "Uruchomienie z pobranego pliku"
    1. Pobierz [ArcholosTroubleshooting.ps1](../assets/sources/archolos_troubleshooting/ArcholosTroubleshooting.ps1)
       do folderu gry (Steam: prawy przycisk myszy na grze > Zarządzaj > Przeglądaj pliki lokalne).
       Tłumaczenia i listę pluginów skrypt pobierze z tej strony.
    2. Kliknij pasek adresu tego okna folderu, wpisz `powershell` i naciśnij ++enter++.
    3. Zezwól na skrypty tylko w tym oknie (zobacz wskazówkę powyżej) i uruchom skrypt:

    ```powershell
    Set-ExecutionPolicy -Scope Process Bypass -Force
    .\ArcholosTroubleshooting.ps1
    ```

## Co oznaczają wyniki

| Wynik | Znaczenie | Rozwiązanie |
|---|---|---|
| `MISSING` | Tego pliku brakuje w grze | Steam: Właściwości > Zainstalowane pliki > Sprawdź spójność plików gry |
| `UNEXPECTED` | Mod, pozostałość albo plik utworzony przez grę | Pozycja 2 w menu albo `-Cleanup` |

- Zamknij grę przed czyszczeniem. Czyszczenie przenosi też mody dodane celowo. Zachowasz je dzięki
  `-Ignore 'Data\Plugins\zUtilities.vdf'` (`*` pasuje do wszystkiego).
- Logi, raporty awarii i `Data\$Templates$` pojawiają się przy każdym uruchomieniu gry. Nie są problemem.
- Żeby cofnąć czyszczenie, skopiuj pliki z `TheChroniclesOfMyrtana_removed\<data>` z powrotem do folderu gry.
- Sprawdzenie porównuje tylko nazwy plików, nie wykryje uszkodzonego pliku o poprawnej nazwie.

## Zalecana konfiguracja

Pozycja 3 w menu (`-Steps`) przechodzi przez to, o co proszą twórcy gry, pokazuje, co znajduje na twoim PC, i przy każdym kroku proponuje pomoc:

1. Zainstaluj grę całkowicie od nowa (najpierw skopiuj zapisy). Albo bez ponownego pobierania: przenieś nieoczekiwane pliki i sprawdź spójność plików gry w Steamie.
2. Nie dodawaj Uniona samodzielnie, wersja 2.0 już go zawiera.
3. Dodaj `KmLib.dll`, `Gothic2.exe` i folder gry do wykluczeń Windows Defendera.
4. Wyłącz Inteligentną kontrolę aplikacji (Smart App Control): Zabezpieczenia Windows > Kontrola aplikacji i przeglądarki >
   Ustawienia inteligentnej kontroli aplikacji. Ponowne włączenie może nie być możliwe bez resetowania Windowsa.
5. Zainstaluj ponownie [Microsoft Visual C++ Redistributable All-in-One](https://github.com/abbodi1406/vcredist/releases/tag/v0.107.0).
6. Upewnij się, że twój język jest dostępny, zobacz [Języki](#jezyki).

Kroki 3 i 5 zmieniają cały komputer, dlatego Windows przy każdym z nich prosi o uprawnienia administratora.

## Pluginy i renderer

Pozycja 4 w menu (`-RecommendedExtras`) instaluje to, co poleca HRY. Zostały przetestowane z Archolos, ale nie pochodzą od jego twórców.
Najpierw uruchom grę bez nich.

| Dodatek | Co robi |
|---|---|
| `Union_MarvinHelper` | Rozszerza konsolę i tryb Marvina |
| `Union_QuickLoot` | Podnoszenie przedmiotów bez otwierania ekwipunku |
| `zUtilities` | Wiele opcji rozgrywki, ustawianych w menu gry |
| `GD3D11-RB` | [Renderer DirectX 11](https://github.com/Rebrond/GD3D11-RB/releases/latest) stworzony dla Archolos |

Więcej opcji (pozycja 5) instaluje inne pluginy z [sefaris.eu](https://sefaris.eu/union/plugins) i usuwa to, co zainstalował
skrypt. Żeby zaktualizować, zainstaluj ponownie. Pluginy uruchamiają własny kod w grze: skrypt sprawdza, czy pobrany plik
pochodzi z Sefaris lub GitHuba, ale nie oceni, czy plugin jest bezpieczny i czy działa z Archolos.

## Języki

Nie każdy język jest w każdej gałęzi na Steamie. Więcej opcji > 1 (`-Language`) pokazuje aktualny stan. Na dzień 22 grudnia 2026:

| Język | Gdzie w niego zagrać |
|---|---|
| polski, angielski, niemiecki, czeski, węgierski | Gałąź podstawowa |
| hiszpański, włoski, rosyjski, ukraiński | Gałąź `crowdin` |
| hiszpański (Ameryka Łacińska) | Gałąź `v1.2.11`, stara wersja |
| francuski | Niedostępny |

Gałąź zmienisz w Steamie w Właściwości > Wersje gry i bety, a język w Właściwości > Ogólne.
Skrypt tylko otwiera te właściwości.

## Opcje

Każda pozycja menu jest też opcją. Dodaj je do polecenia z sekcji [Uruchomienie](#uruchomienie), także kilka naraz:

| Opcja | Co robi |
|---|---|
| `-Cleanup` | Przenosi nieoczekiwane pliki poza folder gry |
| `-WhatIf` | Podgląd pozostałych opcji, bez wprowadzania zmian |
| `-Steps` | Zalecana konfiguracja, krok po kroku |
| `-RecommendedExtras [all]` | Pluginy i renderer polecane przez HRY |
| `-Plugins [nazwy]` | Instaluje pluginy Union, `rec` instaluje polecane |
| `-Renderer`, `-RendererPlugins [nazwy]` | Instaluje renderer, bez jego dodatkowych pluginów lub z nimi |
| `-Uninstall <nazwy>` | Usuwa pluginy lub renderer zainstalowane przez skrypt, `all` usuwa wszystko |
| `-RestoreSystem` | Przywraca folder `System` z pliku `system.zip` w folderze gry |
| `-Language [nazwa]` | Języki gry w poszczególnych gałęziach i jak je zmienić |
| `-ScriptLanguage <nazwa>` | Język skryptu: `Polish`, `English` lub `German`, bez pytania |
| `-Ignore <ścieżki>` | Pliki, których ten przebieg ma nie ruszać |
| `-GameDir <ścieżka>` | Folder gry, jeśli nie zostanie znaleziony automatycznie |
| `-Help` | Wszystkie opcje z przykładami |

Z każdą inną opcją niż `-ScriptLanguage` skrypt nie pyta o język i używa proponowanego.
`-Help` i log są zawsze po angielsku, żeby inni mogli ci pomóc. Log jest w
`%LOCALAPPDATA%\ArcholosTroubleshooting` albo obok skryptu, jeśli uruchomiono go z pobranego pliku.

Nadal coś nie działa? Zajrzyj do [Technicznego FAQ](technical_faq.md) albo użyj [zalecanej konfiguracji](custom_config.md).
