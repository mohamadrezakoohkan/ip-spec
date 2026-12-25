# IP Spec

IP Spec shows your public IP country as a flag and two-letter code in the macOS menu bar.

**Get notified when your public IP country changes.** Allow notifications on first launch to see the previous and new countries. A change can help you spot a network change. The first successful check sets a baseline. Failed checks and repeated results stay silent.

Click the flag to see the country and last check, refresh with **⌘R**, or toggle **Notify on Country Change** and **Launch at Login**. If notifications are blocked, choose **Allow Notifications in Settings…** and enable IP Spec.

IP Spec checks at launch, after wake, when macOS reports a network path change, and every five minutes. Changes that macOS doesn't report are detected on the next successful check.

## Install

On macOS 13 or later with Swift 6, run `bash install.sh` from the repository root. It builds, signs, tests and opens `~/Applications/IP Spec.app`. For an upgrade, quit and move the previous app out of Applications first. Launch at Login is enabled on first install. If macOS requests approval, open **System Settings → General → Login Items**.

## Privacy

IP Spec reads the country code (`loc`) from [Cloudflare Trace](https://www.cloudflare.com/cdn-cgi/trace) over HTTPS. Cloudflare sees your public IP. IP Spec keeps the last successful country in memory while running and saves no IP history. macOS may keep alerts in Notification Center. IP geolocation is approximate.
