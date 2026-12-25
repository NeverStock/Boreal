# Podręcznik użytkownika Boreal

[English](guide.md) | [Deutsch](guide-de.md) | [Español](guide-es.md) | [Français](guide-fr.md) | [Italiano](guide-it.md) | **Polski** | [Português](guide-pt.md) | [Türkçe](guide-tr.md)<br>
[Русский](guide-ru.md) | [Українська](guide-uk.md) | [Հայերեն](guide-hy.md) | [हिन्दी](guide-hi.md) | [简体中文](guide-zh-Hans.md) | [繁體中文](guide-zh-Hant.md) | [日本語](guide-ja.md) | [한국어](guide-ko.md)

## Jak rozpocząć monitorowanie

1. Pobierz obraz DMG i plik SHA-256 ze [strony najnowszego wydania](https://github.com/NeverStock/Boreal/releases/latest). Przed otwarciem [zweryfikuj obraz](../SECURITY.md). Wersja eksperymentalna nie ma podpisu Developer ID ani poświadczenia Apple. Pozostaw funkcję Gatekeeper włączoną. Przerwij instalację, jeśli nie ufasz źródłu, suma kontrolna się nie zgadza lub macOS zgłasza uszkodzenie albo złośliwe oprogramowanie.

   W przypadku Boreal 2.30 zapisz oba pliki w folderze Pobrane. Uruchom to polecenie w Terminalu i sprawdź, czy pojawi się komunikat `Boreal-2.30.dmg: OK`.

   ```sh
   cd ~/Downloads && shasum -a 256 -c Boreal-2.30.dmg.sha256
   ```

2. W systemie macOS 13 lub nowszym otwórz DMG i kliknij dwukrotnie **Boreal Installer**. Instalator używa języka systemu. Kliknij globus, aby go zmienić. Wybierz **Monitorowanie** → **Zainstaluj Boreal** → **Otwórz Boreal**. Boreal trafi do `~/Applications` bez uprawnień administratora. Chłodzeniem nadal steruje macOS. Zamknij instalator i wysuń obraz.

Kliknij ikonę na pasku menu. Wykres pokazuje temperatury CPU i GPU z ostatniej minuty. Na obsługiwanych Macach z układem Apple wskaźnik **Moc SoC** podaje szacunkową bieżącą moc układu w watach. Nie obejmuje pozostałych podzespołów ani nie mierzy szybkości rozładowania baterii.

**0 obr./min** oznacza, że wentylator się zatrzymał. Kreska oznacza brak odczytu. Na Macach bez wentylatorów ta sekcja jest ukryta. Sprawdź [dostępność czujników](../COMPATIBILITY.md#reading-the-display).

## Dostosowywanie paska menu

Kliknij koło zębate lub naciśnij **⌘,**, aby otworzyć **Ustawienia**. W polu **Język** wybierz **Systemowy** lub konkretny język. W sekcji **Pasek menu** wybierz tryb.

- **Ikona i dane** — Pokazuje ikonę i bieżące odczyty. Wskazanie mocy układu można ukryć osobno, jeśli jest dostępne.
- **Tylko ikona** — Pozostawia samą ikonę bez liczb.
- **Ukryj wszystko** — Usuwa ikonę z paska. Aby ponownie wyświetlić okno, uruchom Boreal z folderu Aplikacje.

Ikona obraca się zgodnie z prędkością najszybszego wentylatora, nawet gdy chłodzeniem steruje macOS. Zatrzymuje się, jeśli żaden czujnik nie wskazuje obrotów powyżej zera. Animacja jest wstrzymywana po ukryciu ikony, uśpieniu ekranu lub włączeniu redukcji ruchu. Jeśli Boreal nie może potwierdzić powrotu do sterowania przez macOS, pierwszeństwo ma ostrzeżenie.

Zamknięcie ostatniego okna kończy proces obsługujący okna. Monitorowanie trwa nadal. Aby zakończyć Boreal, naciśnij **⌘Q**.

## Czy Mac ogranicza wydajność?

Kliknij **Ograniczenie termiczne** pod wykresem, aby zobaczyć stan termiczny systemu, limity szybkości CPU i przydziału czasu procesora oraz dostępne ograniczenia termiczne GPU.

| Stan | Znaczenie |
| --- | --- |
| **Nie wykryto** | Brak oznak ograniczenia. Krótkie spowolnienie lub limit jednego rdzenia mogą pozostać niewykryte. |
| **Pomiar…** | Boreal ustala poziom odniesienia do porównań. |
| **Aktywne** | macOS zgłasza poważne lub krytyczne obciążenie termiczne wpływające na wydajność. |
| **Aktywne (GPU)** | Kontroler termiczny GPU zgłasza ograniczenie wydajności. |
| **Spadek wydajności** | Pod dużym obciążeniem ta sama grupa aktywnych rdzeni wielokrotnie pracuje na niższych poziomach wydajności. |
| **Prawdopodobne (CPU)** | Spadek zbiega się ze wzrostem obciążenia termicznego lub utrzymuje się przy wysokiej temperaturze CPU. To ocena przybliżona. |
| **Potwierdzony limit CPU** | macOS zgłasza limit szybkości lub przydziału czasu CPU poniżej 100%. Przyczyną może być też zarządzanie energią. |
| **Brak danych** | Odczyt jest niedostępny. |

Na modelu `Mac17,9` funkcja **CPU pod obciążeniem** jest eksperymentalna. Sprawdza CPU mniej więcej co 4 sekundy pod obciążeniem i co 2 sekundy przy wysokiej temperaturze. Przy małym obciążeniu wstrzymuje pomiary. Zieleń oznacza brak oznak ograniczenia, żółty kolor oznacza spowolnienie, pomarańczowy prawdopodobne ograniczenie, a czerwony potwierdzony limit. W podsumowaniu pierwszeństwo mają stan termiczny systemu i limity GPU. Sam komunikat **Sygnał limitu CPU** w szczegółach nie dowodzi spadku wydajności.

Gdy Mac ze zweryfikowanym profilem sterowania jest chłodny, wykres może odświeżać się co 2 sekundy, pokazując oba pomiary. Sterowanie i diagnostyka działają w każdym cyklu. Wzrost obciążenia, ostrzeżenia i zmiany trybu są widoczne od razu. W trybie samego monitorowania częstotliwość pozostaje bez zmian.

Dodatkowa kontrola CPU działa tylko wtedy, gdy okno jest widoczne. Sama wysoka temperatura nie uruchamia wskaźnika. Zobacz [opis sygnałów](../COMPATIBILITY.md#throttling-signals).

## Eksperymentalne sterowanie wentylatorami

Tryb **Monitorowanie i sterowanie wentylatorami** obsługuje wyłącznie MacBook Pro z M5 Pro o identyfikatorze `Mac17,9` w natywnym trybie arm64. Wymaga oddzielnej instalacji i zgody administratora. Najpierw przeczytaj [instrukcje konfiguracji i przywracania](../CONTROL.md). Do codziennego użytku i zgłaszania zgodności wybierz **Monitorowanie**.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="../images/guides/pl-dark.png">
    <img src="../images/guides/pl-light.png" width="480" alt="Przykładowe ustawienia z symulowanymi danymi, progiem 85 °C, wcześniejszym startem i powrotem do macOS przy 77 °C">
  </picture>
</p>

Włącz **Automatyczne chłodzenie** i wybierz 75, 80 lub 85 °C w polu **Główny próg**. Przy włączonym automatycznym powrocie macOS przejmuje sterowanie po 10 sekundach w temperaturze powrotu lub niższej. Jeśli obciążenie znów rośnie, kontrola może potrwać do 3 sekund dłużej. Bez automatycznego powrotu samo ochłodzenie nie przekazuje sterowania. Aby oddać je ręcznie, wyłącz **Automatyczne chłodzenie** i sprawdź, czy sterowanie przejął macOS.

Przełącznik **Powrót do macOS** włącza lub wyłącza automatyczne przekazanie sterowania. Kliknij temperaturę i wpisz liczbę całkowitą. Naciśnij **Return** lub przejdź do innego pola, aby zapisać. **Esc** anuluje zmianę. Błędny wpis przywraca poprzednią wartość. Przy progu 85 °C zakres wynosi 55–84 °C z krokiem 1 °C. Zmiana głównego progu zachowuje różnicę temperatur.

[Krzywa wentylatorów](../images/guides/pl-curve.png) uwzględnia wyższą temperaturę spośród CPU i GPU. Przy progu 85 °C i powrocie przy 77 °C tryb **Wcześniej** może rozpocząć chłodzenie przy 78 °C, jeśli moc układu wynosi co najmniej 35 W przez 3 sekundy.

Krzywa określa reakcję wentylatorów. Fabryczne limity termiczne pozostają bez zmian. Temperatura maksymalna zależy od obciążenia i wydajności chłodzenia. Porównaj temperatury, wydajność i obroty w [trzyminutowym teście M5 Pro](benchmark.md).

## Sprawdzanie uaktualnień

Od wersji 2.30 uruchomiona aplikacja raz dziennie sprawdza stabilne wydania w serwisie GitHub. Aby to wyłączyć, odznacz **Codziennie sprawdzaj aktualizacje** w ustawieniach. Wybierz **Sprawdź aktualizacje…** w ustawieniach lub w menu po kliknięciu ikony prawym przyciskiem. W wersji 2.29 lub starszej [pobierz instalator ręcznie](https://github.com/NeverStock/Boreal/releases/latest) jeden raz.

1. Przejrzyj numery wersji, rozmiar pliku i opis w języku wydania na GitHubie. Wybierz **Później**, aby odłożyć aktualizację, lub **Otwórz w GitHub**, aby zobaczyć szczegóły.
2. Kliknij **Pobierz**. Boreal porównuje rozmiar DMG i SHA-256 z metadanymi GitHuba. Zgodność potwierdza integralność pliku, ale nie tożsamość wydawcy. Przeczytaj [uwagi o bezpieczeństwie](../SECURITY.md#release-checks).
3. Jeśli ufasz wersji, kliknij **Otwórz instalator**. Boreal ponownie sprawdzi obraz i poprosi macOS o otwarcie instalatora. Pozostaw Gatekeeper włączony. Przerwij w razie ostrzeżenia o uszkodzeniu lub złośliwym oprogramowaniu.
4. Jeśli korzystasz ze sterowania wentylatorami, najpierw wykonaj [kroki dla instalacji chronionej](../CONTROL.md#set-up-from-the-disk-image) i upewnij się, że sterowanie przejął macOS. Zakończ Boreal skrótem **⌘Q** i wybierz **Uaktualnij Boreal**. Zmiana chronionych plików wymaga zgody administratora. Otwórz aplikację, zamknij instalator i wysuń obraz.

## Aktualizacja, przywracanie i usuwanie

Zachowaj zaufany obraz DMG. Te kroki dotyczą trybu **Monitorowanie** w `~/Applications`. W przypadku instalacji chronionej skorzystaj z [instrukcji odzyskiwania](../CONTROL.md).

- Zakończ Boreal, [zweryfikuj nowy obraz](../SECURITY.md), otwórz **Boreal Installer** i wybierz **Uaktualnij Boreal**. Poprzednia wersja trafi do `~/Applications/.Boreal.previous`. Przenieś ją przed kolejnym uaktualnieniem.
- Zakończ Boreal i wybierz w instalatorze **Czynności** → **Cofnij uaktualnienie**. Obecna wersja stanie się kopią zapasową.
- Wyłącz **Otwieraj po zalogowaniu**, zakończ Boreal i wybierz **Czynności** → **Usuń Boreal…**. Ustawienia i kopie zapasowe zostaną zachowane.

## Zgłaszanie zgodności

Wybierz [Issues → New issue → Mac compatibility report](https://github.com/NeverStock/Boreal/issues/new?template=01-mac-compatibility.yml). Szczególnie przydatne są raporty z Maców bez wentylatorów i z procesorami Intel. Przeczytaj [wskazówki](../COMPATIBILITY.md#share-a-result) i pomiń numery seryjne, nazwy użytkowników oraz inne dane prywatne.

[Wróć do strony Boreal](../README.md) | [Historia zmian](../CHANGELOG.md) | [Zgłoś problem z bezpieczeństwem](../SECURITY.md#reporting)
