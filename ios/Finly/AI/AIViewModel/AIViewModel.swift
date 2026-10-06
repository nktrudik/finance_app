import Foundation
import Combine

@MainActor
final class AIViewModel: ObservableObject {
    @Published private(set) var messages: [AIMessage] = [
        AIMessage(role: .assistant, text: "Привет, я Finly. Помогу разобраться в твоих расходах. Выбери вопрос или напиши свой — я посчитаю ответ по операциям в приложении.")
    ]
    @Published var inputText = ""
    private let service: AssistantService
    init(service: AssistantService = DemoAssistantService()) { self.service = service }
    func clearConversation() {
        messages = [AIMessage(role: .assistant, text: "Начнём заново. Спроси о расходах, категориях или сравнении месяцев — я посчитаю по твоим операциям.")]
        inputText = ""
    }
    func sendMessage(transactions: [Transaction], month: Date, question: String? = nil) {
        let trimmed = (question ?? inputText).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        messages.append(AIMessage(role: .user, text: trimmed))
        inputText = ""
        messages.append(AIMessage(role: .assistant, text: service.reply(to: trimmed, transactions: transactions, month: month)))
    }
}
