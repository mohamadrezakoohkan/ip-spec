# IP Spec

A lightweight network and VPN monitor for the macOS menu bar. Click the flag to see the public IP and approximate network country Cloudflare observed. Choose **Copy Public IP** or press **⌘C** with the menu open to copy the address.

| Default menu | With IPQuery Details |
| --- | --- |
| <img src="Media/default.png" width="354" alt="Spain, public and private IPs, Cloudflare connection and last IP change"> | <img src="Media/menu.png" width="354" alt="Spain with estimated Madrid network city, provider, ASN, VPN and risk indicators"> |

Both menus use sample data. The menu follows the macOS appearance setting. IP-based country and city estimates describe the network exit and can be inaccurate.

## Install

On macOS 13 or later with Swift 6, run `bash install.sh` from the repository root. It builds, signs, tests and opens `~/Applications/IP Spec.app`. For an upgrade, quit and move the previous app out of Applications first.

**Launch at Login** is enabled on first install. If macOS requests approval, open **System Settings → General → Login Items**.

## Using the menu

- **Connected** means the last Cloudflare check succeeded. Latency measures the time from sending the HTTPS request to receiving the first response byte. The menu shows the public IP version, TLS and HTTP versions, Cloudflare server code and a private IP when available. It prefers the request’s private address and falls back to the primary interface’s private IPv4 address.
- **Last IP change** shows when IP Spec first observed a different address during this session. Switching between IPv4 and IPv6 counts. The first successful check sets the baseline.
- **Refresh Now** (⌘R) runs a check immediately. IP Spec also checks at launch, after wake, when macOS reports a network path change and every five minutes. A failed check marks the last result with a question mark and retries after 15 seconds, then every five minutes.
- **IPQuery Details…** adds an estimated city, ISP, ASN, VPN and proxy indicators, and a risk score when available. This is off by default. The VPN & risk row appears when you enable it. A flag can be wrong and a missing flag does not rule out a VPN. The 0–100 risk score reflects IPQuery’s assessment of the address. It does not measure the probability of a threat.
- **Notify on Country Change** shows the previous and new countries. First, repeated, failed and canceled checks stay silent. A change of address alone stays silent too. If macOS has blocked alerts, choose **Allow Notifications in Settings…** and enable IP Spec.
- **Quit IP Spec** (⌘Q) clears the current result and change time.

## Privacy

IP Spec reads only `loc`, `ip`, `colo`, `tls` and `http` from [Cloudflare Trace](https://www.cloudflare.com/cdn-cgi/trace) over HTTPS. Cloudflare sees the public IP. IP Spec keeps the current result and last observed IP change time in memory only. It never logs responses or saves address or location history. Copying an address puts it on the system clipboard. macOS may keep alerts in Notification Center.

If you enable [IPQuery](https://ipquery.io/developers/api), IP Spec also asks that service about the caller after each successful check. IPQuery sees the public IP of that connection. IP Spec uses the [estimates](https://ipquery.io/developers/fields) only if the addresses match, and shows a city only if the country codes agree. An unavailable lookup leaves the Cloudflare result and alerts intact.

[Watch the earlier country-only demo (v1.1)](Media/IP-Spec.mp4?raw=true)
