import Foundation

/// 空间链接的本地存储：不写死任何 URL，首次启动由用户粘贴，
/// 存入 UserDefaults，之后启动直接打开；可在 App 内更换。
enum LinkStore {
    private static let key = "spaceURLString"

    /// 已保存的链接（校验通过才返回），没有则为 nil（走首次粘贴页）。
    static var savedURL: URL? {
        guard let raw = UserDefaults.standard.string(forKey: key) else { return nil }
        return validatedURL(from: raw)
    }

    static func save(_ url: URL) {
        UserDefaults.standard.set(url.absoluteString, forKey: key)
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: key)
    }

    /// 校验用户粘贴的文本：去空白、必须是 https 且带主机名。
    /// 允许粘贴整段分享文案——从中提取第一个 https 链接。
    static func validatedURL(from text: String) -> URL? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        var candidate = trimmed
        if !candidate.lowercased().hasPrefix("https://") {
            // 分享文案里夹带链接时，提取其中的 https://… 部分。
            guard let range = candidate.range(of: "https://", options: .caseInsensitive) else {
                return nil
            }
            candidate = String(candidate[range.lowerBound...])
            // 链接后若跟空格/换行/中文，截断到链接本身。
            if let end = candidate.firstIndex(where: { $0.isWhitespace }) {
                candidate = String(candidate[..<end])
            }
        }

        guard let url = URL(string: candidate),
              url.scheme?.lowercased() == "https",
              let host = url.host, !host.isEmpty else {
            return nil
        }
        return url
    }
}
