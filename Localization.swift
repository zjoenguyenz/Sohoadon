import Foundation

// MARK: - L10N (2026-12-05): song ngữ Việt / English
//
// Khoá dịch = CHÍNH câu tiếng Việt trong mã (vi là ngôn ngữ gốc).
// Bản tiếng Anh nằm ở en.lproj/Localizable.strings.
//
// - Text("…") / Button("…") / Section("…")… với chuỗi literal: SwiftUI
//   tự tra bảng (gốc app đặt .environment(\.locale) + Bundle.main được
//   chuyển hướng sang .lproj của ngôn ngữ anh chọn).
// - Chuỗi là GIÁ TRỊ String (biến, hàm trả về, toán tử ?:): bọc L("…").
// - Chuỗi có tham số: LF("%lld tờ", n) — định dạng như String(format:).
//
// DỮ LIỆU ĐÃ LƯU KHÔNG ĐỔI: mục chi ("Đi Chợ"…), phân loại… vẫn lưu
// nguyên văn tiếng Việt trong SwiftData (không đổi schema); chỉ lúc
// HIỂN THỊ / XUẤT mới tra sang tiếng Anh — nên mọi tờ đã lưu tự
// hiện tiếng Anh khi đổi ngôn ngữ.

enum AppLanguage: String, CaseIterable, Identifiable {
    case vi
    case en
    var id: String { rawValue }
    /// Tên hiển thị — cố ý giữ song ngữ, không dịch.
    var displayName: String {
        switch self {
        case .vi: return "Tiếng Việt"
        case .en: return "English"
        }
    }
}

enum L10n {
    static let storageKey = "glkeeper.appLanguage"

    static var current: AppLanguage {
        AppLanguage(rawValue: UserDefaults.standard.string(forKey: storageKey) ?? "")
            ?? .vi
    }

    private static var bundles: [AppLanguage: Bundle] = [:]
    private static let lock = NSLock()

    static func bundle(for lang: AppLanguage) -> Bundle? {
        lock.lock(); defer { lock.unlock() }
        if let b = bundles[lang] { return b }
        guard let path = Bundle.main.path(forResource: lang.rawValue, ofType: "lproj"),
              let b = Bundle(path: path) else { return nil }
        bundles[lang] = b
        return b
    }

    /// Tra một câu sang ngôn ngữ `lang` (mặc định: ngôn ngữ đang chọn).
    /// Không có bản dịch -> trả nguyên câu (không bao giờ rỗng).
    static func tr(_ key: String, lang: AppLanguage? = nil) -> String {
        let l = lang ?? current
        guard l == .en, !key.isEmpty, let b = bundle(for: .en) else { return key }
        return b.localizedString(forKey: key, value: key, table: nil)
    }
}

/// Dịch một chuỗi giá trị theo ngôn ngữ đang chọn.
func L(_ key: String) -> String { L10n.tr(key) }

/// Dịch một mẫu có tham số rồi điền tham số (%@, %lld, %d, %.2f…).
func LF(_ format: String, _ args: CVarArg...) -> String {
    String(format: L10n.tr(format), locale: Locale.current, arguments: args)
}

#if canImport(ObjectiveC)
import ObjectiveC

/// Bundle.main được đổi lớp để mọi tra cứu bảng chữ đi theo ngôn ngữ
/// anh chọn trong app (không phụ thuộc ngôn ngữ của máy).
private final class LanguageRoutedBundle: Bundle, @unchecked Sendable {
    override func localizedString(forKey key: String, value: String?,
                                  table tableName: String?) -> String {
        if let b = L10n.bundle(for: L10n.current) {
            return b.localizedString(forKey: key, value: value, table: tableName)
        }
        return super.localizedString(forKey: key, value: value, table: tableName)
    }
}

extension L10n {
    /// Gọi MỘT lần lúc app khởi động (chỉ target app).
    static func installBundleRouting() {
        guard object_getClass(Bundle.main) != LanguageRoutedBundle.self else { return }
        object_setClass(Bundle.main, LanguageRoutedBundle.self)
    }
}
#endif
