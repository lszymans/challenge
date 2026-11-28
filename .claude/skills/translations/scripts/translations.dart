// Manage easy_localization translation files for this project.
//
// Run from the project root:
//
//   fvm dart run .claude/skills/translations/scripts/translations.dart list
//   fvm dart run .claude/skills/translations/scripts/translations.dart get <key>
//   fvm dart run .claude/skills/translations/scripts/translations.dart set <key> --value en-US="Text" --value pl-PL="Tekst" [--after <key>]
//   fvm dart run .claude/skills/translations/scripts/translations.dart set <key> --json en-US='{"one":"{} item","other":"{} items"}' ...
//   fvm dart run .claude/skills/translations/scripts/translations.dart rename <oldKey> <newKey>
//   fvm dart run .claude/skills/translations/scripts/translations.dart remove <key> [<key> ...]
//   fvm dart run .claude/skills/translations/scripts/translations.dart check
//   fvm dart run .claude/skills/translations/scripts/translations.dart generate
//
// Keys use dot notation for nesting: `auth.signIn` -> {"auth": {"signIn": ...}}
// and is exposed in code as `LocaleKeys.auth_signIn`.
//
// Uses only dart:core / dart:io / dart:convert, so it needs no extra dependencies.

import 'dart:convert';
import 'dart:io';
import 'dart:math' show max;

const translationsDir = 'assets/translations';
const l10nOutDir = 'lib/common/resource/l10n';
const libDir = 'lib';

const preserved = {'zero', 'one', 'two', 'few', 'many', 'other', 'male', 'female'};
const pluralForms = {'zero', 'one', 'two', 'few', 'many', 'other'};
const genderForms = {'male', 'female', 'other'};
const linkModifiers = {'upper', 'lower', 'capitalize'};

final namedArgRe = RegExp(r'\{([A-Za-z_][A-Za-z0-9_]*)\}');
final positionalArgRe = RegExp(r'\{\}');
final keySegmentRe = RegExp(r'^[a-z][A-Za-z0-9]*$');

// Same pattern easy_localization uses: @:key, @.modifier:key, @:(key)
final linkRe = RegExp(r'@(?:\.([a-z]+))?:([\w\-|.]+|\([\w\-|.]+\))');

typedef Json = Map<String, dynamic>;

// ---------------------------------------------------------------------------
// Output and errors
// ---------------------------------------------------------------------------

void out(Object? line) => stdout.writeln(line);

Never die(String message) {
  stderr.writeln('error: $message');
  exit(1);
}

Never usage() {
  stderr.writeln(
    'usage: translations.dart <list | get KEY | set KEY --value LOCALE=TEXT | --json LOCALE=JSON '
    '[--after KEY] | rename OLD NEW | remove KEY... | check | generate>',
  );
  exit(2);
}

// ---------------------------------------------------------------------------
// File IO
// ---------------------------------------------------------------------------

Map<String, File> localeFiles() {
  final dir = Directory(translationsDir);
  if (!dir.existsSync()) die('$translationsDir not found - run from the project root');
  final files = dir
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.json'))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  if (files.isEmpty) die('no *.json files in $translationsDir');
  return {
    for (final f in files)
      f.uri.pathSegments.last.replaceFirst(RegExp(r'\.json$'), ''): f,
  };
}

Json loadJson(File file) => jsonDecode(file.readAsStringSync()) as Json;

void saveJson(File file, Json data) {
  // Two-space indent, UTF-8 (no \u escapes for Polish letters), trailing newline.
  file.writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(data)}\n');
}

Map<String, Json> loadAll() =>
    {for (final e in localeFiles().entries) e.key: loadJson(e.value)};

void saveAll(Map<String, Json> data) {
  final files = localeFiles();
  for (final e in data.entries) {
    saveJson(files[e.key]!, e.value);
  }
}

// ---------------------------------------------------------------------------
// Key helpers
// ---------------------------------------------------------------------------

List<String> validateKey(String key) {
  final parts = key.split('.');
  for (final part in parts) {
    if (!keySegmentRe.hasMatch(part)) {
      die("invalid key segment '$part' in '$key' - use lowerCamelCase");
    }
    if (preserved.contains(part)) die("'$part' is reserved for plural/gender forms");
  }
  return parts;
}

