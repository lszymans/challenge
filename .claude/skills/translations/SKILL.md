---
name: translations
description: Add, edit, rename or remove UI translations in this project (using easy_localization). Use whenever user-facing text is added or changed, a hardcoded string should be localized, a translation is renamed or deleted, translations need to be checked for consistency, or supported languages for this app changes.
---

# Translations (easy_localization)

## Project setup

- Source of truth: `assets/translations/<locale>.json`. Every key must exist in **every** file.
- Generated (never edit by hand), in `lib/common/resource/l10n/`:
  - `codegen_loader.g.dart` - translations compiled into the app. The app loads strings through
    `CodegenLoader` (see `lib/common/app/app.dart`), so a JSON change is **not visible at runtime
    until this file is regenerated**.
  - `locale_keys.g.dart` - the `LocaleKeys` constants used in code.
- In Dart, `LocaleKeys` and the `context.tr()` / `context.plural()` extensions are both available via
  `import '<relative>/common/resource/resources.dart';` (it re-exports `easy_localization` and
  `l10n/locale_keys.g.dart`). Don't import `easy_localization` or `locale_keys.g.dart` directly in
  feature code.
- Supported locales live in `AppLocales` (`lib/common/resource/app_locales.dart`):
  `AppLocales.en` = `Locale('en', 'US')`, `AppLocales.pl` = `Locale('pl', 'PL')`. When calling
  `context.setLocale(...)`, pass `AppLocales.*` or an item of `context.supportedLocales` - a bare
  `Locale('en')` trips the `supportedLocales.contains(locale)` assertion.
- Language names shown in pickers come from `locale.nativeName` (endonyms such as `English`,
  `Polski`, intentionally not translated), and flags come from
  `CountryFlag.fromLanguageCode(locale.languageCode)` (`country_flags`). Never hardcode language names.
- `MaterialApp` must get `...GlobalMaterialLocalizations.delegates` from `material_ui` in addition to
  `context.localizationDelegates`. easy_localization only adds the `flutter_localizations`
  delegates, which don't cover `material_ui` widgets.

### Adding a new language

1. Create `assets/translations/<lang>-<COUNTRY>.json` containing **all** existing keys (copy an
   existing file and translate every value).
2. Add the locale to `AppLocales` (constant + `supported`) and its endonym to `nativeName`.
3. Add the language code to `CFBundleLocalizations` in `ios/Runner/Info.plist`.
4. Run `generate`, then `check`.

## Helper script

Always edit translations through the script: it updates all locale files at once, keeps key
order and formatting (2-space indent, UTF-8, trailing newline), and refuses to create a key that
is missing in some locale. Run it from the project root:

```bash
T="fvm dart run .claude/skills/translations/scripts/translations.dart"
$T list                       # every key, its LocaleKeys constant and values
$T get <key>
$T set <key> --value en-US="Text" --value pl-PL="Tekst" [--after <siblingKey>]
$T set <key> --json en-US='{"one":"...","other":"..."}' --json pl-PL='{...}'
$T rename <oldKey> <newKey>
$T remove <key> [<key> ...]
$T generate                   # runs both fvm easy_localization:generate commands
$T check                      # consistency + code usage audit, exit 1 on errors
```

The script is plain Dart (`scripts/translations.dart`, no extra packages), so it runs on the
project's pinned SDK through `fvm dart` - no other tool is needed.

`set` prints the exact Dart call to use for the key (with `namedArgs` / `args` / `plural`).

`generate` runs exactly:

```bash
fvm flutter pub run easy_localization:generate -S assets/translations -O lib/common/resource/l10n
fvm flutter pub run easy_localization:generate -S assets/translations -O lib/common/resource/l10n -o locale_keys.g.dart -f keys
```

## Workflow

1. **Inspect first.** `$T list`, and look for an existing key with the same meaning
   before adding a new one.
2. **Pick the key.**
   - lowerCamelCase, English, describes meaning rather than position: `signOut`, `errorPageNotFound`,
     `menuHome`. Follow the existing prefixes (`menu*`, `error*`).
   - Nested groups use dots: `auth.signIn` -> `{"auth": {"signIn": "..."}}` -> `LocaleKeys.auth_signIn`.
     The current files are flat, so keep it flat unless the user asks for grouping.
   - Never use `zero/one/two/few/many/other/male/female` as a key name - they are reserved for
     plural/gender forms.
