# Star Stable Tracker

An iOS app (SwiftUI + SwiftData) for tracking which Star Stable collectibles and horse breeds you've found.

- Collections: Fallen Stars, Spiders, Miniature Donkeys, Toy Postcards, Horse Breeds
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

## Attribution

Catalogue data is derived from the [Star Stable Wiki](https://starstable.fandom.com), licensed under
[CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/). This is an unofficial fan project and is not
affiliated with Star Stable Entertainment.