Object? getNode(Json data, List<String> parts) {
  Object? node = data;
  for (final part in parts) {
    if (node is! Map || !node.containsKey(part)) return null;
    node = node[part];
  }
  return node;
}

void setNode(Json data, List<String> parts, Object? value, String? after) {
  var node = data;
  for (final part in parts.sublist(0, parts.length - 1)) {
    final child = node[part];
    if (child == null) {
      final created = <String, dynamic>{};
      node[part] = created;
      node = created;
    } else if (!isGroup(child)) {
      die("'$part' is a translation, cannot nest keys under it");
    } else {
      node = child as Json;
    }
  }
  final leaf = parts.last;
  if (node.containsKey(leaf) || after == null) {
    node[leaf] = value;
    return;
  }
  final afterLeaf = after.split('.').last;
  if (!node.containsKey(afterLeaf)) {
    die("--after key '$after' not found next to '${parts.join('.')}'");
  }
  final items = node.entries.toList();
  node.clear();
  for (final e in items) {
    node[e.key] = e.value;
    if (e.key == afterLeaf) node[leaf] = value;
  }
}

bool removeNode(Json data, List<String> parts) {
  final parents = <Json>[data];
  for (final part in parts.sublist(0, parts.length - 1)) {
    final child = parents.last[part];
    if (child is! Json) return false;
    parents.add(child);
  }
  final leaf = parts.last;
  if (!parents.last.containsKey(leaf)) return false;
  parents.last.remove(leaf);
  // Drop empty parent groups.
  for (var i = parents.length - 1; i > 0; i--) {
    if (parents[i].isEmpty) parents[i - 1].remove(parts[i - 1]);
  }
  return true;
}

/// A nested group of keys (not a plural/gender translation).
bool isGroup(Object? node) => node is Map && !node.keys.any(preserved.contains);

/// Map of dotted key -> translation (String or plural/gender Map).
Map<String, Object?> flatten(Json data, [String prefix = '']) {
  final out = <String, Object?>{};
  data.forEach((key, value) {
    final full = prefix.isEmpty ? key : '$prefix.$key';
    if (isGroup(value)) {
      out.addAll(flatten(value as Json, full));
    } else {
      out[full] = value;
    }
  });
  return out;
}

Set<String> allKeys(Map<String, Map<String, Object?>> flat) {
  final keys = <String>{};
  for (final f in flat.values) {
    keys.addAll(f.keys);
  }
  return keys;
}

String dartConst(String key) => key.replaceAll('.', '_');

String kind(Object? value) {
  if (value is String) return 'text';
  if (value is Map) {
    final keys = value.keys.map((k) => k.toString()).toSet();
    if (keys.every(genderForms.contains) &&
        (keys.contains('male') || keys.contains('female'))) {
      return 'gender';
    }
    if (keys.every(pluralForms.contains)) return 'plural';
    return 'mixed';
  }
  return value.runtimeType.toString();
}

List<String> textsOf(Object? value) {
  if (value is String) return [value];
  if (value is Map) return value.values.whereType<String>().toList();
  return [];
}

String stripParens(String s) => s.replaceAll(RegExp(r'^[()]+|[()]+$'), '');

/// (modifier, target key) for every linked translation in [text].
List<(String?, String)> links(String text) => [
      for (final m in linkRe.allMatches(text)) (m.group(1), stripParens(m.group(2)!)),
    ];

/// Named args and max positional `{}` count, following @:links when [flat] is given.
(Set<String>, int) placeholders(
  Object? value, [
  Map<String, Object?>? flat,
  Set<String> seen = const <String>{},
]) {
  final named = <String>{};
  var positional = 0;
  for (final text in textsOf(value)) {
    named.addAll(namedArgRe.allMatches(text).map((m) => m.group(1)!));
    var count = positionalArgRe.allMatches(text).length;
    if (flat != null) {
      for (final (_, target) in links(text)) {
        if (seen.contains(target) || !flat.containsKey(target)) continue;
        final (n, p) = placeholders(flat[target], flat, {...seen, target});
        named.addAll(n);
        count += p;
      }
    }
    positional = max(positional, count);
  }
  return (named, positional);
}

