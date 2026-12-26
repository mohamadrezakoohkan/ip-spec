<img src="Media/IPSpec.png" width="96" alt="IP Spec app icon">

# IP Spec

A lightweight network and VPN monitor for the macOS menu bar. Click the flag to see the public IP and approximate network country Cloudflare observed. Choose **Copy Public IP** or press **⌘C** with the menu open to copy the address.

| Default menu | With IPQuery Details |
| --- | --- |
| <img src="Media/default.png" width="354" alt="Spain, public and private IPs, Cloudflare connection and last IP change"> | <img src="Media/menu.png" width="354" alt="Spain with estimated Madrid network city, provider, ASN, VPN and risk indicators"> |

Both menus use sample data. The menu follows the macOS appearance setting. IP-based country and city estimates describe the network exit and can be inaccurate.

## Install

IP Spec requires macOS 13 or later. To upgrade, quit IP Spec and move the previous app out of Applications first. Your preferences carry over.

- **Build from source** with Swift 6 by running `bash install.sh` from the repository root. It builds, signs, tests and opens `~/Applications/IP Spec.app`.
- **Download** the universal macOS ZIP from [GitHub Releases](https://github.com/mohamadrezakoohkan/ip-spec/releases/latest). Extract it and move IP Spec to Applications. The app is ad-hoc signed and has no Apple notarization. If [Gatekeeper](https://support.apple.com/en-us/102445) blocks it, use the source build above.

**Launch at Login** is enabled on first install. If macOS requests approval, open **System Settings → General → Login Items**.

## Checking for updates

Choose **Check for Updates…** to compare the installed version with the [latest stable GitHub release](https://docs.github.com/en/rest/releases/releases#get-the-latest-release).

- **Up to Date** shows the installed version. Select it to check again.
- **Update to [version]…** offers **View Release** to open the matching GitHub page. Download and install the new version manually.
- **Retry Update Check…** lets you try again if the first check fails. A failed check keeps any previous result.

To opt in to automatic checks, select **Check GitHub automatically for updates** in the result dialog. To turn them off, clear the same checkbox. IP Spec checks at launch and when you open the menu at least 24 hours after a successful check, or one hour after a failed check. Automatic checks update the menu silently.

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

Update checks contact GitHub over HTTPS only on request or with automatic checks enabled. GitHub sees the IP of that connection. IP Spec sends no network results or device identifiers and saves only the automatic-check preference for this feature.

[Watch the earlier country-only demo (v1.1)](Media/IP-Spec.mp4?raw=true)
