# RWR – WebXR

Scena testowa w Godot 4.3 z rendererem Compatibility. Na podłożu 20 × 20 m stoją dwa sześciany o bokach 1 m i 0,7 m oraz walec o wysokości 3 m. Każda bryła ma własny materiał i dopasowaną kolizję.

## Uruchomienie

Otwórz [stronę projektu](https://bartekgrzeda.github.io/rwr/) w przeglądarce gogli i wybierz **Enter VR**. Ta wersja wymaga publikacji gałęzi `lab03-hands-locomotion` z folderu `/docs`. W przeglądarce bez trybu `immersive-vr` można zobaczyć podgląd sceny. Do obsługi VR służą dwa śledzone kontrolery z mapowaniem `xr-standard`.

| Sterowanie | Działanie |
| --- | --- |
| Lewy drążek | Ruch względem kierunku patrzenia po płaszczyźnie XZ. Stała prędkość 2,5 m/s, martwa strefa 0,15. |
| Prawy drążek w bok | Natychmiastowy obrót o 30° wokół głowy. Próg wynosi 0,72. Wróć do strefy neutralnej do 0,25 przed kolejnym obrotem. |
| Prawy spust | Wyceluj w podłoże, naciśnij i puść spust. Turkusowy pierścień wskazuje dostępny cel. Po puszczeniu następuje teleportacja. |

## Struktura projektu

- W `project_files/main.tscn` rozwiń `Level`, aby edytować podłoże, bryły, kolizje, niebo i światło. Modele dłoni z `assets/models/` są przypięte do kontrolerów w `XROrigin3D`.
- `main.gd` przełącza widok między podglądem przeglądarki a sesją WebXR.
- `locomotion.gd` rzutuje kierunek patrzenia na płaszczyznę XZ. Dzięki temu pochylenie głowy nie zmienia wysokości ani prędkości ruchu. Snap turn obraca cały układ XR wokół aktualnej pozycji głowy.
- `teleport.gd` sprawdza pierwsze trafienie promienia z prawego kontrolera. Cel musi leżeć na górnej powierzchni podłoża z grupy `teleport_floor`. Ruch i teleportacja korzystają z tej samej kontroli wolnego miejsca przy przeszkodach i krawędziach.
- Przy teleportacji od punktu docelowego odejmowane jest poziome przesunięcie głowy względem początku układu XR. Dzięki temu wybrany punkt wypada pod głową nawet po fizycznym kroku w bok. Wysokość oczu nadal wynika ze śledzenia gogli.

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

W [Settings → Pages](https://github.com/BartekGrzeda/rwr/settings/pages) zapisz dotychczasowe źródło, a następnie ustaw **Deploy from a branch → lab03-hands-locomotion → /docs → Save**. Po zakończeniu wdrożenia odśwież stronę w goglach. Wersję rozpoznasz po tytule „RWR – WebXR” i czerwonej bramie. Aby wrócić do wcześniejszego wydania, przywróć poprzednie źródło Pages.
