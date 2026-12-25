import Foundation

precondition(country(Data("ip=example\nloc=ES\ntls=test".utf8)) == "ES")
precondition(country(Data("loc=PT\r\n".utf8)) == "PT")
precondition(flag("ES") == "🇪🇸")
for bad in ["loc=XX", "loc=ZZ", "loc=T1", "loc=ABC", "error", "loc=12", "loc=es", "loc=", "loc=Å"] {
    precondition(country(Data(bad.utf8)) == nil)
}

var tracker = CountryTracker()
precondition(tracker.record(nil, alertsEnabled: true) == nil)
precondition(tracker.record("ES", alertsEnabled: true) == nil)
precondition(tracker.record("ES", alertsEnabled: true) == nil)
for malformed in ["loc=AA", "loc=PT\nloc=ES"] {
    let code = country(Data(malformed.utf8))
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
