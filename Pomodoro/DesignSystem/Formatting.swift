import Foundation

/// Czech plural forms (1 rajče, 2–4 rajčata, 5+ rajčat).
enum CzechPlural {
    static func form(_ count: Int, one: String, few: String, many: String) -> String {
        switch count {
        case 1: one
        case 2...4: few
        default: many
        }
    }

    static func tomatoes(_ count: Int) -> String {
        "\(count) \(form(count, one: "rajče", few: "rajčata", many: "rajčat"))"
    }

    static func days(_ count: Int) -> String {
        "\(count) \(form(count, one: "den", few: "dny", many: "dní"))"
    }

    static func rounds(_ count: Int) -> String {
        "\(count) \(form(count, one: "kolo", few: "kola", many: "kol"))"
    }
}

enum DurationText {
    static func minutes(_ total: Int) -> String {
        let hours = total / 60
        let minutes = total % 60
        switch (hours, minutes) {
        case (0, _): return "\(minutes) min"
        case (_, 0): return "\(hours) h"
        default: return "\(hours) h \(minutes) min"
        }
    }
}
