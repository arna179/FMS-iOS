import SwiftUI
import SwiftData

private let accent = Color(red: 0.08, green: 0.38, blue: 0.33)
private let canvas = Color(red: 0.94, green: 0.97, blue: 0.95)
private let ink = Color(red: 0.08, green: 0.18, blue: 0.16)
private let secondaryInk = Color(red: 0.29, green: 0.38, blue: 0.35)

struct RequestListView: View {
    @Query(sort: \SavedRepairRequest.number, order: .reverse) private var savedRequests: [SavedRepairRequest]
    @State private var showsNewRequest = false
    @State private var requestNumber = ""
    @State private var savedNumber: Int?

    private var filteredRequests: [RepairRequest] {
        let number = requestNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        return number.isEmpty ? requests : requests.filter { String($0.id).contains(number) }
    }

    private var requests: [RepairRequest] {
        savedRequests.map(\.displayRequest) + RepairRequest.samples
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    ScreenHeading(title: "Мои заявки", subtitle: "ЖК «Арман» · квартира 42")
                    Button {
                        showsNewRequest = true
                    } label: {
                        Label("Новая заявка", systemImage: "plus")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.borderedProminent)
                    if let savedNumber {
                        Label("Заявка №\(savedNumber) сохранена", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(accent)
                    }
                    TextField("Поиск по номеру заявки", text: $requestNumber)
                        .textFieldStyle(.roundedBorder)
#if os(iOS)
                        .keyboardType(.numberPad)
#endif
                    if filteredRequests.isEmpty {
                        Text("Заявки с таким номером не найдены")
                            .foregroundStyle(secondaryInk)
                    }
                    ForEach(filteredRequests) { request in
                        NavigationLink {
                            RequestDetailView(request: request)
                        } label: {
                            HStack(alignment: .center, spacing: 12) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("№\(request.id) · \(request.receivedAt)")
                                        .font(.caption).foregroundStyle(secondaryInk)
                                    Text(request.title)
                                        .font(.headline).foregroundStyle(ink)
                                        .fixedSize(horizontal: false, vertical: true)
                                    StatusLabel(text: request.status.rawValue)
                                    if request.id > (RepairRequest.samples.map(\.id).max() ?? 0) {
                                        Text("Создана вами").font(.caption).foregroundStyle(secondaryInk)
                                    }
                                }
                                Spacer(minLength: 6)
                                Image(systemName: "chevron.right")
                                    .font(.footnote.weight(.semibold)).foregroundStyle(accent)
                                    .accessibilityHidden(true)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(14)
                            .background(.white, in: RoundedRectangle(cornerRadius: 15))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(20)
            }
            .background(canvas)
#if FMS_CAPTURE && os(macOS)
            .captureWindow(as: "list")
#endif
#if os(macOS)
            .navigationTitle("FMS")
#else
            .toolbar(.hidden, for: .navigationBar)
#endif
        }
        .sheet(isPresented: $showsNewRequest) {
            NewRequestView(nextNumber: (requests.map(\.id).max() ?? 0) + 1) { number in
                requestNumber = ""
                savedNumber = number
            }
                .tint(accent)
        }
        .tint(accent)
        .preferredColorScheme(.light)
    }
}

private struct NewRequestView: View {
    let nextNumber: Int
    let onSave: (Int) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var category: RequestCategory?
    @State private var place: RequestPlace?
    @State private var details = ""
    @State private var showsSaveError = false

    private var trimmedDetails: String {
        details.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            Form {
                Picker("Категория", selection: $category) {
                    Text("Выберите категорию").tag(nil as RequestCategory?)
                    ForEach(RequestCategory.allCases) { option in
                        Text(option.rawValue).tag(Optional(option))
                    }
                }
                Picker("Где возникла проблема?", selection: $place) {
                    Text("Выберите место").tag(nil as RequestPlace?)
                    ForEach(RequestPlace.allCases) { option in
                        Text(option.rawValue).tag(Optional(option))
                    }
                }
                Section("Что случилось?") {
                    TextField("Опиши проблему", text: $details, axis: .vertical)
                        .lineLimit(4...8)
                }
                Button("Сохранить заявку", action: save)
                    .frame(minHeight: 44)
                    .disabled(category == nil || place == nil || trimmedDetails.isEmpty)
                Text("Для сохранения выберите категорию и место, затем опишите проблему.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .navigationTitle("Новая заявка")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { dismiss() }
                }
            }
            .alert("Заявку не удалось сохранить", isPresented: $showsSaveError) {
                Button("ОК", role: .cancel) {}
            } message: {
                Text("Описание осталось в форме. Попробуй ещё раз.")
            }
        }
#if os(macOS)
        .frame(minWidth: 370, minHeight: 400)
#endif
    }

    private func save() {
        guard let category, let place, !trimmedDetails.isEmpty else { return }
        let request = SavedRepairRequest(number: nextNumber, category: category, details: trimmedDetails, place: place)
        modelContext.insert(request)
        do {
            try modelContext.save()
            onSave(nextNumber)
            dismiss()
        } catch {
            modelContext.rollback()
            showsSaveError = true
        }
    }
}

struct RequestDetailView: View {
    let request: RepairRequest
    @State private var showsHistory = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                ScreenHeading(title: "Заявка №\(request.id)", subtitle: request.location)
                StatusLabel(text: request.status.rawValue)
                DetailCard(title: request.title, text: request.description)
                DetailCard(title: "Следующий шаг", text: request.nextStep)
                Button {
                    showsHistory.toggle()
                } label: {
                    HStack {
                        Text(showsHistory ? "Скрыть историю" : "Показать историю")
                        Spacer()
                        Image(systemName: showsHistory ? "chevron.up" : "chevron.down")
                            .accessibilityHidden(true)
                    }
                    .font(.headline)
                    .padding(14)
                    .foregroundStyle(.white)
                    .background(accent, in: RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                if showsHistory {
                    DetailCard(title: "История", text: "\(request.receivedAt) · Заявка зарегистрирована")
                }
            }
            .padding(20)
        }
        .background(canvas)
#if FMS_CAPTURE && os(macOS)
        .captureWindow(as: showsHistory ? "detail_after_\(request.id)" : "detail_before_\(request.id)")
#endif
#if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
#endif
    }
}

private struct ScreenHeading: View {
    let title: String
    let subtitle: String
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("FMS · ЖИТЕЛЬ").font(.caption.weight(.bold)).foregroundStyle(accent)
            Text(title).font(.largeTitle.bold()).foregroundStyle(ink)
            Text(subtitle).font(.subheadline).foregroundStyle(secondaryInk)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, 4)
    }
}

private struct StatusLabel: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(accent)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(accent.opacity(0.10), in: Capsule())
    }
}

private struct DetailCard: View {
    let title: String
    let text: String
    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title).font(.headline).foregroundStyle(ink)
            Text(text).font(.body).foregroundStyle(secondaryInk)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(15)
        .background(.white, in: RoundedRectangle(cornerRadius: 15))
    }
}

struct RequestListView_Previews: PreviewProvider {
    static var previews: some View {
        RequestListView()
            .modelContainer(for: SavedRepairRequest.self, inMemory: true)
    }
}
