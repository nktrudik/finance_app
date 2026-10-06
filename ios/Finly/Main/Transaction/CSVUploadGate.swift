import SwiftUI
import UniformTypeIdentifiers

struct CSVUploadGate: View {
    @EnvironmentObject private var store: TransactionStore
    @Environment(\.dismiss) private var dismiss
    let onSuccess: () -> Void
    @State private var showPicker = false
    @State private var preview: CSVPreview?
    @State private var filename = ""
    @State private var resultText: String?
    @State private var isReading = false
    @State private var errorText: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 16) {
                        Label("ИМПОРТ ОПЕРАЦИЙ", systemImage: "square.and.arrow.down").font(.caption.weight(.semibold)).tracking(1)
                        Text("Твоя история.\nВ одном месте.").font(.largeTitle.bold()).fontDesign(.rounded)
                        Text("Выбери CSV — Finly проверит данные до сохранения и пропустит повторы.").font(.subheadline).foregroundStyle(.white.opacity(0.8)).lineSpacing(3)
                    }.padding(24).frame(maxWidth: .infinity, alignment: .leading).foregroundStyle(.white).background(FinlyHeroSurface(color: AppColors.gradientTop))
                    HStack(alignment: .top, spacing: 12) {
                        step("1", "Выбери файл")
                        step("2", "Проверь данные")
                        step("3", "Сохрани")
                    }.padding(.vertical, 2)
                    FinlyCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Как подготовить файл").font(.headline)
                            DisclosureGroup("Формат и пример строки") {
                                VStack(alignment: .leading, spacing: 10) {
                                    Text("date,description,amount,category").font(.system(.caption, design: .monospaced)).textSelection(.enabled)
                                    Text("2026-10-05,Кофе,-350,Кафе").font(.system(.caption, design: .monospaced)).textSelection(.enabled)
                                    Text("UTF-8 · запятая или ;\nДата: yyyy-MM-dd или dd.MM.yyyy\nРасход — отрицательная сумма, доход — положительная. Категория необязательна.")
                                        .font(.footnote).foregroundStyle(.secondary)
                                }.padding(.top, 10)
                            }
                            if let url = Bundle.main.url(forResource: "sample-transactions", withExtension: "csv") {
                                ShareLink(item: url) { Label("Сохранить пример CSV", systemImage: "square.and.arrow.up") }.font(.subheadline)
                            }
                        }
                    }
                    PrimaryButton(title: isReading ? "Читаем файл…" : "Выбрать CSV", icon: "doc", action: { showPicker = true })
                        .disabled(isReading)
                    if let errorText { Text(errorText).foregroundStyle(.red).font(.subheadline) }
                    if let preview {
                        FinlyCard {
                            VStack(alignment: .leading, spacing: 14) {
                                Label(filename, systemImage: "doc.text").font(.headline)
                                Text("Найдено операций: \(preview.transactions.count)")
                                if !preview.errors.isEmpty {
                                    Text("Импорт заблокирован. Исправь файл и выбери его заново.").foregroundStyle(.red).font(.subheadline)
                                    ForEach(Array(preview.errors.prefix(30).enumerated()), id: \.offset) { _, error in Text(error).font(.caption).foregroundStyle(.secondary) }
                                    if preview.errors.count > 30 { Text("И ещё ошибок: \(preview.errors.count - 30)").font(.caption) }
                                } else {
                                    ForEach(Array(preview.transactions.prefix(3))) { TransactionRow(transaction: $0) }
                                }
                            }
                        }
                        if preview.canImport && resultText == nil {
                            PrimaryButton(title: "Импортировать", icon: "checkmark") {
                                if let result = store.importTransactions(preview.transactions) {
                                    resultText = "Добавлено: \(result.added). Пропущено повторов: \(result.skipped)."
                                    onSuccess()
                                } else { errorText = store.errorMessage }
                            }
                        }
                    }
                    if let resultText { Label(resultText, systemImage: "checkmark.circle.fill").foregroundStyle(AppColors.income).font(.headline) }
                }.padding(24).frame(maxWidth: 600).frame(maxWidth: .infinity)
            }.background(FinlyAmbientBackground()).navigationTitle("Импорт CSV").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Готово") { dismiss() } } }
                .fileImporter(isPresented: $showPicker, allowedContentTypes: [.commaSeparatedText, .plainText], allowsMultipleSelection: false) { result in
                    switch result {
                    case .success(let urls):
                        guard let url = urls.first else { return }
                        isReading = true; errorText = nil; resultText = nil; preview = nil; filename = url.lastPathComponent
                        Task {
                            // File access stays within the security-scoped lifetime managed by the service.
                            do { preview = try await Task.detached { try CSVUploadService.preview(fileURL: url) }.value }
                            catch { errorText = "Не удалось прочитать файл: \(error.localizedDescription)" }
                            isReading = false
                        }
                    case .failure(let error):
                        if (error as NSError).code != NSUserCancelledError { errorText = "Не удалось выбрать файл." }
                    }
                }
        }
    }
    private func step(_ number: String, _ title: String) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(number).font(.caption.weight(.bold)).foregroundStyle(AppColors.blue).frame(width: 28, height: 28)
                .background(AppColors.blue.opacity(0.08), in: Circle())
            Text(title).font(.caption).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}
