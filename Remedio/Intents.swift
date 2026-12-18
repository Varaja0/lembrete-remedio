import AppIntents
import AlarmKit
import Foundation

/// Botão "Tomei" do alarme: marca a dose e cancela as notificações insistentes.
struct MarkTakenIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Marcar remédio como tomado"
    static var openAppWhenRun: Bool = false

    @Parameter(title: "ID do remédio")
    var medID: String

    init() { self.medID = "" }

    init(medID: String) { self.medID = medID }

    func perform() async throws -> some IntentResult {
        if let id = UUID(uuidString: medID) {
            await MainActor.run {
                Store.shared.markTaken(medID: id, doseKey: nil)
            }
        }
        return .result()
    }
}
