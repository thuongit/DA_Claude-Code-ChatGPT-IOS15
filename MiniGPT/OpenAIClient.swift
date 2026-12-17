import Foundation

struct APIError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

enum OpenAIClient {
    /// Gọi /chat/completions với stream=true, trả về từng đoạn text.
    static func stream(messages: [Message], settings: Settings) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    let base = settings.baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/ "))
                    guard let url = URL(string: base + "/chat/completions") else {
                        throw APIError(message: "Base URL không hợp lệ")
                    }
                    guard !settings.apiKey.isEmpty else {
                        throw APIError(message: "Chưa nhập API key. Vào Cài đặt để nhập.")
                    }

                    var msgs: [[String: String]] = []
                    if !settings.systemPrompt.isEmpty {
                        msgs.append(["role": "system", "content": settings.systemPrompt])
                    }
                    msgs += messages.map { ["role": $0.role, "content": $0.content] }

                    var req = URLRequest(url: url)
                    req.httpMethod = "POST"
                    req.timeoutInterval = 120
                    req.setValue("Bearer \(settings.apiKey)", forHTTPHeaderField: "Authorization")
                    req.setValue("application/json", forHTTPHeaderField: "Content-Type")
                    req.httpBody = try JSONSerialization.data(withJSONObject: [
                        "model": settings.model, "stream": true, "messages": msgs
                    ])

                    let (bytes, resp) = try await URLSession.shared.bytes(for: req)
                    if let http = resp as? HTTPURLResponse, http.statusCode != 200 {
                        var body = ""
                        for try await line in bytes.lines { body += line }
                        var msg = "Lỗi HTTP \(http.statusCode)"
                        if let d = body.data(using: .utf8),
                           let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
                           let e = j["error"] as? [String: Any], let m = e["message"] as? String {
                            msg += ": \(m)"
                        }
                        throw APIError(message: msg)
                    }

                    for try await line in bytes.lines {
                        guard line.hasPrefix("data:") else { continue }
                        let payload = line.dropFirst(5).trimmingCharacters(in: .whitespaces)
                        if payload == "[DONE]" { break }
                        guard let d = payload.data(using: .utf8),
                              let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
                              let choices = j["choices"] as? [[String: Any]],
                              let delta = choices.first?["delta"] as? [String: Any],
                              let text = delta["content"] as? String else { continue }
                        continuation.yield(text)
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}
