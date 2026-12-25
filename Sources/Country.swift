import Foundation

func country(_ data: Data) -> String? {
    let lines = String(decoding: data, as: UTF8.self).split(whereSeparator: \.isNewline)
    let locations = lines.filter { $0.hasPrefix("loc=") }
    guard locations.count == 1, let line = locations.first else { return nil }
    let code = String(line.dropFirst(4))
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
