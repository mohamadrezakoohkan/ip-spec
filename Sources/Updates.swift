import Foundation

struct Release: Equatable {
    let tag: String
    let version: String

    var page: URL {
        URL(string: "https://github.com/mohamadrezakoohkan/ip-spec/releases/tag/\(tag)")!
    }

    private struct Metadata: Decodable {
        let tag_name: String
        let draft: Bool
        let prerelease: Bool
    }

    // Only numeric stable tags can become part of a URL or a menu title.
    private static func components(_ version: String) -> [Int]? {
        let parts = version.split(separator: ".", omittingEmptySubsequences: false)
        guard (1...3).contains(parts.count) else { return nil }
        var values = [0, 0, 0]
        for (index, part) in parts.enumerated() {
            guard let number = Int(part), number >= 0, String(number) == part else { return nil }
            values[index] = number
        }
        return values
    }

    init?(_ data: Data) {
        guard let metadata = try? JSONDecoder().decode(Metadata.self, from: data),
              !metadata.draft, !metadata.prerelease else { return nil }
        tag = metadata.tag_name
        version = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
        guard Self.components(version) != nil else { return nil }
    }

    func isNewer(than installed: String) -> Bool? {
        guard let current = Self.components(installed), let latest = Self.components(version) else { return nil }
        return current.lexicographicallyPrecedes(latest)
    }

    static func latest() async -> Release? {
        let config = URLSessionConfiguration.ephemeral
        config.urlCache = nil
        config.timeoutIntervalForResource = 12
        let session = URLSession(configuration: config)
        defer { session.finishTasksAndInvalidate() }
        let url = URL(string: "https://api.github.com/repos/mohamadrezakoohkan/ip-spec/releases/latest")!
        var request = URLRequest(url: url)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("IP-Spec", forHTTPHeaderField: "User-Agent")
        guard let (data, response) = try? await session.data(for: request, delegate: NoRedirects()),
              (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        return Release(data)
    }
}

private final class NoRedirects: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping @Sendable (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

struct UpdateCheck {
    enum Result: Equatable {
        case current
        case available(Release)
        case failed
    }

    let installed: String
    private(set) var result: Result?
    private(set) var isChecking = false
    private var nextCheck = Date.distantPast

    init(installed: String) { self.installed = installed }

    mutating func begin(manual: Bool, automaticEnabled: Bool, now: Date) -> Bool {
        guard !isChecking, manual || (automaticEnabled && now >= nextCheck) else { return false }
        isChecking = true
        return true
    }

    mutating func cancel() {
        isChecking = false
    }

    mutating func finish(_ release: Release?, now: Date) -> Result {
        isChecking = false
        guard let release, let newer = release.isNewer(than: installed) else {
            nextCheck = now.addingTimeInterval(3600)
            if result == nil { result = .failed }
            return .failed
        }
        nextCheck = now.addingTimeInterval(24 * 3600)
        let outcome: Result = newer ? .available(release) : .current
        result = outcome
        return outcome
    }
}
