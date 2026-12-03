import Foundation

/// A time frame ("tomato variety") – durations of focus and breaks.
nonisolated struct TimerPreset: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var name: String
    var tagline: String
    var focusMinutes: Int
    var shortBreakMinutes: Int
    var longBreakMinutes: Int
    var roundsUntilLongBreak: Int
    var isBuiltIn: Bool

    init(
        id: UUID = UUID(),
        name: String,
        tagline: String,
        focusMinutes: Int,
        shortBreakMinutes: Int,
        longBreakMinutes: Int,
        roundsUntilLongBreak: Int,
        isBuiltIn: Bool = false
    ) {
        self.id = id
        self.name = name
        self.tagline = tagline
        self.focusMinutes = focusMinutes
        self.shortBreakMinutes = shortBreakMinutes
        self.longBreakMinutes = longBreakMinutes
        self.roundsUntilLongBreak = roundsUntilLongBreak
        self.isBuiltIn = isBuiltIn
    }

    func minutes(for phase: PomodoroPhase) -> Int {
        switch phase {
        case .focus: focusMinutes
        case .shortBreak: shortBreakMinutes
        case .longBreak: longBreakMinutes
        }
    }

    func duration(for phase: PomodoroPhase) -> TimeInterval {
        TimeInterval(minutes(for: phase) * 60)
    }

    /// Length of one full cycle (all rounds + breaks) in minutes.
    var cycleMinutes: Int {
        focusMinutes * roundsUntilLongBreak
            + shortBreakMinutes * max(0, roundsUntilLongBreak - 1)
            + longBreakMinutes
    }

    /// Relative size of the tomato icon – longer focus means a bigger fruit.
    var fruitScale: Double {
        min(1, max(0.55, 0.45 + Double(focusMinutes) / 120))
    }
}

// MARK: - Built-in varieties

nonisolated extension TimerPreset {
    static let cherry = TimerPreset(
        id: UUID(uuidString: "6F1C2E9A-0001-4000-8000-000000000001")!,
        name: "Cherry",
        tagline: "Krátké sprinty na drobné úkoly",
        focusMinutes: 15, shortBreakMinutes: 3, longBreakMinutes: 10,
        roundsUntilLongBreak: 4, isBuiltIn: true
    )

    static let classic = TimerPreset(
        id: UUID(uuidString: "6F1C2E9A-0002-4000-8000-000000000002")!,
        name: "Klasické",
        tagline: "Osvědčených 25 minut podle Cirilla",
        focusMinutes: 25, shortBreakMinutes: 5, longBreakMinutes: 15,
        roundsUntilLongBreak: 4, isBuiltIn: true
    )

    static let sanMarzano = TimerPreset(
        id: UUID(uuidString: "6F1C2E9A-0003-4000-8000-000000000003")!,
        name: "San Marzano",
        tagline: "Delší soustředění na hlubší práci",
        focusMinutes: 50, shortBreakMinutes: 10, longBreakMinutes: 25,
        roundsUntilLongBreak: 3, isBuiltIn: true
    )

    static let oxheart = TimerPreset(
        id: UUID(uuidString: "6F1C2E9A-0004-4000-8000-000000000004")!,
        name: "Volské srdce",
        tagline: "Maraton hluboké práce",
        focusMinutes: 90, shortBreakMinutes: 15, longBreakMinutes: 30,
        roundsUntilLongBreak: 2, isBuiltIn: true
    )

    static let builtIns: [TimerPreset] = [.cherry, .classic, .sanMarzano, .oxheart]
}
