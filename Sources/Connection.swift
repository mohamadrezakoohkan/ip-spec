import Foundation
import Network
import os
import SystemConfiguration

struct Connection {
    let milliseconds: Int?
    let privateIP: String?

    init(start: Date?, response: Date?, localAddress: String?, fallback: @autoclosure () -> String? = nil) {
        if let start, let response, response >= start {
            milliseconds = Int((response.timeIntervalSince(start) * 1000).rounded())
        } else {
            milliseconds = nil
        }
        privateIP = localAddress.flatMap(Self.privateAddress) ?? fallback().flatMap(Self.privateAddress)
    }

    // A public IPv6 connection may still have a private IPv4 address on the Mac.
    static func primaryIPv4() -> String? {
        guard let store = SCDynamicStoreCreate(nil, "IP Spec" as CFString, nil, nil),
              let global = SCDynamicStoreCopyValue(store, "State:/Network/Global/IPv4" as CFString) as? [String: Any],
              let interface = global["PrimaryInterface"] as? String else { return nil }
        let key = "State:/Network/Interface/\(interface)/IPv4" as CFString
        let config = SCDynamicStoreCopyValue(store, key) as? [String: Any]
        return (config?["Addresses"] as? [String])?.first
    }

    static func privateAddress(_ value: String) -> String? {
        if let bytes = IPv4Address(value)?.rawValue {
            if bytes[0] == 10 || (bytes[0] == 172 && (16...31).contains(bytes[1]))
                || (bytes[0] == 192 && bytes[1] == 168) { return value }
        } else if let bytes = IPv6Address(value)?.rawValue, bytes[0] & 0xfe == 0xfc {
            return value
        }
        return nil
    }
}

final class CheckMetrics: NSObject, URLSessionTaskDelegate {
    private let result = OSAllocatedUnfairLock<Connection?>(initialState: nil)
    var connection: Connection? { result.withLock { $0 } }

    func urlSession(_ session: URLSession, task: URLSessionTask, didFinishCollecting metrics: URLSessionTaskMetrics) {
        guard let last = metrics.transactionMetrics.last else { return }
        let connection = Connection(start: last.requestStartDate, response: last.responseStartDate,
                                    localAddress: last.localAddress, fallback: Connection.primaryIPv4())
        result.withLock { $0 = connection }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping @Sendable (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}
