import SwiftUI

struct ContentView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var settings: Settings
    @State private var showSettings = false

    var body: some View {
        NavigationView {
            List {
                ForEach(store.conversations) { c in
                    NavigationLink(
                        destination: ChatView(conversationID: c.id),
                        tag: c.id,
                        selection: $store.selectedID
                    ) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(c.title).lineLimit(1)
                            Text(c.updated, style: .date).font(.caption).foregroundColor(.secondary)
                        }
                    }
                }
                .onDelete { store.delete(at: $0) }
            }
            .navigationTitle("MiniGPT")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button { showSettings = true } label: { Image(systemName: "gearshape") }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { store.newConversation() } label: { Image(systemName: "square.and.pencil") }
                }
            }
        }
        .navigationViewStyle(.stack)
        .sheet(isPresented: $showSettings) {
            SettingsView().environmentObject(settings)
        }
        .onAppear {
            if settings.apiKey.isEmpty { showSettings = true }
        }
    }
}

struct ChatView: View {
    let conversationID: UUID
    @EnvironmentObject var store: Store
    @EnvironmentObject var settings: Settings
    @State private var input = ""

    private var conversation: Conversation? {
        store.conversations.first { $0.id == conversationID }
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(conversation?.messages ?? []) { m in
                            Bubble(message: m).id(m.id)
                        }
                        if let e = store.errorText {
                            Text(e).font(.footnote).foregroundColor(.red).padding(.horizontal)
                        }
                        Color.clear.frame(height: 1).id("bottom")
                    }
                    .padding()
                }
                .onChange(of: conversation?.messages.last?.content) { _ in
                    proxy.scrollTo("bottom", anchor: .bottom)
                }
                .onChange(of: conversation?.messages.count) { _ in
                    proxy.scrollTo("bottom", anchor: .bottom)
                }
            }
            Divider()
            HStack(spacing: 8) {
                TextField("Nhắn tin...", text: $input)
                    .textFieldStyle(.roundedBorder)
                    .submitLabel(.send)
                    .onSubmit(send)
                if store.isStreaming {
                    Button { store.stop() } label: {
                        Image(systemName: "stop.circle.fill").font(.title2)
                    }
                } else {
                    Button(action: send) {
                        Image(systemName: "arrow.up.circle.fill").font(.title2)
                    }
                    .disabled(input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .padding(10)
        }
        .navigationTitle(conversation?.title ?? "Chat")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func send() {
        store.send(input, settings: settings)
        input = ""
    }
}

struct Bubble: View {
    let message: Message
    var isUser: Bool { message.role == "user" }

    var body: some View {
        HStack {
            if isUser { Spacer(minLength: 40) }
            Text(rendered)
                .textSelection(.enabled)
                .padding(.horizontal, 12).padding(.vertical, 8)
                .background(isUser ? Color.accentColor : Color(.secondarySystemBackground))
                .foregroundColor(isUser ? .white : .primary)
                .cornerRadius(16)
            if !isUser { Spacer(minLength: 40) }
        }
    }

    private var rendered: AttributedString {
        let opts = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        if let a = try? AttributedString(markdown: message.content.isEmpty ? "…" : message.content, options: opts) {
            return a
        }
        return AttributedString(message.content)
    }
}

struct SettingsView: View {
    @EnvironmentObject var settings: Settings
    @Environment(\.presentationMode) var presentation

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("API"),
                        footer: Text("Lấy API key tại platform.openai.com. Key được lưu trong Keychain của máy.")) {
                    SecureField("API key (sk-...)", text: $settings.apiKey)
                        .autocapitalization(.none).disableAutocorrection(true)
                    TextField("Base URL", text: $settings.baseURL)
                        .autocapitalization(.none).disableAutocorrection(true)
                    TextField("Model", text: $settings.model)
                        .autocapitalization(.none).disableAutocorrection(true)
                }
                Section(header: Text("Chỉ dẫn hệ thống")) {
                    TextEditor(text: $settings.systemPrompt).frame(minHeight: 100)
                }
            }
            .navigationTitle("Cài đặt")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Xong") { presentation.wrappedValue.dismiss() }
                }
            }
        }
    }
}
