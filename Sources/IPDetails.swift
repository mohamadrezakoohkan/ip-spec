import Foundation

struct IPDetails {
    let city: String?
    let provider: String
    let indicators: String

    private struct Lookup: Decodable {
        struct Location: Decodable {
            let city: String?
            let countryCode: String?
        }
        struct Provider: Decodable {
            let isp: String?
            let asn: String?
        }
        struct Risk: Decodable {
            let isVpn: Bool?
            let isProxy: Bool?
            let riskScore: Int?
        }
        let ip: String
        let location: Location?
        let isp: Provider?
        let risk: Risk?
    }

    init?(_ data: Data, trace: Trace) {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        guard let lookup = try? decoder.decode(Lookup.self, from: data),
              Address(lookup.ip) == trace.address else { return nil }

        func label(_ value: String?) -> String? {
            guard let text = value?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !text.isEmpty, text.count <= 120,
                  text.rangeOfCharacter(from: .controlCharacters.union(.newlines)) == nil else { return nil }
            return text
        }
        city = lookup.location?.countryCode == trace.code ? label(lookup.location?.city) : nil
        var network = [label(lookup.isp?.isp)].compactMap { $0 }
        if let asn = lookup.isp?.asn, asn.hasPrefix("AS"), let number = UInt32(asn.dropFirst(2)), number > 0 {
            network.append("AS\(number)")
        }
        provider = network.joined(separator: " · ")

        var signals = [String]()
        if lookup.risk?.isVpn == true { signals.append("Possible VPN") }
        if lookup.risk?.isProxy == true { signals.append("Possible proxy") }
        if lookup.risk?.isVpn == false && lookup.risk?.isProxy == false {
            signals.append("No VPN/proxy flag")
        }
        if let score = lookup.risk?.riskScore, (0...100).contains(score) {
            signals.append("Risk \(score)/100")
        }
        indicators = signals.joined(separator: " · ")
    }
}
