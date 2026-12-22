# z407-remote

An iPhone remote for Logitech Z407 speakers, for when the wireless dial is missing. SwiftUI and CoreBluetooth.

It does what the dial does: volume, bass, and switching between Bluetooth, 3.5 mm and USB. The dial is the only way to pick an input on this set, so without it the speakers can sit on the wrong input with no way out.

Not affiliated with Logitech. The protocol comes from [freundTech/logi-z407-reverse-engineering](https://github.com/freundTech/logi-z407-reverse-engineering), who mapped what the dial sends.

The full write-up, with a Mac script that does the same job from a terminal: [nicnonac.com/guides/z407-speakers-no-remote](https://nicnonac.com/guides/z407-speakers-no-remote/)

## build

You need a Mac with Xcode, [XcodeGen](https://github.com/yonaskolb/XcodeGen) and a real iPhone. The simulator has no Bluetooth.

```bash
git clone https://github.com/niccholasw/z407-remote
cd z407-remote
brew install xcodegen
# change PRODUCT_BUNDLE_IDENTIFIER in project.yml to your own, e.g. com.yourname.z407remote
xcodegen generate
open Z407Remote.xcodeproj
```

Pick your team under Signing & Capabilities, plug in the phone and run.

## how it works

The speaker is a Bluetooth LE device with one control service (`FDC2`). The app scans for that service, connects, subscribes to the response characteristic and does the dial's handshake (`8405`, wait for `d40501`, `8400`, wait for `d40001` or `d40003`). After that every control is a two byte write:

| code | what it does |
|---|---|
| `8000` | bass up |
| `8001` | bass down |
| `8002` | volume up |
| `8003` | volume down |
| `8101` | Bluetooth |
| `8102` | 3.5 mm |
| `8103` | USB |

`Sources/Speaker.swift` is the Bluetooth side, `Sources/Dial.swift` is the knob.

## limits

- One remote at a time. While the app is open the speaker takes no other connection, so the app lets go when it goes to the background.
- The speaker does not report its input or volume, so the app shows the input only after a switch is confirmed.
- Unofficial protocol, tried on one set of speakers. A firmware update could change it.
