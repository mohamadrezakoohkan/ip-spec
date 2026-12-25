import Foundation
import Network

private func validCountry(_ code: String) -> String? {
    guard code.utf8.count == 2,
          Locale.Region.isoRegions.contains(where: { $0.identifier == code }) else { return nil }
    return code
}

func flag(_ code: String) -> String {
    code.unicodeScalars.map { String(UnicodeScalar(127397 + $0.value)!) }.joined()
}

func countryName(_ code: String) -> String {
    Locale.current.localizedString(forRegionCode: code) ?? code
}

struct CountryChange: Equatable {
    let from: String
    let to: String

    var description: String {
        "\(flag(from)) \(countryName(from)) → \(flag(to)) \(countryName(to))"
    }
}

struct CountryTracker {
    private var lastCode: String?

    mutating func record(_ code: String?, alertsEnabled: Bool) -> CountryChange? {
        guard let code else { return nil }
        let previous = lastCode
        lastCode = code
        guard alertsEnabled, let previous, previous != code else { return nil }
        return CountryChange(from: previous, to: code)
    }
}

struct AddressTracker {
    private(set) var current: Address?
    private(set) var changedAt: Date?

    mutating func record(_ address: Address?, at date: Date) {
        guard let address else { return }
        if let current, current != address { changedAt = date }
        current = address
    }

    func elapsed(at date: Date) -> String {
        guard let changedAt else { return "None this session" }
        let minutes = max(0, Int(date.timeIntervalSince(changedAt) / 60))
        if minutes == 0 { return "Just now" }
        if minutes < 60 { return "\(minutes)m ago" }
        if minutes < 1440 { return "\(minutes / 60)h ago" }
        return "\(minutes / 1440)d ago"
    }
}

struct Address: Equatable {
    let text: String
    private let bytes: Data
    var version: String { bytes.count == 4 ? "IPv4" : "IPv6" }

    init?(_ text: String) {
        guard text.utf8.count <= 45,
              text.allSatisfy({ $0.isHexDigit || $0 == "." || $0 == ":" }),
              let bytes = IPv4Address(text)?.rawValue ?? IPv6Address(text)?.rawValue else { return nil }
        self.text = text
        self.bytes = bytes
    }

    static func == (left: Self, right: Self) -> Bool { left.bytes == right.bytes }
}

struct Trace {
    let code: String
    let address: Address
    let server: String?
    let transport: String

    init?(_ data: Data) {
        let lines = String(decoding: data, as: UTF8.self).split(whereSeparator: \.isNewline)
        func field(_ key: String) -> String? {
            let prefix = key + "="
            let matches = lines.filter { $0.hasPrefix(prefix) }
            guard matches.count == 1 else { return nil }
            return String(matches[0].dropFirst(prefix.count))
        }
        guard let code = field("loc").flatMap(validCountry),
              let address = field("ip").flatMap(Address.init) else { return nil }
        self.code = code
        self.address = address
        if let colo = field("colo"), colo.utf8.count == 3, colo.utf8.allSatisfy({ (65...90).contains($0) }) {
            server = colo
        } else {
            server = nil
        }
        let tls = ["TLSv1.3": "TLS 1.3", "TLSv1.2": "TLS 1.2"][field("tls") ?? ""]
        let http = ["http/3": "HTTP/3", "http/2": "HTTP/2", "http/1.1": "HTTP/1.1"][field("http") ?? ""]
        transport = [address.version, tls, http].compactMap { $0 }.joined(separator: " · ")
    }
}
