# 🍅 Rajčátko

Pomodoro časovač pro iOS 27 ve SwiftUI. Červený jako zralé rajče, s lehce zelenými lístky.

## Funkce
- **Rajče, které zraje** – během soustředění se rajče barví ze zelené přes oranžovou do červené.
- **Odrůdy (časové rámce)** – Cherry 15/3, Klasické 25/5, San Marzano 50/10, Volské srdce 90/15 + vlastní odrůdy.
- **Kola** – po nastaveném počtu rajčat přijde dlouhá pauza.
- **Sklizeň** – denní cíl, série dní, graf za posledních 7 dní, historie.
- Oznámení na pozadí, zvuk a vibrace, automatické spouštění fází.
- Časovač počítá podle koncového času, takže přežije přechod na pozadí i restart aplikace.

## Architektura (MVVM)
```
Pomodoro/
├── App/            – vstupní bod + AppContainer (skládá závislosti)
├── Models/         – čisté hodnotové typy (fáze, odrůda, sezení, stav)
├── Services/       – perzistence, knihovna odrůd, log sklizně, nastavení, notifikace, zvuk
├── ViewModels/     – @Observable view modely (Timer, Stats, Presets, Settings)
├── DesignSystem/   – barvy, tvary rajčete, formátování (čeština)
├── Components/     – znovupoužitelné komponenty (TomatoView, TomatoTimerView, karty…)
└── Views/          – obrazovky (Časovač, Sklizeň, Odrůdy, Nastavení)
```
Služby jsou za protokoly (`PersistenceStore`, `NotificationScheduling`, `SoundPlaying`), takže view modely jdou testovat a náhledy běží s `AppContainer.preview`.

## Požadavky
Xcode 27, iOS 27. Otevři `Pomodoro.xcodeproj` a spusť schéma **Pomodoro**.
