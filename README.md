# IP Spec

See your public IP country as a flag and two-letter code in the macOS menu bar.

**Get notified when your public IP country changes.** An alert shows the previous and new countries so you can spot a possible network change. Allow notifications on first launch. The first successful check sets the baseline. Failed checks and repeated results stay silent.

[![Watch the 17-second IP Spec demo for macOS](Media/poster.jpg)](Media/IP-Spec.mp4?raw=true)

[Watch the 17-second demo](Media/IP-Spec.mp4?raw=true)

## Install

On macOS 13 or later with Swift 6, run `bash install.sh` from the repository root. It builds, signs, tests and opens `~/Applications/IP Spec.app`. For an upgrade, quit and move the previous app out of Applications first.

**Launch at Login** is enabled on first install. If macOS requests approval, open **System Settings → General → Login Items**.

## Using the menu

Click the flag to see the country and last successful check. Choose **Refresh Now** (⌘R) to check again. Toggle **Notify on Country Change** to mute or resume alerts. If macOS has blocked alerts, choose **Allow Notifications in Settings…** and enable IP Spec.

| Menu bar | Open menu |
| --- | --- |
| <img src="Media/bar.png" width="104" alt="Spain flag and ES in the menu bar"> | <img src="Media/menu.png" width="360" alt="Spain, last check, refresh and notification and login controls"> |

IP Spec checks at launch, after wake, when macOS reports a network path change, and every five minutes. Other changes appear on the next successful check.

## Privacy

IP Spec reads the country code (`loc`) from [Cloudflare Trace](https://www.cloudflare.com/cdn-cgi/trace) over HTTPS. Cloudflare sees your public IP. IP Spec keeps the last successful country in memory while running and saves no IP history. macOS may keep alerts in Notification Center. IP geolocation is approximate.
