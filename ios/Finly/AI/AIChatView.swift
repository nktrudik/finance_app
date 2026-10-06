import SwiftUI

struct AIChatView: View {
    @EnvironmentObject private var store: TransactionStore
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var viewModel: AIViewModel
    let month: Date
    var isTab = false
    var onMonthChange: ((Date) -> Void)? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var inputFocused: Bool
    @State private var confirmClear = false
    private let prompts = ["Сколько я потратил?", "Крупнейшие категории", "Сравни с прошлым месяцем"]

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 22) {
                        contextCard
                        if viewModel.messages.count == 1 {
                            welcome
                        } else {
                            LazyVStack(spacing: 18) {
                                ForEach(viewModel.messages) { message in MessageBubble(message: message).id(message.id) }
                            }
                        }
                        Color.clear.frame(height: 1).id("chatBottom")
                    }.padding(.vertical, 16).frame(maxWidth: 700).frame(maxWidth: .infinity)
                }.scrollDismissesKeyboard(.interactively)
                    .onChange(of: viewModel.messages) { _, _ in
                        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { proxy.scrollTo("chatBottom", anchor: .bottom) }
                    }
                    .onChange(of: inputFocused) { _, value in
                        if value { proxy.scrollTo("chatBottom", anchor: .bottom) }
                    }
                    .onAppear {
                        if viewModel.messages.count > 1 { proxy.scrollTo("chatBottom", anchor: .bottom) }
                    }
            }
            .background(FinlyAmbientBackground())
            .safeAreaInset(edge: .bottom, spacing: 0) { composer }
            .sensoryFeedback(.selection, trigger: viewModel.messages.count)
            .navigationTitle("Чат с Finly").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    HStack(spacing: 5) {
                        Circle().fill(AppColors.income).frame(width: 6, height: 6)
                        Text("Демо").font(.caption).foregroundStyle(.secondary)
                    }.accessibilityLabel("Локальный демо-помощник")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    if isTab {
                        Menu {
                            Button("Новый разговор", systemImage: "square.and.pencil") { confirmClear = true }
                        } label: { Image(systemName: "ellipsis.circle") }
                            .accessibilityLabel("Действия с чатом")
                    } else {
                        Button("Готово") { dismiss() }
                    }
                }
            }
            .confirmationDialog("Начать новый разговор?", isPresented: $confirmClear, titleVisibility: .visible) {
                Button("Начать заново", role: .destructive) { viewModel.clearConversation() }
            } message: { Text("Текущая переписка будет очищена. Операции сохранятся.") }
        }
    }
    private var contextCard: some View {
        HStack(spacing: 12) {
            if let onMonthChange {
                MonthPicker(month: Binding(get: { month }, set: onMonthChange))
            } else {
                Label(FinanceFormat.month(month), systemImage: "calendar").font(.caption.weight(.semibold))
            }
            Spacer(minLength: 0)
            Label("На устройстве", systemImage: "lock.shield").font(.caption2).foregroundStyle(.secondary)
        }.padding(.horizontal, 20)
    }
    private var welcome: some View {
        VStack(spacing: 22) {
            ZStack {
                Circle().fill(AppColors.blue.opacity(0.055)).frame(width: 116, height: 116)
                Circle().fill(AppColors.blue.opacity(0.07)).frame(width: 92, height: 92)
                Image(systemName: "sparkles").font(.system(size: 30, weight: .medium)).foregroundStyle(.white)
                    .frame(width: 68, height: 68).background(AppColors.hero, in: RoundedRectangle(cornerRadius: 24))
                    .rotationEffect(.degrees(-8))
            }.accessibilityHidden(true)
            VStack(spacing: 10) {
                Text("Поговорим о деньгах").font(.title2.bold()).fontDesign(.rounded)
                Text("Помогу увидеть главное в твоих операциях.\nБез сложных таблиц и лишних слов.")
                    .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center).lineSpacing(3)
            }
            VStack(spacing: 10) {
                promptCard(prompts[0], subtitle: "Доходы, расходы и итог месяца", icon: "chart.pie.fill", color: AppColors.blue)
                promptCard(prompts[1], subtitle: "Узнай, куда уходят деньги", icon: "square.grid.2x2.fill", color: AppColors.purple)
                promptCard(prompts[2], subtitle: "Посмотри, что изменилось", icon: "arrow.up.arrow.down", color: AppColors.cyan)
            }
            Text("Демо-помощник · ответы по твоим операциям")
                .font(.caption2).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }.padding(.horizontal, 24).padding(.vertical, 12)
    }
    private func promptCard(_ title: String, subtitle: String, icon: String, color: Color) -> some View {
        Button { send(title) } label: {
            HStack(spacing: 14) {
                Image(systemName: icon).font(.subheadline).foregroundStyle(color)
                    .frame(width: 38, height: 38).background(color.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(.primary)
                    Text(subtitle).font(.caption).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "arrow.up.right").font(.caption).foregroundStyle(.secondary)
            }.padding(15).background(AppColors.card, in: RoundedRectangle(cornerRadius: 20))
        }.buttonStyle(FinlyPressStyle()).accessibilityIdentifier("prompt-\(title)")
    }
    private var composer: some View {
        VStack(spacing: 0) {
            if viewModel.messages.count > 1 {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(prompts, id: \.self) { question in
                            Button(question) { send(question) }.font(.caption.weight(.medium)).padding(.horizontal, 14).padding(.vertical, 11).frame(minHeight: 44)
                                .background(AppColors.blue.opacity(0.07), in: Capsule())
                        }
                    }.padding(.horizontal, 16).padding(.top, 12)
                }
            }
            HStack(alignment: .bottom, spacing: 10) {
                TextField("Спроси Finly…", text: $viewModel.inputText, axis: .vertical)
                    .lineLimit(1...5).focused($inputFocused).padding(.horizontal, 16).padding(.vertical, 14)
                    .background(AppColors.canvas, in: RoundedRectangle(cornerRadius: 20))
                    .accessibilityIdentifier("assistantInput")
                Button { send() } label: {
                    Image(systemName: "arrow.up").font(.headline).foregroundStyle(.white)
                        .frame(width: 46, height: 46).background(AppColors.gradientMiddle, in: RoundedRectangle(cornerRadius: 17))
                }.disabled(viewModel.inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .opacity(viewModel.inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.45 : 1)
                    .accessibilityLabel("Отправить сообщение")
            }.padding(16)
        }.finlyGlass(radius: 28).padding(.horizontal, 10).padding(.bottom, 6)
    }
    private func send(_ question: String? = nil) {
        viewModel.sendMessage(transactions: store.transactions, month: month, question: question)
    }
}

struct MessageBubble: View {
    let message: AIMessage
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            if message.role == .user { Spacer(minLength: 36) }
            if message.role == .assistant {
                Image(systemName: "sparkles").font(.caption.weight(.bold)).foregroundStyle(.white)
                    .frame(width: 30, height: 30).background(AppColors.hero, in: RoundedRectangle(cornerRadius: 11))
            }
            VStack(alignment: .leading, spacing: 8) {
                if message.role == .assistant { Text("FINLY").font(.system(size: 10, weight: .bold)).tracking(1.4).foregroundStyle(AppColors.blue) }
                Text(message.text).font(.subheadline).lineSpacing(5).textSelection(.enabled)
            }.padding(16).foregroundStyle(message.role == .user ? .white : .primary)
                .background(message.role == .user ? AppColors.gradientMiddle : AppColors.card, in: RoundedRectangle(cornerRadius: 22))
            if message.role == .assistant { Spacer(minLength: 16) }
        }.padding(.horizontal, 16)
    }
}
