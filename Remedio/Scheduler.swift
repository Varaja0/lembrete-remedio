import Foundation
import UserNotifications
import AlarmKit
import SwiftUI

struct MedAlarmMetadata: AlarmMetadata {
    var medID: String
}

@MainActor
final class Scheduler: ObservableObject {
    static let shared = Scheduler()

    static let doseCategory = "DOSE"
    static let takenAction = "TAKEN"
    /// O iOS só guarda 64 notificações agendadas por app.
    private let notificationBudget = 62

    @Published var alarmAuthorized = false
    @Published var notificationsAuthorized = false

    // Diagnóstico (aparece na tela principal)
    @Published var alarmStatusText = "?"
    @Published var notificationStatusText = "?"
    @Published var scheduledAlarmCount = 0
    @Published var lastAlarmError: String?
    @Published var testAlarmScheduledAt: Date?
    private var testAlarmID: UUID?

    private let center = UNUserNotificationCenter.current()

    private init() {}

    // MARK: - Permissões

    func registerCategories() {
        let taken = UNNotificationAction(identifier: Scheduler.takenAction, title: "✅ Tomei", options: [])
        let category = UNNotificationCategory(identifier: Scheduler.doseCategory, actions: [taken],
                                              intentIdentifiers: [], options: [])
        center.setNotificationCategories([category])
    }

    func requestPermissions() async {
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        notificationsAuthorized = granted

        do {
            let state = try await AlarmManager.shared.requestAuthorization()
            alarmAuthorized = (state == .authorized)
        } catch {
            alarmAuthorized = false
            lastAlarmError = "Pedido de permissão falhou: \(error)"
        }
        await refreshAuthorizationState()
        rescheduleAll()
    }

    func refreshAuthorizationState() async {
        let settings = await center.notificationSettings()
        notificationsAuthorized = settings.authorizationStatus == .authorized
        switch settings.authorizationStatus {
        case .authorized: notificationStatusText = "permitidas"
        case .denied: notificationStatusText = "negadas"
        case .notDetermined: notificationStatusText = "ainda não pedidas"
        default: notificationStatusText = "limitadas"
        }

        let state = AlarmManager.shared.authorizationState
        alarmAuthorized = state == .authorized
        switch state {
        case .authorized: alarmStatusText = "permitidos"
        case .denied: alarmStatusText = "negados"
        case .notDetermined: alarmStatusText = "ainda não pedidos"
        @unknown default: alarmStatusText = "desconhecido"
        }
        scheduledAlarmCount = (try? AlarmManager.shared.alarms.count) ?? 0
    }

    /// Agenda um alarme avulso daqui a 1 minuto, para testar se o AlarmKit funciona.
    func scheduleTestAlarm() async {
        let manager = AlarmManager.shared
        if manager.authorizationState == .notDetermined {
            _ = try? await manager.requestAuthorization()
        }
        guard manager.authorizationState == .authorized else {
            lastAlarmError = "Teste não agendado: alarmes sem permissão."
            await refreshAuthorizationState()
            return
        }
        if let old = testAlarmID { try? manager.cancel(id: old) }

        let fireAt = Date().addingTimeInterval(60)
        let alert = AlarmPresentation.Alert(
            title: "💊 Teste do Remedio",
            stopButton: AlarmButton(text: "Parar", textColor: .white, systemImageName: "stop.circle")
        )
        let attributes = AlarmAttributes<MedAlarmMetadata>(
            presentation: AlarmPresentation(alert: alert),
            metadata: MedAlarmMetadata(medID: "teste"),
            tintColor: .green
        )
        let config = AlarmManager.AlarmConfiguration<MedAlarmMetadata>(
            countdownDuration: nil,
            schedule: .fixed(fireAt),
            attributes: attributes,
            stopIntent: nil,
            secondaryIntent: nil,
            sound: .default
        )
        let id = UUID()
        do {
            _ = try await manager.schedule(id: id, configuration: config)
            testAlarmID = id
            testAlarmScheduledAt = fireAt
            lastAlarmError = nil
        } catch {
            lastAlarmError = "Teste falhou: \(error)"
        }
        await refreshAuthorizationState()
    }

    // MARK: - Agendamento

    func rescheduleAll() {
        Task {
            await rescheduleAlarms()
            await rescheduleNotifications()
        }
    }

    func doseTaken(medID: UUID, doseKey: String) {
        let prefix = "nag|\(medID.uuidString)|\(doseKey)|"
        Task {
            let delivered = await center.deliveredNotifications()
            let ids = delivered.map(\.request.identifier).filter { $0.hasPrefix(prefix) }
            center.removeDeliveredNotifications(withIdentifiers: ids)
            await rescheduleNotifications()
            await updateBadge()
        }
    }