3. **Write the values for every locale.**
   - If the user only gave one language, translate it into the others yourself (natural, UI-length
     text; Polish uses correct diacritics) and mention which translations you wrote.
   - **Choose the easy_localization feature that fits** instead of building strings in Dart.
     Never concatenate translations in code (`context.tr(a) + ' ' + context.tr(b)`) - word order differs
     between languages:

     | Need                                         | Feature                     | JSON                                               |
     |----------------------------------------------|-----------------------------|----------------------------------------------------|
     | Reuse another translation's text             | linked translation          | `"aboutApp": "About @:appName"`                    |
     | Reuse it with a different letter case        | linked + modifier           | `"emptyName": "Fill in your @.lower:fullName"`     |
     | Runtime value (name, date, amount)           | named args (preferred)      | `"greeting": "Hello {userName}"`                   |
     | Several runtime values, order is fixed       | positional args             | `"msg": "{} of {}"`                                |
     | Text depends on a number                     | plural                      | `{"one": "{} item", "other": "{} items"}`          |
     | Text depends on gender                       | gender                      | `{"male": "...", "female": "...", "other": "..."}` |

   - **Linked translations** (`@:key`) are resolved at runtime from the current locale. Use them
     whenever a text embeds another translation (the app name, a shared term), so the shared
     value only lives in one place and the call site stays a plain `context.tr(LocaleKeys.x)`.
     - Use the full dotted key for nested keys: `@:auth.signIn`.
     - Modifiers: `@.upper:key`, `@.lower:key`, `@.capitalize:key`.
     - The key pattern swallows a trailing `.`, so wrap the key in parentheses when punctuation
       follows: `"Welcome to @:(appName)."`.
     - Link only to plain-text keys (not plurals or gender), and avoid cycles. `check` validates
       both. Placeholders of the linked text still need their `namedArgs`/`args` at the call site.
   - Placeholders must match across locales (`check` compares them, following links):
     - named: `"greeting": "Hello {userName}"` -> `namedArgs: {'userName': user.name}`;
     - positional: `"Hello {}"` -> `args: [name]`.
   - Plurals are objects. Polish needs `one`, `few`, `many` and `other`; English needs `one` and
     `other` (optionally `zero`). `{}` inside a plural form is replaced with the count:
     ```json
     "itemsCount": {"zero": "No items", "one": "{} item", "other": "{} items"}
     "itemsCount": {"zero": "Brak elementów", "one": "{} element", "few": "{} elementy", "many": "{} elementów", "other": "{} elementu"}
     ```
   - Gender: `{"male": "...", "female": "...", "other": "..."}` -> `gender: 'female'`.
4. **Apply** with `set` / `rename` / `remove`.
5. **Regenerate** with `$T generate`. Always run it after any JSON change, even if only
   a value changed (`codegen_loader.g.dart` holds the values).
6. **Update the code.**
   - **Always translate through `BuildContext`: `context.tr(LocaleKeys.x)` /
     `context.plural(LocaleKeys.x, count)`.** It registers a dependency on the current
     localization, so the widget rebuilds when the user switches language.
     `LocaleKeys.x.tr()` (no context) reads a global and does **not** refresh widgets that
     Flutter skips while rebuilding (e.g. `const` children); this was verified in this project.
     `check` reports it as an error.
   - Use the generated constant, never a raw string key: `context.tr(LocaleKeys.signOut)`, not
     `context.tr('signOut')`.
   - `context` must be **below** `MaterialApp` (its `Localizations`). In `MaterialApp` itself use
     `onGenerateTitle: (context) => context.tr(LocaleKeys.appName)` instead of `title:`.
   - Pick the call that matches the value:

     | JSON value                      | Dart call                                                                                            |
     |---------------------------------|------------------------------------------------------------------------------------------------------|
     | `"Sign out"`                    | `context.tr(LocaleKeys.signOut)`                                                                     |
     | `"About @:appName"`             | `context.tr(LocaleKeys.aboutApp)` (link resolved automatically)                                      |
     | `"Hello {userName}"`            | `context.tr(LocaleKeys.greeting, namedArgs: {'userName': user.name})`                                |
     | `"Hello {}"`                    | `context.tr(LocaleKeys.hello, args: [user.name])`                                                    |
     | `{"one": "{} item", ...}`       | `context.plural(LocaleKeys.itemsCount, count)`                                                       |
     | plural, formatted number        | `context.plural(LocaleKeys.x, amount, format: NumberFormat.compact(locale: context.locale.toString()))` |
     | plural + named                  | `context.plural(LocaleKeys.x, count, namedArgs: {'name': name})`                                     |
     | `{"male": ..., "female": ...}`  | `context.tr(LocaleKeys.x, gender: gender)`                                                           |

   - `namedArgs` and `args` values must be `String`s. Format numbers and dates first.
   - Translate in `build` (or a callback that receives a context, like `itemBuilder`). Never
     store translated text in fields, `static`/top-level variables or ViewModels: it is
     evaluated once and won't follow locale changes. ViewModels expose state/enums, and the widget
     translates them.
   - If a helper needs text, pass it a `BuildContext` or the already translated `String`.
   - **Rename:** update every `LocaleKeys.oldKey` reference (`grep -rn "LocaleKeys.oldKey\b" lib`).
   - **Remove:** first make sure there are no references left
     (`grep -rn "LocaleKeys.<const>\b" lib`), then remove the key.
7. **Verify.**
   - `$T check` must report no `ERROR` lines. It flags missing keys, mismatched
     placeholders or plural/gender kinds between locales, broken or circular `@:` links,
     context-less `LocaleKeys.x.tr()`, `context.tr()` used on a plural (and vice versa), missing
     `namedArgs`/`args`, unknown `LocaleKeys` constants and
     generated files that are out of date (keys or values). `unused` warnings are informational.
   - `fvm dart analyze` on the touched Dart files.

## Report back

List the keys you added, changed or removed together with their values per locale, call out any
translations you wrote yourself, and list the Dart files you updated.
