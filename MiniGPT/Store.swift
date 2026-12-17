import Foundation
import SwiftUI

@MainActor
final class Store: ObservableObject {
    @Published var conversations: [Conversation] = []
    @Published var selectedID: UUID?
    @Published var isStreaming = false
    @Published var errorText: String?

    private var streamTask: Task<Void, Never>?
    private let fileURL: URL = {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("conversations.json")
    }()

    init() { load() }

    func load() {
        guard let d = try? Data(contentsOf: fileURL),
              let c = try? JSONDecoder().decode([Conversation].self, from: d) else { return }
        conversations = c
    }

    func save() {
        if let d = try? JSONEncoder().encode(conversations) { try? d.write(to: fileURL, options: .atomic) }
    }

    func newConversation() {
        let c = Conversation()
        conversations.insert(c, at: 0)
        selectedID = c.id
        save()
    }

    func delete(at offsets: IndexSet) {
        conversations.remove(atOffsets: offsets)
        save()
    }

    func stop() { streamTask?.cancel() }

    func send(_ text: String, settings: Settings) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !isStreaming else { return }
        if selectedID == nil { newConversation() }
        guard let id = selectedID, let idx = conversations.firstIndex(where: { $0.id == id }) else { return }

        errorText = nil
        conversations[idx].messages.append(Message(role: "user", content: trimmed))
        if conversations[idx].messages.count == 1 {
            conversations[idx].title = String(trimmed.prefix(40))
        }
        conversations[idx].messages.append(Message(role: "assistant", content: ""))
        let history = Array(conversations[idx].messages.dropLast())
        isStreaming = true

        streamTask = Task {
            do {
                for try await chunk in OpenAIClient.stream(messages: history, settings: settings) {
                    appendToLast(id: id, chunk)
                }
            } catch is CancellationError {
            } catch {
                if !Task.isCancelled { errorText = error.localizedDescription }
            }
            // Xoá tin nhắn trợ lý nếu rỗng (lỗi)
            if let i = conversations.firstIndex(where: { $0.id == id }),
               conversations[i].messages.last?.content.isEmpty == true {
                conversations[i].messages.removeLast()
            }
            if let i = conversations.firstIndex(where: { $0.id == id }) {
                conversations[i].updated = Date()
            }
            isStreaming = false
            save()
        }
    }

    private func appendToLast(id: UUID, _ chunk: String) {
        guard let i = conversations.firstIndex(where: { $0.id == id }),
              !conversations[i].messages.isEmpty else { return }
        conversations[i].messages[conversations[i].messages.count - 1].content += chunk
    }
}
