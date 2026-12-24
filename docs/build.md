# Building Boreal

Use macOS 13 or later and recent Apple Command Line Tools. Open Terminal in the project directory containing `make-installer.sh` and run the commands as a regular user.

## Get the source

For the code that produced the 2.30 disk image, download the [source archive](https://github.com/NeverStock/Boreal/releases/download/v2.30/Boreal-2.30-GitHub.zip) and its [SHA-256 file](https://github.com/NeverStock/Boreal/releases/download/v2.30/Boreal-2.30-GitHub.zip.sha256). Check the archive before extracting it.

```sh
cd ~/Downloads
shasum -a 256 -c Boreal-2.30-GitHub.zip.sha256
```

For the current development version, use **Code → Download ZIP** or clone the repository. Review the scripts before running them.

## Build the monitoring app

Quit any running copy of Boreal. From a fresh checkout, build and verify the app, then launch it.

```sh
./Source/build.sh
./Source/Tests/Universal.sh
open ./Source/build/Boreal.app
```

The build contains arm64 and x86_64 code. These commands leave cooling with macOS and install no system service. The build script refuses to overwrite an existing app. For a second build, pass a fresh output directory to the build script and the resulting app path to the verification script.

## Run the checks

```sh
./Source/test.sh
./Source/Tests/Activation.sh
./Source/Tests/Audit.sh
```

These checks exercise simulated sensors, cooling decisions, the interface and service approval. See [Contributing](../CONTRIBUTING.md#run-the-checks) for the scope of each test.

## Build the installer

Run the following from a clean checkout in a logged-in macOS desktop session.

```sh
./make-installer.sh
```

This builds the universal app and installer, checks the packages and writes the DMG and SHA-256 file to `build/`. Use a fresh output directory for each build. For a regular user installation, open the image, launch **Boreal Installer** and choose **Monitoring**.

The local build uses ad hoc signatures. It has no Apple Developer ID signature or Apple notarization. Leave macOS protections enabled. Read the [security notes](../SECURITY.md) and [fan control requirements](../CONTROL.md) before testing system packages.

[Back to Boreal](../README.md) | [User guide](guide.md)