String usageHint(String key, Object? value, [Map<String, Object?>? flat]) {
  final constName = 'LocaleKeys.${dartConst(key)}';
  final (named, positional) = placeholders(value, flat);
  final k = kind(value);
  final sortedNamed = named.toList()..sort();
  final namedPart = sortedNamed.isEmpty
      ? ''
      : 'namedArgs: {${sortedNamed.map((n) => "'$n': $n").join(', ')}}';
  var argsPart = positional > 0 ? 'args: [${List.filled(positional, 'value').join(', ')}]' : '';
  if (k == 'plural') {
    if (positional == 1) argsPart = ''; // the single {} is replaced with the count
    final parts = [constName, 'count', argsPart, namedPart].where((p) => p.isNotEmpty);
    return 'context.plural(${parts.join(', ')})';
  }
  final genderPart = k == 'gender' ? 'gender: gender' : '';
  final parts = [constName, genderPart, argsPart, namedPart].where((p) => p.isNotEmpty);
  return 'context.tr(${parts.join(', ')})';
}

bool deepEquals(Object? a, Object? b) {
  if (a is Map && b is Map) {
    if (a.length != b.length) return false;
    for (final e in a.entries) {
      if (!b.containsKey(e.key) || !deepEquals(e.value, b[e.key])) return false;
    }
    return true;
  }
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!deepEquals(a[i], b[i])) return false;
    }
    return true;
  }
  return a == b;
}

// ---------------------------------------------------------------------------
// Commands
// ---------------------------------------------------------------------------

class Args {
  final positionals = <String>[];
  final values = <String>[];
  final jsonValues = <String>[];
  String? after;
}

Args parseArgs(List<String> tokens) {
  final args = Args();
  for (var i = 0; i < tokens.length; i++) {
    final token = tokens[i];
    if (!token.startsWith('--')) {
      args.positionals.add(token);
      continue;
    }
    final eq = token.indexOf('=');
    final name = eq < 0 ? token : token.substring(0, eq);
    final String value;
    if (eq >= 0) {
      value = token.substring(eq + 1);
    } else {
      if (i + 1 >= tokens.length) die('$name needs a value');
      value = tokens[++i];
    }
    switch (name) {
      case '--value':
        args.values.add(value);
      case '--json':
        args.jsonValues.add(value);
      case '--after':
        args.after = value;
      default:
        die('unknown option $name');
    }
  }
  return args;
}

void expectPositionals(Args args, {required int min, int? max}) {
  final n = args.positionals.length;
  if (n < min || (max != null && n > max)) usage();
}

Map<String, Object?> parseAssignments(
  List<String> items, {
  required bool asJson,
  required List<String> locales,
}) {
  final result = <String, Object?>{};
  for (final item in items) {
    final eq = item.indexOf('=');
    if (eq < 0) die("expected LOCALE=VALUE, got '$item'");
    final locale = item.substring(0, eq);
    final raw = item.substring(eq + 1);
    if (!locales.contains(locale)) {
      die("unknown locale '$locale' (available: ${locales.join(', ')})");
    }
    if (!asJson) {
      result[locale] = raw;
      continue;
    }
    final Object? parsed;
    try {
      parsed = jsonDecode(raw);
    } on FormatException catch (e) {
      die('invalid JSON for $locale: ${e.message}');
    }
    if (parsed is! Json || !{'plural', 'gender'}.contains(kind(parsed))) {
      die('JSON for $locale must be a plural/gender object');
    }
    result[locale] = parsed;
  }
  return result;
}

void cmdList() {
  final data = loadAll();
  final locales = data.keys.toList();
  final flat = {for (final e in data.entries) e.key: flatten(e.value)};
  for (final key in allKeys(flat)) {
    out('$key  ->  LocaleKeys.${dartConst(key)}');
    for (final loc in locales) {
      out('    $loc: ${jsonEncode(flat[loc]![key])}');
    }
  }
}

