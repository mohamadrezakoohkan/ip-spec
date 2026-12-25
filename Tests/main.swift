import Foundation

func sample(_ fields: String) -> Trace? {
    Trace(Data(("ip=192.0.2.1\n" + fields).utf8))
}

let trace = sample("loc=ES\ncolo=MAD\ntls=TLSv1.3\nhttp=http/3\nunused=value")!
precondition(trace.code == "ES" && trace.server == "MAD")
precondition(trace.transport == "IPv4 · TLS 1.3 · HTTP/3")
precondition(sample("loc=PT\r\n")?.code == "PT")
precondition(sample("loc=ES\ncolo=abc\ntls=unknown\nhttp=bad")?.transport == "IPv4")
precondition(sample("loc=ES\ncolo=MAD\ncolo=LHR")?.server == nil)
precondition(Trace(Data("loc=ES".utf8)) == nil)
for bad in ["ip=example", "ip=192.0.2.1", "ip=::1", "ip=2001:db8::1%en0"] {
    precondition(sample("loc=ES\n" + bad) == nil)
}
for bad in ["", "example", "123.456.789.012", "2001:db8::1%en0", "127.0.0.1\u{0}suffix"] {
    precondition(Address(bad) == nil)
}
precondition(flag("ES") == "🇪🇸")
for bad in ["loc=XX", "loc=ZZ", "loc=T1", "loc=ABC", "error", "loc=12", "loc=es", "loc=", "loc=Å"] {
    precondition(sample(bad)?.code == nil)
}

var tracker = CountryTracker()
precondition(tracker.record(nil, alertsEnabled: true) == nil)
precondition(tracker.record("ES", alertsEnabled: true) == nil)
precondition(tracker.record("ES", alertsEnabled: true) == nil)
for malformed in ["loc=AA", "loc=PT\nloc=ES"] {
    let code = sample(malformed)?.code
    precondition(code == nil)
    precondition(tracker.record(code, alertsEnabled: true) == nil)
}
precondition(tracker.record(nil, alertsEnabled: true) == nil)
let change = tracker.record("PT", alertsEnabled: true)
precondition(change == CountryChange(from: "ES", to: "PT"))
precondition(change?.description.contains("🇵🇹") == true)
precondition(tracker.record("PT", alertsEnabled: true) == nil)
precondition(tracker.record("FR", alertsEnabled: false) == nil)
precondition(tracker.record("FR", alertsEnabled: true) == nil)
precondition(tracker.record("ES", alertsEnabled: true) == CountryChange(from: "FR", to: "ES"))
print("Country tests passed")

let start = Date(timeIntervalSince1970: 1_000)
let link = Connection(start: start, response: start.addingTimeInterval(0.0238), localAddress: "192.168.1.12")
precondition(link.milliseconds == 24 && link.privateIP == "192.168.1.12")
precondition(Connection(start: start, response: start.addingTimeInterval(-1), localAddress: nil).milliseconds == nil)
for address in ["10.0.0.1", "172.16.0.1", "172.31.255.254", "fc00::1", "fd12::2"] {
    precondition(Connection.privateAddress(address) == address)
}
for address in ["127.0.0.1", "172.15.0.1", "172.32.0.1", "192.0.2.1", "2001:db8::1", "fe80::1", ""] {
    precondition(Connection.privateAddress(address) == nil)
}
let dualStack = Connection(start: nil, response: nil, localAddress: "2001:db8::1", fallback: "10.1.1.1")
precondition(dualStack.privateIP == "10.1.1.1")
precondition(Connection(start: nil, response: nil, localAddress: nil, fallback: "192.0.2.1").privateIP == nil)
print("Connection tests passed")

let ipv6 = Trace(Data("ip=2001:db8::1\r\nloc=PT\r\nhttp=http/2\r\ntls=TLSv1.2".utf8))!
precondition(ipv6.transport == "IPv6 · TLS 1.2 · HTTP/2")
var addresses = AddressTracker()
addresses.record(ipv6.address, at: start)
addresses.record(Address("2001:0db8:0:0:0:0:0:1"), at: start.addingTimeInterval(10))
precondition(addresses.changedAt == nil)
addresses.record(nil, at: start.addingTimeInterval(20))
precondition(addresses.current == ipv6.address)
let observed = start.addingTimeInterval(30)
addresses.record(trace.address, at: observed)
addresses.record(nil, at: observed.addingTimeInterval(60))
addresses.record(trace.address, at: observed.addingTimeInterval(90))
precondition(addresses.changedAt == observed)
precondition(addresses.elapsed(at: observed) == "Just now")
precondition(addresses.elapsed(at: observed.addingTimeInterval(720)) == "12m ago")
precondition(addresses.elapsed(at: observed.addingTimeInterval(7200)) == "2h ago")
precondition(addresses.elapsed(at: observed.addingTimeInterval(86400)) == "1d ago")

