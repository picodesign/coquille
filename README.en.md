<p align="center">
  <img src="docs/icone.png" width="128" height="128" alt="Coquille icon: a white shell on a blue background">
</p>

<h1 align="center">Coquille</h1>

<p align="center">
  Coquille corrects the text you select in any Mac app.<br>
  It lives in the menu bar.
</p>

<p align="center">
  <a href="README.md">Français</a> · <strong>English</strong>
</p>

"Coquille" is French for both a shell and a typo.

![A message with mistakes is selected, the shortcut opens Coquille, the correction replaces the text](docs/geste.gif)

The screenshots show the French interface.

## How it works

1. Select some text in Mail, Messages, Slack or elsewhere
2. Press `⌃` `` ` ``
3. Read the correction over, then `↩` to replace the selection

Corrected words are in blue. Clicking one of them shows the grammar rule and its source. The `A` key shows the mistakes struck through next to the corrections, `⇥` switches from Correct to Rephrase.

The `` ` `` key is the one on an American keyboard. Coquille shows the name of the key on your keyboard in its menu and settings.

All shortcuts can be changed in the settings, the global shortcut as well as the keys in the window: click a key, then type the one you want.

![The correction window, with the rule shown under a corrected word](docs/panneau.png)

## The AI that proofreads

Coquille does not ship a model. It connects to the one you choose.

| Engine | What you need |
|---|---|
| Claude subscription | Claude Code installed and signed in |
| Provider key | A key from Anthropic, Google, OpenAI, Mistral or Moonshot |

With a key, Coquille reads the provider's list of models and recommends a fast one. The choice is still yours, including an ID typed by hand.

## Languages

The interface is available in French, English, Spanish, German, Italian and Brazilian Portuguese. It follows your Mac's language, and falls back to English if yours is not there. To choose another one: System Settings, General, Language & Region, Applications.

Coquille corrects a text in the text's own language, whatever the interface language. The rule behind a correction is explained in the interface language.

The translations were written and reviewed by an AI, not yet by native speakers. An awkward phrasing can be fixed in `Localization/`.

## Your text

- The selected text goes to the provider you chose, and nowhere else.
- The key is stored in the Mac's keychain.
- Coquille keeps no text and sends no statistics.
- The rule behind a correction is only requested when you click.

The rules and their sources are written by the model. They can be wrong: check them before quoting them.

## Project status

The app works and its author uses it every day. It is not yet distributed as a signed app: you have to build it.

What is missing:
- a model installed on the Mac, with no account or key
- correction settings (words never to touch, tone)
- a history of recent corrections
- an Apple developer signature

Only the Claude subscription and the Google key have been used for real corrections. The Anthropic, OpenAI, Mistral and Moonshot keys have not been tried: these providers respond at the expected address, nothing more.

## Install from source

You need macOS 14 or later, and Xcode 26 to build.

```sh
git clone https://github.com/picodesign/coquille.git
cd coquille
./build.sh
```

The script builds the app and installs it in `/Applications/Coquille.app`. On first launch, the welcome screen asks for the Accessibility permission, which is used to copy the selection and paste the correction.

The signature is temporary. After each build, macOS asks again for the Accessibility permission and keychain access.

## The code

A Swift package with no dependencies: SwiftUI and AppKit, about 2,400 lines.

| File in `Sources/Coquille/` | Role |
|---|---|
| `AppDelegate.swift` | Menu, global shortcut, windows, copy and paste |
| `Session.swift` | State of a correction, rule requested on click |
| `Mode.swift` | Correct and Rephrase, with the instructions given to the model |
| `Diff.swift` | Word-by-word comparison between the original text and the corrected text |
| `ClaudeCode.swift` | Claude subscription engine |
| `Provider.swift`, `API.swift` | Providers and HTTP calls |
| `Keychain.swift` | Key in the keychain |
| `Engine.swift` | Chosen engine and key check |
| `PanelView.swift` | Correction window |
| `Welcome.swift` | First-launch welcome screen |
| `Settings.swift`, `KeyRows.swift` | Settings |
| `Shortcuts.swift`, `Keys.swift` | Shortcuts and key drawing |
| `Language.swift` | Interface strings in the Mac's language |
| `Layout.swift` | Letter positions according to the keyboard layout |
| `Brand.swift`, `Logotype.swift`, `Motion.swift` | Colors, emblem, animations |
| `Pasteboard.swift` | Clipboard and simulated keystrokes |
| `Snapshot.swift` | Visual check sheets |

The translations are in `Localization/`, one folder per language.

## Testing

```sh
swift test
```

The tests cover text comparison, splitting the rule from its source, choosing the recommended model, error messages, the keyboard layout and the translations. The interface is checked through images:

```sh
/Applications/Coquille.app/Contents/MacOS/Coquille --snapshot planches
/Applications/Coquille.app/Contents/MacOS/Coquille --snapshot planches --accueil
```

These commands render every state of the app to PNG, in light and dark. `--demo`, `--accueil` and `--reglages` open a specific window. Add `-AppleLanguages "(de)"` at the end to see another language.

On every pull request, GitHub runs the tests, builds the app and attaches the sheets in all languages.

## Contributing

See `CONTRIBUTING.md`. Interface strings follow `docs/regles-ecriture.md`.

## Credits

Development: Pico Design. Graphic design: Luporosso.

## License

The code is released under the GPL version 3 license, see `LICENSE`. Any modified and redistributed version must publish its code under the same license.

The Coquille name, its emblem and its icon are not covered by this license. A modified version must use another name and another icon.

The Rubik font is distributed under the SIL Open Font License, see `fonts/OFL-Rubik.txt`.

© 2026 Pico Design (development), Luporosso (graphic design)
