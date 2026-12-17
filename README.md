# MiniGPT (iOS 15+)
Ứng dụng chat dùng OpenAI API (hoặc server tương thích OpenAI), SwiftUI, hỗ trợ iOS 15.

## Build IPA không cần Mac
1. Tạo repo GitHub, đẩy toàn bộ thư mục này lên nhánh `main`.
2. Vào tab Actions -> "Build IPA" -> Run workflow (hoặc tự chạy khi push).
3. Tải artifact `MiniGPT-ipa` -> giải nén ra `MiniGPT.ipa` (chưa ký).
4. Cài lên iPhone bằng AltStore / Sideloadly / TrollStore (các công cụ này sẽ ký bằng Apple ID của bạn).

## Build bằng Mac
brew install xcodegen && xcodegen generate && open MiniGPT.xcodeproj
