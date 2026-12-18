import Foundation

struct DoseTime: Identifiable, Codable, Hashable {
    var id = UUID()
    var hour: Int
    var minute: Int

    var label: String { String(format: "%02d:%02d", hour, minute) }
}

struct Medication: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var doses: [DoseTime]
    /// Minutos entre cada notificação insistente depois do alarme.
    var nagIntervalMinutes: Int = 10
    /// Quantas notificações insistentes mandar se você não marcar "Tomei".
    var nagCount: Int = 6
    var alarmEnabled: Bool = true
}

struct DoseRecord: Identifiable, Codable, Hashable {
    var id = UUID()
    var medID: UUID
    var medName: String
    var doseKey: String
    var scheduledAt: Date
    var takenAt: Date
}

/// Uma dose concreta: um remédio num dia e horário específicos.
struct DoseInstance: Hashable {
    let med: Medication
    let scheduledAt: Date

    var key: String { DoseInstance.key(for: scheduledAt) }

    static func key(for date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd'T'HH:mm"
        return f.string(from: date)
    }
}

enum DoseMath {
    static func date(on day: Date, hour: Int, minute: Int, calendar: Calendar = .current) -> Date? {
        calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day)
    }

    /// Doses de um remédio entre `start` e `end`.
    static func instances(of med: Medication, from start: Date, to end: Date, calendar: Calendar = .current) -> [DoseInstance] {
        var result: [DoseInstance] = []
        var day = calendar.startOfDay(for: start)
        while day <= end {
            for d in med.doses {
                if let at = date(on: day, hour: d.hour, minute: d.minute, calendar: calendar), at >= start, at <= end {
                    result.append(DoseInstance(med: med, scheduledAt: at))
                }
            }
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        return result.sorted { $0.scheduledAt < $1.scheduledAt }
    }
}
