# challenge

Flutter project.

## Build Runner

fvm dart run build_runner build --delete-conflicting-outputs

fvm flutter pub run build_runner build --delete-conflicting-outputs

## Translations

fvm flutter pub run easy_localization:generate -S assets/translations -O lib/common/resource/l10n

fvm flutter pub run easy_localization:generate -S assets/translations -O lib/common/resource/l10n -o locale_keys.g.dart -f keys
