import Foundation
import Security

enum Keychain {
    static func set(_ value: String, for key: String) {
        let data = Data(value.utf8)
        let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                kSecAttrAccount as String: key]
        SecItemDelete(q as CFDictionary)
        guard !value.isEmpty else { return }
        var add = q
        add[kSecValueData as String] = data
        SecItemAdd(add as CFDictionary, nil)
    }
    static func get(_ key: String) -> String {
        let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                kSecAttrAccount as String: key,
                                kSecReturnData as String: true,
                                kSecMatchLimit as String: kSecMatchLimitOne]
        var out: AnyObject?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess,
              let d = out as? Data, let s = String(data: d, encoding: .utf8) else { return "" }
        return s
    }
}

final class Settings: ObservableObject {
    @Published var apiKey: String { didSet { Keychain.set(apiKey, for: "apiKey") } }
    @Published var baseURL: String { didSet { UserDefaults.standard.set(baseURL, forKey: "baseURL") } }
    @Published var model: String { didSet { UserDefaults.standard.set(model, forKey: "model") } }
    @Published var systemPrompt: String { didSet { UserDefaults.standard.set(systemPrompt, forKey: "systemPrompt") } }

    init() {
        let d = UserDefaults.standard
        apiKey = Keychain.get("apiKey")
        baseURL = d.string(forKey: "baseURL") ?? "https://api.openai.com/v1"
        model = d.string(forKey: "model") ?? "gpt-4o-mini"
        systemPrompt = d.string(forKey: "systemPrompt") ?? "Bạn là một trợ lý hữu ích. Trả lời bằng ngôn ngữ của người dùng."
    }
}
