# General

**IP Country** shows your public IP’s country as a flag and two-letter code in the macOS menu bar. It checks at launch, on wake and every five minutes. Click the flag to see the last check or refresh manually.

# Agents

On macOS 13 or later with Swift 6 installed, run `bash install.sh` from the repo root. It builds, tests, signs and opens `~/Applications/IP Country.app`. Verify the flag appears and **Launch at Login** is enabled. If macOS requests approval, open **System Settings → General → Login Items**.

# Endpoint

The app reads `loc` from [Cloudflare Trace](https://www.cloudflare.com/cdn-cgi/trace) over HTTPS. Cloudflare sees your public IP. The app keeps no IP history. A VPN can change the country shown.

# Demo

[Watch the 17-second trailer](https://github.com/mohamadrezakoohkan/ip-spec/raw/refs/heads/main/Media/IP-Country.mp4)

[![IP Country](Media/poster.jpg)](https://github.com/mohamadrezakoohkan/ip-spec/raw/refs/heads/main/Media/IP-Country.mp4)

# Screenshots

| Menu bar | Open menu |
| --- | --- |
| ![Spain in the menu bar](Media/bar.png) | ![Country, last check and controls](Media/menu.png) |
