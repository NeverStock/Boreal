# Contributing to Boreal

[Project overview](README.md) / [Mac compatibility](COMPATIBILITY.md) / [Security policy](SECURITY.md)

## Share feedback

Open **Issues → New issue** and choose a form.

- **Mac compatibility report** records readings, including successful results. Use [normal workloads](COMPATIBILITY.md).
- **Bug report** describes what you did, what happened and what you expected. Include the model identifier and software versions.
- **Feature request** explains a task that is difficult today and the result you would like.

Please search existing issues before opening a new one. You can write in your preferred language. Keep personal data out of public issues. Report security problems [privately](SECURITY.md).

## Work on a change

Use a clean checkout on macOS with recent Apple Command Line Tools. Open a focused branch from `main`. Review the scripts first. Run them as a regular user in a logged-in desktop session. They use the Apple SDK and system frameworks.

| Area | Start here |
| --- | --- |
| Sensor discovery and display | [Survey.c](Source/Survey.c), [Portable.swift](Source/Portable.swift), [Panel.swift](Source/Panel.swift) |
| Throttling indicator | [Limits.c](Source/Limits.c), [Throttling.swift](Source/Throttling.swift), [decoder tests](Source/Tests/Limits.c) |
| Window process and settings | [PanelHost.swift](Source/PanelHost.swift), [WindowLink.swift](Source/WindowLink.swift), [PanelModel.swift](Source/PanelModel.swift), [Preferences.swift](Source/Preferences.swift) |
| Cooling behavior | [Policy.swift](Source/Policy.swift), [Engine.swift](Source/Engine.swift) |
| Model and service checks | [Board.c](Source/Board.c), [Login.swift](Source/Login.swift), [Peer.c](Source/Peer.c) |
| Languages | [Languages.swift](Source/Languages.swift), [Translation.swift](Source/Translation.swift), [installer catalogs](Source/Installer/Localizations) |
| Packaging | [make-installer.sh](make-installer.sh), [installer sources](Source/Installer) |

Keep monitoring usable without administrator access. Preserve the model checks in both the app and service. New sensor reports alone cannot justify enabling control. Changes affecting the helper need a review of privileges, disconnects, sleep, recovery and fallback behavior. Never ask contributors to stress a machine or disable macOS protections.

For translations, preserve format parameters, units and meanings across supported languages. Check long labels in both themes. Include the language and the UI location when reporting a translation issue.

## Run the checks

From the repository root, use a clean output directory for each build.

```sh
./Source/test.sh
./Source/Tests/Activation.sh
./Source/Tests/Audit.sh
./make-installer.sh
```

The first command covers simulated sensors, policy, failure paths and UI behavior. Activation uses a fake app. The audit runs type checks, Clang analysis and sanitizer tests. The installer build checks the universal client, update and rollback in temporary folders, package contents, language catalogs and disk image. These checks do not install the privileged package or send fan commands.

For a client-only change, you can run a shorter build check.

```sh
./Source/build.sh
./Source/Tests/Universal.sh
./Source/Tests/Installer.sh "$PWD/Source/build/Boreal.app"
```

The [GitHub Actions workflow](.github/workflows/checks.yml) targets macOS on Apple silicon and Intel. Both jobs run the simulated behavior tests. The arm64 job also runs the audit and builds the complete installer. The Intel job checks the universal client and the user installation path. Neither job publishes binaries.

## Open a pull request

Explain what changes for users and how you tested it. Separate observations on hardware from simulations. Include a redacted screenshot for visible changes where helpful. Avoid generated binaries, signing identities, local paths and unrelated formatting changes. Contributions must be compatible with the project's [GPL-3.0-only license](LICENSE).
