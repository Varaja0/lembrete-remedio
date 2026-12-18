import SwiftUI

struct ContentView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var scheduler: Scheduler
    @State private var editing: Medication?
    @State private var showingNew = false
    @State private var now = Date()

    private let timer = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            List {
                if !scheduler.notificationsAuthorized || !scheduler.alarmAuthorized {
                    Section {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Permissões necessárias").font(.headline)
                            Text("Para o app te encher o saco direitinho, ele precisa de permissão para alarmes e notificações.")
                                .font(.subheadline).foregroundStyle(.secondary)
                            Button("Permitir") { Task { await scheduler.requestPermissions() } }
                                .buttonStyle(.borderedProminent)
                        }
                        .padding(.vertical, 4)
                    }
                }

                if let expiry = ProvisioningInfo.expirationDate {
                    let days = Calendar.current.dateComponents([.day], from: now, to: expiry).day ?? 0
                    Section {
                        Label {
                            Text(days <= 1 ? "Assinatura vence \(expiry.formatted(.relative(presentation: .named))). Atualize no SideStore!"
                                           : "Assinatura válida até \(expiry.formatted(date: .abbreviated, time: .shortened))")
                        } icon: {
                            Image(systemName: days <= 1 ? "exclamationmark.triangle.fill" : "checkmark.seal")
                                .foregroundStyle(days <= 1 ? .orange : .green)
                        }
                        .font(.footnote)
                    }
                }

                if store.medications.isEmpty {
                    Section {
                        ContentUnavailableView("Nenhum remédio",
                                               systemImage: "pills",
                                               description: Text("Toque em + para cadastrar o seu primeiro remédio."))
                    }
                }

                ForEach(store.medications) { med in
                    Section {
                        MedicationRow(med: med, now: now)
                            .contentShape(Rectangle())
                            .onTapGesture { editing = med }
                            .swipeActions {
                                Button(role: .destructive) { store.delete(med) } label: {
                                    Label("Remover", systemImage: "trash")
                                }
                            }
                    }
                }

                if !store.history.isEmpty {
                    Section {
                        NavigationLink("Histórico") { HistoryView() }
                    }
                }

                Section {
                    LabeledContent("Alarmes", value: scheduler.alarmStatusText)
                    LabeledContent("Notificações", value: scheduler.notificationStatusText)
                    LabeledContent("Alarmes agendados", value: "\(scheduler.scheduledAlarmCount)")
                    if let err = scheduler.lastAlarmError {
                        Text(err).font(.caption).foregroundStyle(.red).textSelection(.enabled)
                    }
                    if let at = scheduler.testAlarmScheduledAt, at > now.addingTimeInterval(-120) {
                        Text("Alarme de teste marcado para \(at.formatted(date: .omitted, time: .standard)). Bloqueie a tela e espere.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Button("Testar alarme em 1 minuto") {
                        Task { await scheduler.scheduleTestAlarm() }
                    }
                    Button("Abrir Ajustes do app") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                } header: {
                    Text("Diagnóstico")
                } footer: {
                    Text("Com o iPhone bloqueado, o alarme aparece em tela cheia. Com o iPhone desbloqueado e em uso, ele aparece no topo da tela.")
                }
            }
            .navigationTitle("Remédios")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingNew = true } label: { Image(systemName: "plus") }
                        .disabled(!store.canAddMore)
                }
            }
            .sheet(isPresented: $showingNew) {
                EditMedicationView(med: Medication(name: "", doses: [DoseTime(hour: 9, minute: 0)]), isNew: true)
            }
            .sheet(item: $editing) { med in
                EditMedicationView(med: med, isNew: false)
            }
            .onReceive(timer) { now = $0 }
            .task {
                await scheduler.refreshAuthorizationState()
                if !scheduler.notificationsAuthorized || !scheduler.alarmAuthorized {
                    await scheduler.requestPermissions()
                }
            }
        }
    }
}