void cmdGet(String key) {
  final parts = validateKey(key);
  for (final e in loadAll().entries) {
    out('${e.key}: ${jsonEncode(getNode(e.value, parts))}');
  }
}

void cmdSet(Args args) {
  final key = args.positionals.single;
  final parts = validateKey(key);
  final data = loadAll();
  final locales = data.keys.toList();
  final values = parseAssignments(args.values, asJson: false, locales: locales)
    ..addAll(parseAssignments(args.jsonValues, asJson: true, locales: locales));

  final missing = [
    for (final loc in locales)
      if (!values.containsKey(loc) && getNode(data[loc]!, parts) == null) loc,
  ];
  if (missing.isNotEmpty) {
    die('new key needs a value for every locale, missing: ${missing.join(', ')}');
  }
  if (values.isEmpty) die('nothing to set - pass --value or --json');

  for (final e in values.entries) {
    setNode(data[e.key]!, parts, e.value, args.after);
  }
  saveAll(data);
  final finalValue = getNode(data[locales.first]!, parts);
  out("set '$key' in ${values.keys.join(', ')}");
  out('usage: ${usageHint(key, finalValue, flatten(data[locales.first]!))}');
}

void cmdRename(String oldKey, String newKey) {
  final oldParts = validateKey(oldKey);
  final newParts = validateKey(newKey);
  final data = loadAll();
  for (final e in data.entries) {
    if (getNode(e.value, oldParts) == null) die("'$oldKey' not found in ${e.key}");
    if (getNode(e.value, newParts) != null) die("'$newKey' already exists in ${e.key}");
  }
  final sameGroup = oldParts.sublist(0, oldParts.length - 1).join('.') ==
      newParts.sublist(0, newParts.length - 1).join('.');
  for (final d in data.values) {
    final value = getNode(d, oldParts);
    setNode(d, newParts, value, sameGroup ? oldKey : null);
    removeNode(d, oldParts);
  }
  saveAll(data);
  out('renamed LocaleKeys.${dartConst(oldKey)} -> LocaleKeys.${dartConst(newKey)}');
}

void cmdRemove(List<String> keys) {
  final data = loadAll();
  for (final key in keys) {
    final parts = validateKey(key);
    final removed = [
      for (final e in data.entries)
        if (removeNode(e.value, parts)) e.key,
    ];
    if (removed.isEmpty) die("'$key' not found in any locale");
    out("removed '$key' from ${removed.join(', ')}");
  }
  saveAll(data);
}

bool hasLinkCycle(String key, Map<String, Object?> flat, [List<String> path = const []]) {
  if (path.contains(key)) return true;
  for (final text in textsOf(flat[key])) {
    for (final (_, target) in links(text)) {
      if (flat.containsKey(target) && hasLinkCycle(target, flat, [...path, key])) {
        return true;
      }
    }
  }
  return false;
}

List<File> dartSources() => Directory(libDir)
    .listSync(recursive: true)
    .whereType<File>()
    .where((f) => f.path.endsWith('.dart') && !f.path.endsWith('.g.dart'))
    .toList();