func details(_ json: String) -> IPDetails? { IPDetails(Data(json.utf8), trace: trace) }
let lookup = details(#"""
{"ip":"192.0.2.1","isp":{"isp":"Movistar","asn":"AS3352"},
 "location":{"country_code":"ES","city":"Madrid"},
 "risk":{"is_vpn":true,"is_proxy":false,"risk_score":21}}
"""#)!
precondition(lookup.city == "Madrid" && lookup.provider == "Movistar · AS3352")
precondition(lookup.indicators == "Possible VPN · Risk 21/100")
precondition(details(#"{"ip":"192.0.2.2"}"#) == nil)
precondition(details("bad") == nil)
precondition(details(#"{"ip":"192.0.2.1","location":{"city":"Porto","country_code":"PT"}}"#)?.city == nil)
precondition(details(#"{"ip":"192.0.2.1","risk":{"risk_score":101}}"#)?.indicators == "")
precondition(details(#"{"ip":"192.0.2.1","risk":{"is_proxy":true}}"#)?.indicators == "Possible proxy")
precondition(details(#"{"ip":"192.0.2.1","isp":{"isp":"bad\nname","asn":"ASbad"}}"#)?.provider == "")
print("IP change and lookup tests passed")

func release(_ tag: String) -> Release? {
    Release(Data(#"{"tag_name":"\#(tag)","draft":false,"prerelease":false,"html_url":"https://example.org"}"#.utf8))
}
let latest = release("v1.2.0")!
precondition(latest.version == "1.2.0")
precondition(latest.page.absoluteString == "https://github.com/mohamadrezakoohkan/ip-spec/releases/tag/v1.2.0")
precondition(latest.isNewer(than: "1.1") == true)
precondition(latest.isNewer(than: "1.2") == false)
precondition(latest.isNewer(than: "1.2.1") == false)
precondition(latest.isNewer(than: "unknown") == nil)
precondition(release("1.10.0")?.isNewer(than: "1.9.9") == true)
precondition(release("v2.0")?.isNewer(than: "1.99.99") == true)
for tag in ["", "v", "v1..2", "1.02", "1.2.", "1.2.3.4", "v1.3.0-beta", "-2", "2/../other", "v2?test"] {
    precondition(release(tag) == nil)
}
for invalid in ["", "{}", #"{"tag_name":"v9","prerelease":false,"draft":true}"#,
                #"{"tag_name":"v9","prerelease":true,"draft":false}"#] {
    precondition(Release(Data(invalid.utf8)) == nil)
}

var updates = UpdateCheck(installed: "1.2.0")
precondition(!updates.begin(manual: false, automaticEnabled: false, now: start))
precondition(updates.begin(manual: true, automaticEnabled: false, now: start))
precondition(!updates.begin(manual: true, automaticEnabled: true, now: start))
precondition(updates.finish(nil, now: start) == .failed)
precondition(updates.result == .failed && !updates.isChecking)
precondition(!updates.begin(manual: false, automaticEnabled: true, now: start))
precondition(updates.begin(manual: true, automaticEnabled: false, now: start))
precondition(updates.finish(latest, now: start) == .current)
precondition(!updates.begin(manual: false, automaticEnabled: true, now: start.addingTimeInterval(86399)))
let tomorrow = start.addingTimeInterval(86400)
precondition(updates.begin(manual: false, automaticEnabled: true, now: tomorrow))
let nextRelease = release("v1.3.0")!
precondition(updates.finish(nextRelease, now: tomorrow) == .available(nextRelease))
precondition(updates.begin(manual: true, automaticEnabled: false, now: tomorrow))
updates.cancel()
precondition(!updates.isChecking && updates.result == .available(nextRelease))
precondition(updates.begin(manual: true, automaticEnabled: false, now: tomorrow))
precondition(updates.finish(nil, now: tomorrow) == .failed)
precondition(updates.result == .available(nextRelease))
precondition(updates.begin(manual: false, automaticEnabled: true, now: tomorrow.addingTimeInterval(3600)))
precondition(updates.finish(release("v1.1"), now: tomorrow) == .current)
print("Release and update checks passed")
