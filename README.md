# CalcDost

A notebook that calculates as you write, with 31 tools. Designed and developed by Ibtidaa Tech. Version 1.0.0+1.

- Notebook: named numbers, live links between lines, units, lakh and crore, everyday percent
- Folders, search, five templates
- Student, Scientist, Money, Everyday and Programmer tools
- Share as text, picture or PDF, with the working

## Run

```
flutter clean
flutter pub get
flutter analyze
flutter test
flutter run
```

## Release signing

Create `android/key.properties` with `storeFile`, `storePassword`, `keyAlias` and `keyPassword`. The build uses it when it exists and the debug key when it does not. Never commit that file or the keystore.

## Update lock

When Google Play has a newer version, the app reminds once a day for 7 days and then locks until it is updated. The number of days is `kUpdateGraceDays` in `lib/kit/update_rule.dart`. With no internet the app opens normally.

To see the screens on a test build:

```
flutter run --dart-define=UPDATE_DEMO=remind
flutter run --dart-define=UPDATE_DEMO=lock
```

## Data sources

Weather: MET Norway, CC BY 4.0. Place name: BigDataCloud. Font: Figtree, SIL Open Font License 1.1.

`store/icon-512.png` is the Play Store icon.

## Licence

© 2026 Ibtidaa Tech. All rights reserved. The code is here to read. To use, copy or change it, ask ibtidaatech@gmail.com
first. Parts made by others keep their own licences. See [LICENSE](LICENSE).
