import Foundation
import SwiftUI

@MainActor
final class Store: ObservableObject {
    static let shared = Store()
    static let maxMedications = 5

    @Published private(set) var medications: [Medication] = []
    @Published private(set) var history: [DoseRecord] = []

    private let medsKey = "medications.v1"
    private let historyKey = "history.v1"
    private let defaults = UserDefaults.standard

    private init() { load() }

    // MARK: - Remédios

    var canAddMore: Bool { medications.count < Store.maxMedications }

    func upsert(_ med: Medication) {
        if let i = medications.firstIndex(where: { $0.id == med.id }) {
            medications[i] = med
        } else if canAddMore {
            medications.append(med)
        }
        save()
        Scheduler.shared.rescheduleAll()
    }

    func delete(_ med: Medication) {
        medications.removeAll { $0.id == med.id }
        save()
        Scheduler.shared.rescheduleAll()
    }

    func medication(id: UUID) -> Medication? {
        medications.first { $0.id == id }
    }

    // MARK: - Doses

    func isTaken(_ dose: DoseInstance) -> Bool {
        history.contains { $0.medID == dose.med.id && $0.doseKey == dose.key }
    }

    func isTaken(medID: UUID, doseKey: String) -> Bool {
        history.contains { $0.medID == medID && $0.doseKey == doseKey }
    }

    /// A dose que está "valendo" agora: a mais recente já vencida (até 24h atrás)
    /// ou uma que vence em até 60 minutos, e que ainda não foi marcada.
    func pendingDose(for med: Medication, now: Date = Date()) -> DoseInstance? {
        let start = now.addingTimeInterval(-24 * 3600)
        let end = now.addingTimeInterval(60 * 60)
        return DoseMath.instances(of: med, from: start, to: end)
            .filter { !isTaken($0) }
            .last
    }

    func nextDose(for med: Medication, now: Date = Date()) -> DoseInstance? {
        DoseMath.instances(of: med, from: now, to: now.addingTimeInterval(48 * 3600))
            .first { !isTaken($0) }
    }

    func markTaken(_ dose: DoseInstance, at date: Date = Date()) {
        guard !isTaken(dose) else { return }
        history.insert(DoseRecord(medID: dose.med.id, medName: dose.med.name,
                                  doseKey: dose.key, scheduledAt: dose.scheduledAt,
                                  takenAt: date), at: 0)
        if history.count > 500 { history.removeLast(history.count - 500) }
        save()
        Scheduler.shared.doseTaken(medID: dose.med.id, doseKey: dose.key)
    }

    /// Usado pelos botões "Tomei" das notificações e do alarme.
    func markTaken(medID: UUID, doseKey: String?) {
        guard let med = medication(id: medID) else { return }
        if let doseKey,
           let dose = DoseMath.instances(of: med, from: Date().addingTimeInterval(-48 * 3600),
                                         to: Date().addingTimeInterval(3600))
               .first(where: { $0.key == doseKey }) {
            markTaken(dose)
        } else if let dose = pendingDose(for: med) {
            markTaken(dose)
        }
    }

    func undo(_ record: DoseRecord) {
        history.removeAll { $0.id == record.id }
        save()
        Scheduler.shared.rescheduleAll()
    }

    // MARK: - Persistência

    private func load() {
        let dec = JSONDecoder()
        if let d = defaults.data(forKey: medsKey), let m = try? dec.decode([Medication].self, from: d) {
            medications = m
        }
        if let d = defaults.data(forKey: historyKey), let h = try? dec.decode([DoseRecord].self, from: d) {
            history = h
        }
    }

    private func save() {
        let enc = JSONEncoder()
        if let d = try? enc.encode(medications) { defaults.set(d, forKey: medsKey) }
        if let d = try? enc.encode(history) { defaults.set(d, forKey: historyKey) }
    }
}
