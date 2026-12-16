# Przełęcz · Godot 4.3 WebXR

Poligon do ćwiczenia lokomocji na tarasie o wymiarach 20 × 20 m. Każda płyta ma bok 1 m. Dwie skrzynie mają boki 1 m i 0,7 m, a pasiasta kolumna ma 3 m wysokości. Przy starcie pod stopami znajduje się róża wiatrów.

![Widok z emulowanej sesji WebXR z dłońmi i turkusowym znacznikiem](screenshots/webxr.png)

*Zrzut z wydania Web Release w Chromium z emulacją Meta Quest 3 (IWER).*

## Uruchomienie

Otwórz [stronę projektu](https://bartekgrzeda.github.io/rwr/) w przeglądarce gogli i wybierz **Enter VR**. Ta wersja wymaga publikacji gałęzi `lab03-hands-locomotion` z folderu `/docs`. W przeglądarce bez trybu `immersive-vr` można zobaczyć podgląd sceny. Do obsługi VR służą dwa śledzone kontrolery z mapowaniem `xr-standard`.

| Sterowanie | Działanie |
| --- | --- |
| Lewy drążek | Ruch względem kierunku patrzenia po płaszczyźnie XZ. Stała prędkość 2,5 m/s, martwa strefa 0,15. |
| Prawy drążek w bok | Natychmiastowy obrót o 30° wokół głowy. Próg wynosi 0,72. Wróć do strefy neutralnej do 0,25 przed kolejnym obrotem. |
| Prawy spust | Wyceluj w podłoże, naciśnij i puść spust. Turkusowy pierścień wskazuje dostępny cel. Po puszczeniu następuje teleportacja. |

## Kontrola na goglach

1. Unieś kolejno lewą i prawą rękę. Sprawdź zgodność stron, długość dłoni, obrót w nadgarstku i położenie palców względem kontrolera.
2. Patrząc na przemian w górę i w dół, wychyl lewy drążek. Ruch ma utrzymywać stałą wysokość i tempo. Sprawdź też ruch w bok.
3. W granicach bezpiecznej przestrzeni przesuń się fizycznie o mały krok. Przytrzymaj prawy drążek w bok. Sprawdź pojedynczy obrót bez zmiany położenia głowy. Puść i powtórz w przeciwną stronę.
4. Wyceluj w styk płyt. Po użyciu prawego spustu spójrz w dół. Wybrany punkt powinien znajdować się pod głową także po obrocie i przy innej wysokości oczu. Spróbuj wskazać skrzynię, słup i miejsce tuż przy krawędzi. W tych miejscach znacznik ma zniknąć.
5. Opuść VR z poziomu przeglądarki, sprawdź powrót podglądu i uruchom drugą sesję. Oceń płynność i komfort na docelowych goglach.

## Kod i geometria

- `project_files/main.tscn` zawiera układ XR, podgląd, światło, niebo, podłoże i kolizje. `main.gd` obsługuje uruchamianie, koniec sesji oraz sygnały WebXR. Po wyjściu odtwarza jednooki bufor obrazu w rendererze Compatibility 4.3.
- `locomotion.gd` na `XROrigin3D` rzutuje kierunek patrzenia na XZ i normalizuje kierunek ruchu. W [implementacji WebXR Godota 4.3](https://github.com/godotengine/godot/blob/4.3-stable/modules/webxr/webxr_interface_js.cpp) oś pionowa jest już odwrócona. Dlatego dodatnie Y drążka oznacza ruch w przód. Obrót przekształca pozycję i orientację układu względem aktualnej pozycji głowy.
- `teleport.gd` odbiera żądanie z prawego `select`. W kroku fizyki sprawdza pierwsze trafienie promienia o długości 10 m wzdłuż lokalnej osi −Z. Tylko górna strona podłoża w grupie `teleport_floor` jest celem. Przeszkody na warstwie 2 zasłaniają cel. Test wolnego miejsca uwzględnia promień 24 cm i krawędź tarasu.
- Pozycja początku układu po skoku to cel pomniejszony o poziomą różnicę między głową i początkiem układu w przestrzeni świata. Na tym tarasie podłoga ma Y = 0. Odjęcie pełnej różnicy obniżyłoby oczy do podłoża. Podobnie użycie pełnego kierunku kamery przy pochyleniu o 45° zmieniałoby wysokość o około 1,77 m na sekundę.
- Dłonie, taras, krajobraz i ikona powstały na potrzeby projektu. Osobne modele GLB mają początek w nadgarstku, dodatnią skalę i długość dłoni 18,7 cm bez mankietu. Ich odtworzenie umożliwiają `python3 -B tools/hands.py` i `python3 -B tools/valley.py`. Generatory korzystają wyłącznie z biblioteki standardowej Pythona.

## Testy i eksport

Potrzebne są Godot **4.3 stable** z szablonami Web tej samej wersji i Python 3. Poniższe polecenia uruchom w katalogu repozytorium.

```sh
godot --headless --xr-mode off --path project_files --import
godot --headless --xr-mode off --path project_files --export-release Web ../docs/index.html
python3 tests/check_release.py
```

Skrypt sprawdza składnię, uruchomienie sceny, rozmiary plików Web i sumy kontrolne pakietu. Uruchamia te same testy sceny, kontrolerów, promienia i ruchu na źródłach oraz bezpośrednio na `docs/index.pck`. Testy wykorzystują syntetyczne dane śledzenia i fizykę Godota. Sprawdzenie optyki, komfortu i wydajności wymaga fizycznych gogli.

Preset Web używa GL Compatibility i wyłącza wątki. Aplikacja jest bez dźwięku, więc sterownik Web to `Dummy`. Szablon Godota generuje też plik `index.audio.worklet.js`, którego aplikacja nie ładuje. Obie biblioteki WebXR z instrukcji startowej są ładowane z jsDelivr.

## Publikacja

W [Settings → Pages](https://github.com/BartekGrzeda/rwr/settings/pages) zapisz dotychczasowe źródło, a następnie ustaw **Deploy from a branch → lab03-hands-locomotion → /docs → Save**. Po zakończeniu wdrożenia odśwież stronę w goglach. Wersję rozpoznasz po tytule „Przełęcz” i czerwonej bramie. Aby wrócić do wcześniejszego wydania, przywróć poprzednie źródło Pages.