struct MedicationRow: View {
    @EnvironmentObject var store: Store
    let med: Medication
    let now: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "pills.fill").foregroundStyle(.green)
                Text(med.name).font(.title3.bold())
                Spacer()
                Text(med.doses.map(\.label).joined(separator: " · "))
                    .font(.subheadline).foregroundStyle(.secondary)
            }

            if let pending = store.pendingDose(for: med, now: now) {
                let late = pending.scheduledAt <= now
                Text(late ? "Dose das \(pending.scheduledAt.formatted(date: .omitted, time: .shortened)) pendente"
                          : "Próxima dose às \(pending.scheduledAt.formatted(date: .omitted, time: .shortened))")
                    .font(.subheadline)
                    .foregroundStyle(late ? .red : .secondary)
                Button {
                    store.markTaken(pending)
                } label: {
                    Label("Tomei", systemImage: "checkmark.circle.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .tint(late ? .red : .green)
            } else if let next = store.nextDose(for: med, now: now) {
                Label("Tudo certo. Próxima dose \(next.scheduledAt.formatted(.relative(presentation: .named)))",
                      systemImage: "checkmark.seal.fill")
                    .font(.subheadline)
                    .foregroundStyle(.green)
            }
        }
        .padding(.vertical, 4)
    }
}

struct EditMedicationView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State var med: Medication
    let isNew: Bool

    var body: some View {
        NavigationStack {
            Form {
                Section("Remédio") {
                    TextField("Nome", text: $med.name)
                }

                Section("Horários") {
                    ForEach($med.doses) { $dose in
                        DatePicker("Dose", selection: Binding(
                            get: { DoseMath.date(on: Date(), hour: dose.hour, minute: dose.minute) ?? Date() },
                            set: {
                                let c = Calendar.current.dateComponents([.hour, .minute], from: $0)
                                dose.hour = c.hour ?? 9
                                dose.minute = c.minute ?? 0
                            }
                        ), displayedComponents: .hourAndMinute)
                    }
                    .onDelete { med.doses.remove(atOffsets: $0) }

                    if med.doses.count < 6 {
                        Button("Adicionar horário") {
                            med.doses.append(DoseTime(hour: 21, minute: 0))
                        }
                    }
                }

                Section {
                    Toggle("Tocar alarme na hora", isOn: $med.alarmEnabled)
                    Stepper("Insistir a cada \(med.nagIntervalMinutes) min",
                            value: $med.nagIntervalMinutes, in: 1...60)
                    Stepper("Até \(med.nagCount) avisos", value: $med.nagCount, in: 1...20)
                } header: {
                    Text("Insistência")
                } footer: {
                    Text("Se você não marcar \"Tomei\", o app manda um aviso a cada \(med.nagIntervalMinutes) minutos, até \(med.nagCount) vezes (por \(med.nagIntervalMinutes * med.nagCount) minutos).")
                }

                if !isNew {
                    Section {
                        Button("Remover remédio", role: .destructive) {
                            store.delete(med)
                            dismiss()
                        }
                    }
                }
            }
            .navigationTitle(isNew ? "Novo remédio" : med.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salvar") {
                        med.name = med.name.trimmingCharacters(in: .whitespaces)
                        med.doses.sort { ($0.hour, $0.minute) < ($1.hour, $1.minute) }
                        store.upsert(med)
                        dismiss()
                    }
                    .disabled(med.name.trimmingCharacters(in: .whitespaces).isEmpty || med.doses.isEmpty)
                }
            }
        }
    }
}

struct HistoryView: View {
    @EnvironmentObject var store: Store

    var body: some View {
        List {
            ForEach(store.history) { record in
                VStack(alignment: .leading, spacing: 2) {
                    Text(record.medName).font(.headline)
                    Text("Dose das \(record.scheduledAt.formatted(date: .abbreviated, time: .shortened))")
                        .font(.subheadline)
                    Text("Tomado às \(record.takenAt.formatted(date: .omitted, time: .shortened))")
                        .font(.caption).foregroundStyle(.secondary)
                }
                .swipeActions {
                    Button("Desfazer", role: .destructive) { store.undo(record) }
                }
            }
        }
        .navigationTitle("Histórico")
    }
}
