# 🍅 Rajčátko

Pomodoro časovač pro iOS 27 ve SwiftUI. Červený jako zralé rajče, s lehce zelenými lístky.

## Funkce
- **Rajče, které zraje** – během soustředění se rajče barví ze zelené přes oranžovou do červené.
- **Odrůdy (časové rámce)** – Cherry 15/3, Klasické 25/5, San Marzano 50/10, Volské srdce 90/15 + vlastní odrůdy.
- **Kola** – po nastaveném počtu rajčat přijde dlouhá pauza.
- **Sklizeň** – denní cíl, série dní, graf za posledních 7 dní, historie.
- **Zahrada** – každé sklizené rajče zasadí rostlinku; podle série dní zahrada klíčí, roste, kvete a nese plody.
- **Záhony (témata)** – rajčata se dají pěstovat pro konkrétní cíl (např. Státnice, Moje aplikace), zahrada se dá filtrovat po záhonech.
- **Odznaky** – První sklizeň, Plný košík, Týden v řadě, Pilný zahradník, Volské srdce, Stovka; nový odznak se oslaví.
- **Live Activity** – odpočet na zamčené obrazovce a v Dynamic Islandu (kompaktní, rozbalený i minimální režim).
- Oznámení na pozadí, zvuk a vibrace, automatické spouštění fází.
- Časovač počítá podle koncového času, takže přežije přechod na pozadí i restart aplikace.

## Architektura (MVVM)
```
Pomodoro/
├── App/            – vstupní bod + AppContainer (skládá závislosti)
├── Models/         – čisté hodnotové typy (fáze, odrůda, sezení, stav, záhon, odznak, fáze zahrady)
├── Services/       – perzistence, odrůdy, záhony, log sklizně, nastavení, notifikace, zvuk,
│                     analytika sérií, BadgeEngine (čistá logika odznaků), AchievementCenter
├── ViewModels/     – @Observable view modely (Timer, Garden, Stats, Presets, Settings)
├── DesignSystem/   – barvy, tvary rajčete, formátování (čeština)
├── Components/     – znovupoužitelné komponenty (TomatoView, TomatoTimerView, karty…)
└── Views/          – obrazovky (Časovač, Zahrada, Sklizeň, Odrůdy, Nastavení)
```
Služby jsou za protokoly (`PersistenceStore`, `NotificationScheduling`, `SoundPlaying`), takže view modely jdou testovat a náhledy běží s `AppContainer.preview`.

## Testy
```bash
xcodebuild test -project Pomodoro.xcodeproj -scheme Pomodoro -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
```
`TimerViewModel` dostává hodiny jako závislost, takže testy přetáčí čas bez čekání.

## Ikona
Po změně rajčete v `Shared/TomatoView.swift` stačí spustit `Tools/IconRenderer/render.sh`.

## Požadavky
Xcode 27, iOS 27. Otevři `Pomodoro.xcodeproj` a spusť schéma **Pomodoro**.
