# Star Stable Tracker

An iOS app (SwiftUI + SwiftData) for tracking which Star Stable collectibles and horse breeds you've found.

- Collections: Fallen Stars, Spiders, Miniature Donkeys, Toy Postcards, Horse Breeds
- Optional personal-use collections (see below): tack, clothes, accessories, pets, bags, horse decorations
- Filter by All / Missing / Have, search by name, area or location notes
- Light, dark or system appearance (gear menu)
- Export and import your progress as a JSON file (gear menu). Import only adds items; it never removes ticks.
- Progress is stored on the device only

## Build

Requires Xcode and [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`).

```
xcodegen generate
open StarStableTracker.xcodeproj
```

Pick a simulator and press Run. To run on a device, set your team under Signing & Capabilities and change the bundle ID in `project.yml`.

## Regenerating assets

```
python3 scripts/gen_catalog.py          # rebuilds StarStableTracker/catalog.json from the wiki
swift scripts/make_icon.swift StarStableTracker/Assets.xcassets/AppIcon.appiconset/AppIcon.png
```

## Optional: clothing, tack and other items (personal use only)

`python3 scripts/gen_ssodb.py` builds `StarStableTracker/ssodb_catalog.json` (about 9,800 items) from the
[Star Stable Database](https://ssodb.bplaced.net), a private fan site. Its author permits use in personal
projects, but the data is not open-licensed. The generated file is committed to this **private** repo for personal
use only: keep the repo private, and don't publish it (for example on a public GitHub Pages site) or ship it in a
build other people install without her permission. The app works without it (it just shows fewer collections).
Rebuild the Xcode project afterwards with `xcodegen generate`.

## Attribution

Catalogue data is derived from the [Star Stable Wiki](https://starstable.fandom.com), licensed under
[CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/). This is an unofficial fan project and is not
affiliated with Star Stable Entertainment.

## Running on a Mac

A native macOS target (`StarStableTrackerMac`) shares the same SwiftUI code. Build and install it with:

```sh
xcodegen generate
xcodebuild build -project StarStableTracker.xcodeproj -scheme StarStableTrackerMac -configuration Release \
  -destination 'platform=macOS' CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual CONFIGURATION_BUILD_DIR=/tmp/macbuild
cp -R "/tmp/macbuild/Star Stable Tracker.app" /Applications/
```

Progress is stored separately from the iPhone app; use Export/Import to move it between devices.