void cmdCheck() {
  final data = loadAll();
  final locales = data.keys.toList();
  final flat = {for (final e in data.entries) e.key: flatten(e.value)};
  final keys = allKeys(flat).toList();
  final problems = <String>[];
  final warnings = <String>[];

  // 1. Consistency between locale files.
  for (final key in keys) {
    final present = <String, Object?>{
      for (final loc in locales)
        if (flat[loc]!.containsKey(key)) loc: flat[loc]![key],
    };
    for (final loc in locales) {
      if (!present.containsKey(loc)) problems.add('missing  $key in $loc');
    }
    final kinds = {for (final e in present.entries) e.key: kind(e.value)};
    if (kinds.values.toSet().length > 1) {
      problems.add('kind     $key differs between locales: $kinds');
    }
    final named = {
      for (final e in present.entries)
        e.key: (placeholders(e.value, flat[e.key]).$1.toList()..sort()).join(', '),
    };
    if (named.values.toSet().length > 1) {
      problems.add('args     $key has different {named} args: $named');
    }
    final positional = {
      for (final e in present.entries) e.key: placeholders(e.value, flat[e.key]).$2,
    };
    if (positional.values.toSet().length > 1) {
      problems.add('args     $key has different {} counts: $positional');
    }
    for (final e in present.entries) {
      final loc = e.key;
      final v = e.value;
      if (v is String && v.trim().isEmpty) warnings.add('empty    $key in $loc');
      if (v is Map && kind(v) == 'plural' && !v.containsKey('other')) {
        problems.add("plural   $key in $loc has no 'other' form");
      }
      for (final text in textsOf(v)) {
        for (final (modifier, target) in links(text)) {
          if (modifier != null && !linkModifiers.contains(modifier)) {
            problems.add("link     $key in $loc: unknown modifier '@.$modifier:'");
          }
          if (!flat[loc]!.containsKey(target)) {
            var hint = '';
            final bare = target.replaceAll(RegExp(r'\.+$'), '');
            if (flat[loc]!.containsKey(bare)) {
              hint = ' - write @:($bare) when followed by a dot';
            }
            problems.add("link     $key in $loc: '@:$target' does not exist$hint");
          } else if (kind(flat[loc]![target]) != 'text') {
            problems.add("link     $key in $loc: '@:$target' must link to a plain text key");
          }
        }
      }
      if (hasLinkCycle(key, flat[loc]!)) {
        problems.add('link     $key in $loc: circular @:link');
      }
    }
  }

  // 2. Usage in code.
  final reference = flat[locales.first]!;
  final consts = {for (final k in keys) dartConst(k): k};
  final anyRefRe = RegExp(r'LocaleKeys\.([A-Za-z0-9_]+)');
  // Up to two levels of nested parentheses inside the call arguments.
  const argsPattern = r'([^()]*(?:\([^()]*(?:\([^()]*\)[^()]*)*\)[^()]*)*)';
  final callRe = RegExp(
    r'\b(\w+)\s*\.\s*(tr|plural)\s*\(\s*LocaleKeys\.([A-Za-z0-9_]+)' + argsPattern + r'\)',
  );
  final legacyRe = RegExp(r'LocaleKeys\.([A-Za-z0-9_]+)\s*\.\s*(tr|plural)\s*\(');
  final used = <String>{};
  for (final file in dartSources()) {
    final text = file.readAsStringSync();
    String whereOf(int pos) =>
        '${file.path}:${'\n'.allMatches(text.substring(0, pos)).length + 1}';

    for (final m in anyRefRe.allMatches(text)) {
      final name = m.group(1)!;
      if (!consts.containsKey(name)) {
        problems.add('unknown  LocaleKeys.$name at ${whereOf(m.start)}');
      } else {
        used.add(name);
      }
    }

    for (final m in legacyRe.allMatches(text)) {
      final name = m.group(1)!;
      final method = m.group(2)!;
      problems.add(
        'call     ${whereOf(m.start)}: LocaleKeys.$name.$method() does not rebuild on'
        ' locale change - use context.$method(LocaleKeys.$name, ...)',
      );
    }

    for (final m in callRe.allMatches(text)) {
      final method = m.group(2)!;
      final name = m.group(3)!;
      final callArgs = m.group(4) ?? '';
      final where = whereOf(m.start);
      if (!consts.containsKey(name)) continue;
      final key = consts[name]!;
      final value = reference[key];
      if (value == null) continue;

      final (named, positional) = placeholders(value, reference);
      final k = kind(value);
      if (k == 'plural' && method != 'plural') {
        problems.add("call     $where: '$key' is a plural - use context.plural()");
      }
      if (k != 'plural' && method == 'plural') {
        problems.add("call     $where: '$key' is not a plural - use context.tr()");
      }
      if (k == 'gender' && !callArgs.contains('gender:')) {
        problems.add("call     $where: '$key' is a gender key - pass gender:");
      }
      if (named.isNotEmpty && !callArgs.contains('namedArgs')) {
        final sorted = named.toList()..sort();
        problems.add(
          "call     $where: '$key' needs namedArgs $sorted - ${usageHint(key, value, reference)}",
        );
      }
      if (positional > 0 && !callArgs.replaceAll('namedArgs', '').contains('args')) {
        if (!(k == 'plural' && positional == 1)) {
          problems.add("call     $where: '$key' needs args ($positional x {})");
        }
      }
      if (named.isEmpty && callArgs.contains('namedArgs')) {
        warnings.add("call     $where: '$key' has no {named} placeholders");
      }
    }
  }

  for (final e in consts.entries) {
    if (!used.contains(e.key)) warnings.add('unused   ${e.value} (LocaleKeys.${e.key})');
  }

  // 3. Generated files up to date.
  final keysFile = File('$l10nOutDir/locale_keys.g.dart');
  if (keysFile.existsSync()) {
    final generated = RegExp(r'static const (\w+) =')
        .allMatches(keysFile.readAsStringSync())
        .map((m) => m.group(1)!)
        .toSet();
    final expected = <String>{};
    for (final key in keys) {
      final parts = key.split('.');
      for (var i = 1; i <= parts.length; i++) {
        expected.add(parts.sublist(0, i).join('_'));
      }
    }
    if (generated.length != expected.length || !generated.containsAll(expected)) {
      problems.add('stale    locale_keys.g.dart is out of date - run `generate`');
    }
  } else {
    problems.add('stale    ${keysFile.path} missing - run `generate`');
  }

  final loaderFile = File('$l10nOutDir/codegen_loader.g.dart');
  if (loaderFile.existsSync()) {
    // The loader embeds the values, so compare what it holds with the JSON files.
    final loader = loaderFile.readAsStringSync();
    for (final e in data.entries) {
      final loc = e.key;
      final constName = '_${loc.replaceAll('-', '_')}';
      final match = RegExp(
        r'static const Map<String,\s*dynamic> '
        '$constName'
        r' = (\{.*?\n\});',
        dotAll: true,
      ).firstMatch(loader);
      Object? embedded;
      if (match != null) {
        try {
          embedded = jsonDecode(match.group(1)!);
        } on FormatException {
          embedded = null;
        }
      }
      if (!deepEquals(embedded, e.value)) {
        problems.add('stale    codegen_loader.g.dart has outdated $loc values - run `generate`');
      }
    }
  } else {
    problems.add('stale    ${loaderFile.path} missing - run `generate`');
  }

  for (final p in problems) {
    out('ERROR   $p');
  }
  for (final w in warnings) {
    out('WARN    $w');
  }
  if (problems.isEmpty && warnings.isEmpty) out('OK - translations are consistent');
  exit(problems.isEmpty ? 0 : 1);
}