    /// Um alarme de verdade (tela cheia, toca até parar) para cada horário de cada remédio.
    private func rescheduleAlarms() async {
        let manager = AlarmManager.shared
        if let existing = try? manager.alarms {
            for alarm in existing where alarm.id != testAlarmID { try? manager.cancel(id: alarm.id) }
        }
        guard manager.authorizationState == .authorized else {
            if !Store.shared.medications.isEmpty {
                lastAlarmError = "Alarmes não agendados: sem permissão."
            }
            scheduledAlarmCount = 0
            return
        }
        var failure: String?

        let everyDay: [Locale.Weekday] = [.sunday, .monday, .tuesday, .wednesday, .thursday, .friday, .saturday]

        for med in Store.shared.medications where med.alarmEnabled {
            for dose in med.doses {
                let alert = AlarmPresentation.Alert(
                    title: LocalizedStringResource("💊 \(med.name)"),
                    stopButton: AlarmButton(text: "Parar", textColor: .white, systemImageName: "stop.circle"),
                    secondaryButton: AlarmButton(text: "Tomei", textColor: .white, systemImageName: "checkmark.circle"),
                    secondaryButtonBehavior: .custom
                )
                let attributes = AlarmAttributes<MedAlarmMetadata>(
                    presentation: AlarmPresentation(alert: alert),
                    metadata: MedAlarmMetadata(medID: med.id.uuidString),
                    tintColor: .green
                )
                let schedule = Alarm.Schedule.relative(.init(
                    time: .init(hour: dose.hour, minute: dose.minute),
                    repeats: .weekly(everyDay)
                ))
                let config = AlarmManager.AlarmConfiguration<MedAlarmMetadata>(
                    countdownDuration: nil,
                    schedule: schedule,
                    attributes: attributes,
                    stopIntent: nil,
                    secondaryIntent: MarkTakenIntent(medID: med.id.uuidString),
                    sound: .default
                )
                do {
                    _ = try await manager.schedule(id: UUID(), configuration: config)
                } catch {
                    failure = "Falha ao agendar \(med.name) \(dose.label): \(error)"
                }
            }
        }
        lastAlarmError = failure
        scheduledAlarmCount = (try? manager.alarms.count) ?? 0
    }

    /// Notificações insistentes: depois do alarme, uma a cada X minutos até marcar "Tomei".
    private func rescheduleNotifications() async {
        center.removeAllPendingNotificationRequests()

        let store = Store.shared
        let now = Date()
        let useAlarm = AlarmManager.shared.authorizationState == .authorized
        var requests: [(Date, UNNotificationRequest)] = []

        for med in store.medications {
            let doses = DoseMath.instances(of: med, from: now.addingTimeInterval(-24 * 3600),
                                           to: now.addingTimeInterval(14 * 24 * 3600))
            for dose in doses where !store.isTaken(dose) {
                // Sem alarme, a primeira notificação sai na hora exata.
                let firstStep = (med.alarmEnabled && useAlarm) ? 1 : 0
                guard med.nagCount >= firstStep else { continue }
                for step in firstStep...med.nagCount {
                    let fire = dose.scheduledAt.addingTimeInterval(TimeInterval(step * med.nagIntervalMinutes * 60))
                    guard fire > now else { continue }

                    let content = UNMutableNotificationContent()
                    content.title = step == 0 ? "💊 Hora do remédio" : "💊 Você ainda não tomou"
                    content.body = "\(med.name) das \(DoseTime(hour: Calendar.current.component(.hour, from: dose.scheduledAt), minute: Calendar.current.component(.minute, from: dose.scheduledAt)).label). Toque e segure para marcar \"Tomei\"."
                    content.sound = .default
                    content.categoryIdentifier = Scheduler.doseCategory
                    content.interruptionLevel = .active
                    content.userInfo = ["medID": med.id.uuidString, "doseKey": dose.key]
                    content.threadIdentifier = med.id.uuidString

                    let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: fire)
                    let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
                    let id = "nag|\(med.id.uuidString)|\(dose.key)|\(step)"
                    requests.append((fire, UNNotificationRequest(identifier: id, content: content, trigger: trigger)))
                }
            }
        }

        requests.sort { $0.0 < $1.0 }
        for (_, req) in requests.prefix(notificationBudget) {
            try? await center.add(req)
        }

        await scheduleExpiryWarnings()
    }

    /// Avisa antes da assinatura do SideStore expirar.
    private func scheduleExpiryWarnings() async {
        guard let expiry = ProvisioningInfo.expirationDate else { return }
        let offsets: [(TimeInterval, String)] = [
            (24 * 3600, "A assinatura do app vence amanhã. Abra o SideStore e toque em Atualizar."),
            (2 * 3600, "A assinatura do app vence em 2 horas! Abra o SideStore e atualize agora.")
        ]
        for (i, (offset, text)) in offsets.enumerated() {
            let fire = expiry.addingTimeInterval(-offset)
            guard fire > Date() else { continue }
            let content = UNMutableNotificationContent()
            content.title = "⚠️ Renove o app do remédio"
            content.body = text
            content.sound = .default
            let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: "expiry|\(i)", content: content, trigger: trigger))
        }
    }

    func updateBadge() async {
        let store = Store.shared
        let count = store.medications.compactMap { med -> DoseInstance? in
            guard let d = store.pendingDose(for: med), d.scheduledAt <= Date() else { return nil }
            return d
        }.count
        try? await center.setBadgeCount(count)
    }
}