Future<void> cmdGenerate() async {
  final commands = [
    [
      'fvm', 'flutter', 'pub', 'run', 'easy_localization:generate',
      '-S', translationsDir, '-O', l10nOutDir,
    ],
    [
      'fvm', 'flutter', 'pub', 'run', 'easy_localization:generate',
      '-S', translationsDir, '-O', l10nOutDir, '-o', 'locale_keys.g.dart', '-f', 'keys',
    ],
  ];
  for (final command in commands) {
    out('\$ ${command.join(' ')}');
    final process = await Process.start(
      command.first,
      command.sublist(1),
      mode: ProcessStartMode.inheritStdio,
    );
    final code = await process.exitCode;
    if (code != 0) exit(code);
  }
}

Future<void> main(List<String> argv) async {
  if (argv.isEmpty) usage();
  final command = argv.first;
  final args = parseArgs(argv.sublist(1));
  switch (command) {
    case 'list':
      expectPositionals(args, min: 0, max: 0);
      cmdList();
    case 'get':
      expectPositionals(args, min: 1, max: 1);
      cmdGet(args.positionals.single);
    case 'set':
      expectPositionals(args, min: 1, max: 1);
      cmdSet(args);
    case 'rename':
      expectPositionals(args, min: 2, max: 2);
      cmdRename(args.positionals[0], args.positionals[1]);
    case 'remove':
      expectPositionals(args, min: 1);
      cmdRemove(args.positionals);
    case 'check':
      expectPositionals(args, min: 0, max: 0);
      cmdCheck();
    case 'generate':
      expectPositionals(args, min: 0, max: 0);
      await cmdGenerate();
    default:
      usage();
  }
}
