import 'dart:io';

/// Package name used to resolve `package:nasab/...` URIs.
const String nasabPackageName = 'nasab';

/// Only these generated libraries are exempt from directive analysis.
///
/// They are still classified by path when another library imports them, so a
/// feature cannot use a generated database file to bypass the boundary rule.
/// No other file is exempt and generated files are never edited by hand.
const List<String> generatedFilePatterns = <String>[
  '*.g.dart',
  '*.freezed.dart',
  '*.mocks.dart',
  'l10n/app_localizations*.dart',
];

/// Layers defined by `docs/Architecture.md`.
enum LibraryLayer {
  core,
  domain,
  application,
  data,
  platform,
  shared,
  features,
  l10n,
  app,
  main,
  unclassified,
}

/// Classifies one path relative to `lib/` (for example `domain/family/x.dart`).
LibraryLocation classifyLibrary(String libRelativePath) {
  final String path = _normalizeSourcePath(libRelativePath);
  if (path == 'main.dart') {
    return LibraryLocation(path: path, layer: LibraryLayer.main);
  }
  final List<String> parts = path.split('/');
  if (parts.length < 2) {
    return LibraryLocation(path: path, layer: LibraryLayer.unclassified);
  }
  switch (parts.first) {
    case 'core':
      return LibraryLocation(path: path, layer: LibraryLayer.core);
    case 'domain':
      return LibraryLocation(path: path, layer: LibraryLayer.domain);
    case 'application':
      return LibraryLocation(path: path, layer: LibraryLayer.application);
    case 'data':
      return LibraryLocation(path: path, layer: LibraryLayer.data);
    case 'platform':
      return LibraryLocation(path: path, layer: LibraryLayer.platform);
    case 'shared':
      return LibraryLocation(path: path, layer: LibraryLayer.shared);
    case 'l10n':
      return LibraryLocation(path: path, layer: LibraryLayer.l10n);
    case 'app':
      return LibraryLocation(path: path, layer: LibraryLayer.app);
    case 'features':
      if (parts.length >= 3 && parts[1].isNotEmpty) {
        return LibraryLocation(
          path: path,
          layer: LibraryLayer.features,
          feature: parts[1],
        );
      }
      return LibraryLocation(path: path, layer: LibraryLayer.unclassified);
    default:
      return LibraryLocation(path: path, layer: LibraryLayer.unclassified);
  }
}

/// Whether [path] matches the explicit generated-file exemption list.
bool isGeneratedLibrary(String path) {
  final String normalized = _normalizeSourcePath(path);
  if (normalized.endsWith('.g.dart') ||
      normalized.endsWith('.freezed.dart') ||
      normalized.endsWith('.mocks.dart')) {
    return true;
  }
  return RegExp(r'^l10n/app_localizations[^/]*\.dart$').hasMatch(normalized);
}

/// A library location inside the project's `lib/` tree.
class LibraryLocation {
  const LibraryLocation({
    required this.path,
    required this.layer,
    this.feature,
  });

  /// POSIX path relative to `lib/`.
  final String path;
  final LibraryLayer layer;

  /// Immediate folder under `features/` when [layer] is [LibraryLayer.features].
  final String? feature;

  bool get isPureDartLayer =>
      layer == LibraryLayer.core ||
      layer == LibraryLayer.domain ||
      layer == LibraryLayer.application;

  String get label =>
      layer == LibraryLayer.features ? 'features/$feature' : layer.name;
}

/// One detected import-boundary violation with a readable chain.
class ImportViolation {
  const ImportViolation({
    required this.source,
    required this.uri,
    required this.rule,
    required this.chain,
    required this.message,
    required this.line,
  });

  /// Library relative to `lib/` whose directive triggered the violation.
  final String source;

  /// Directive URI that triggered the violation, or `(path)` for file rules.
  final String uri;

  /// Machine rule id such as `layer-boundary` or `export-chain`.
  final String rule;

  /// Dependency chain `[importer, ..., offending library]`.
  final List<String> chain;
  final String message;
  final int line;

  @override
  String toString() => '$rule($source:$line): $message [${chain.join(' -> ')}]';
}

/// Result of scanning a set of libraries under `lib/`.
class ImportBoundaryReport {
  const ImportBoundaryReport({
    required this.scannedFiles,
    required this.exemptGeneratedFiles,
    required this.violations,
  });

  final List<String> scannedFiles;
  final List<String> exemptGeneratedFiles;
  final List<ImportViolation> violations;

  bool get passes => violations.isEmpty;

  List<ImportViolation> violationsFor(String source) => violations
      .where((ImportViolation violation) => violation.source == source)
      .toList();
}

/// Scans the real `lib/` directory on disk.
ImportBoundaryReport analyzeLibDirectory(
  Directory libDirectory, {
  String packageName = nasabPackageName,
}) {
  if (!libDirectory.existsSync()) {
    throw ArgumentError.value(
      libDirectory.path,
      'libDirectory',
      'lib directory does not exist',
    );
  }
  final String rootPath = libDirectory.absolute.path;
  final String prefix = rootPath.endsWith(Platform.pathSeparator)
      ? rootPath
      : '$rootPath${Platform.pathSeparator}';
  final Map<String, String> sources = <String, String>{};
  for (final FileSystemEntity entity in libDirectory.listSync(
    recursive: true,
    followLinks: false,
  )) {
    if (entity is! File || !entity.path.endsWith('.dart')) {
      continue;
    }
    final String absolutePath = entity.absolute.path;
    if (!absolutePath.startsWith(prefix)) {
      continue;
    }
    final String relative = absolutePath
        .substring(prefix.length)
        .replaceAll(r'\', '/');
    sources[relative] = entity.readAsStringSync();
  }
  return analyzeLibrarySources(sources, packageName: packageName);
}

/// Scans an in-memory map of `lib/`-relative paths to Dart source text.
///
/// Keys use POSIX separators, for example
/// `features/tree/view/tree_screen.dart`.
ImportBoundaryReport analyzeLibrarySources(
  Map<String, String> sources, {
  String packageName = nasabPackageName,
}) {
  final Map<String, String> normalized = <String, String>{};
  for (final MapEntry<String, String> entry in sources.entries) {
    final String path = _normalizeSourcePath(entry.key);
    if (normalized.containsKey(path)) {
      throw ArgumentError('Duplicate library path: $path');
    }
    normalized[path] = entry.value;
  }

  final List<String> paths = normalized.keys.toList()..sort();
  final Map<String, LibraryLocation> locations = <String, LibraryLocation>{
    for (final String path in paths) path: classifyLibrary(path),
  };
  final Set<String> projectPaths = normalized.keys.toSet();
  final List<ImportViolation> violations = <ImportViolation>[];
  final List<String> scannedFiles = <String>[];
  final List<String> exemptGeneratedFiles = <String>[];

  for (final String path in paths) {
    final LibraryLocation location = locations[path]!;
    if (isGeneratedLibrary(path)) {
      exemptGeneratedFiles.add(path);
    } else {
      scannedFiles.add(path);
    }
    if (location.layer == LibraryLayer.unclassified) {
      violations.add(
        ImportViolation(
          source: path,
          uri: '(path)',
          rule: 'unclassified-library',
          chain: <String>[path],
          message:
              'Library "$path" is outside the layers defined in '
              'docs/Architecture.md',
          line: 1,
        ),
      );
    }
  }

  final Map<String, List<_Directive>> directivesByPath =
      <String, List<_Directive>>{};
  final Map<String, List<_ResolvedRef>> resolvedExportsByPath =
      <String, List<_ResolvedRef>>{};
  for (final String path in scannedFiles) {
    final List<_Directive> directives = _extractDirectives(normalized[path]!);
    directivesByPath[path] = directives;
    resolvedExportsByPath[path] = <_ResolvedRef>[
      for (final _Directive directive in directives)
        if (directive.kind == _DirectiveKind.export)
          _resolve(path, directive.uri, projectPaths, packageName),
    ];
  }

  for (final String path in scannedFiles) {
    final LibraryLocation from = locations[path]!;
    if (from.layer == LibraryLayer.unclassified) {
      continue;
    }
    for (final _Directive directive in directivesByPath[path]!) {
      final String uri = directive.uri;
      final _ResolvedRef reference = _resolve(
        path,
        uri,
        projectPaths,
        packageName,
      );
      if (reference.kind == _RefKind.error) {
        violations.add(
          ImportViolation(
            source: path,
            uri: uri,
            rule: reference.rule!,
            chain: <String>[path, uri],
            message: reference.message!,
            line: directive.line,
          ),
        );
        continue;
      }
      if (reference.kind == _RefKind.project) {
        final String targetPath = reference.projectPath!;
        final LibraryLocation target = locations[targetPath]!;
        if (!_allowsProjectLayer(from, target)) {
          violations.add(
            ImportViolation(
              source: path,
              uri: uri,
              rule: 'layer-boundary',
              chain: <String>[path, targetPath],
              message:
                  '${from.label} may not ${directive.kind.name} '
                  '${target.label} ($targetPath)',
              line: directive.line,
            ),
          );
          continue;
        }
        final Set<String> visited = <String>{targetPath};
        _checkExportClosure(
          originalFrom: from,
          originalSource: path,
          originalUri: uri,
          originalLine: directive.line,
          currentPath: targetPath,
          chain: <String>[path, targetPath],
          visited: visited,
          locations: locations,
          resolvedExportsByPath: resolvedExportsByPath,
          violations: violations,
        );
      } else {
        final String? externalMessage = _externalViolation(from, reference);
        if (externalMessage != null) {
          violations.add(
            ImportViolation(
              source: path,
              uri: uri,
              rule: 'external-dependency',
              chain: <String>[path, uri],
              message: externalMessage,
              line: directive.line,
            ),
          );
        }
      }
    }
  }

  return ImportBoundaryReport(
    scannedFiles: List<String>.unmodifiable(scannedFiles),
    exemptGeneratedFiles: List<String>.unmodifiable(exemptGeneratedFiles),
    violations: List<ImportViolation>.unmodifiable(violations),
  );
}

void _checkExportClosure({
  required LibraryLocation originalFrom,
  required String originalSource,
  required String originalUri,
  required int originalLine,
  required String currentPath,
  required List<String> chain,
  required Set<String> visited,
  required Map<String, LibraryLocation> locations,
  required Map<String, List<_ResolvedRef>> resolvedExportsByPath,
  required List<ImportViolation> violations,
}) {
  final List<_ResolvedRef> exportedRefs =
      resolvedExportsByPath[currentPath] ?? const <_ResolvedRef>[];
  for (final _ResolvedRef exported in exportedRefs) {
    if (exported.kind == _RefKind.error) {
      // The broken export is reported when its own library is scanned.
      continue;
    }
    if (exported.kind == _RefKind.project) {
      final String exportedPath = exported.projectPath!;
      if (!visited.add(exportedPath)) {
        continue;
      }
      final LibraryLocation exportedLocation = locations[exportedPath]!;
      if (!_allowsProjectLayer(originalFrom, exportedLocation)) {
        violations.add(
          ImportViolation(
            source: originalSource,
            uri: originalUri,
            rule: 'export-chain',
            chain: <String>[...chain, exportedPath],
            message:
                '${originalFrom.label} may not depend on '
                '${exportedLocation.label} ($exportedPath) re-exported by '
                '$currentPath',
            line: originalLine,
          ),
        );
      }
      _checkExportClosure(
        originalFrom: originalFrom,
        originalSource: originalSource,
        originalUri: originalUri,
        originalLine: originalLine,
        currentPath: exportedPath,
        chain: <String>[...chain, exportedPath],
        visited: visited,
        locations: locations,
        resolvedExportsByPath: resolvedExportsByPath,
        violations: violations,
      );
    } else {
      final String? externalMessage = _externalViolation(
        originalFrom,
        exported,
      );
      if (externalMessage != null) {
        violations.add(
          ImportViolation(
            source: originalSource,
            uri: originalUri,
            rule: 'export-chain',
            chain: <String>[...chain, exported.uri!],
            message: '$externalMessage (re-exported by $currentPath)',
            line: originalLine,
          ),
        );
      }
    }
  }
}

bool _allowsProjectLayer(LibraryLocation from, LibraryLocation target) {
  switch (from.layer) {
    case LibraryLayer.core:
      return target.layer == LibraryLayer.core;
    case LibraryLayer.domain:
      return target.layer == LibraryLayer.core ||
          target.layer == LibraryLayer.domain;
    case LibraryLayer.application:
      return target.layer == LibraryLayer.core ||
          target.layer == LibraryLayer.domain ||
          target.layer == LibraryLayer.application;
    case LibraryLayer.data:
      return target.layer == LibraryLayer.core ||
          target.layer == LibraryLayer.domain ||
          target.layer == LibraryLayer.data;
    case LibraryLayer.platform:
      return target.layer == LibraryLayer.core ||
          target.layer == LibraryLayer.domain ||
          target.layer == LibraryLayer.platform;
    case LibraryLayer.shared:
      return target.layer == LibraryLayer.core ||
          target.layer == LibraryLayer.domain ||
          target.layer == LibraryLayer.shared ||
          target.layer == LibraryLayer.l10n;
    case LibraryLayer.features:
      return target.layer == LibraryLayer.core ||
          target.layer == LibraryLayer.domain ||
          target.layer == LibraryLayer.application ||
          target.layer == LibraryLayer.shared ||
          target.layer == LibraryLayer.l10n ||
          (target.layer == LibraryLayer.features &&
              target.feature == from.feature);
    case LibraryLayer.l10n:
      return target.layer == LibraryLayer.l10n;
    case LibraryLayer.app:
      return target.layer != LibraryLayer.unclassified &&
          target.layer != LibraryLayer.main;
    case LibraryLayer.main:
      return target.layer == LibraryLayer.app;
    case LibraryLayer.unclassified:
      return false;
  }
}

const Set<String> _pureDartSdkLibraries = <String>{
  'dart:async',
  'dart:collection',
  'dart:convert',
  'dart:core',
  'dart:math',
  'dart:typed_data',
};

const Set<String> _restrictedSystemLibraries = <String>{
  'dart:cli',
  'dart:ffi',
  'dart:html',
  'dart:io',
  'dart:isolate',
  'dart:js',
  'dart:js_interop',
  'dart:js_util',
  'dart:mirrors',
  'dart:wasm',
};

String? _externalViolation(LibraryLocation from, _ResolvedRef reference) {
  final String uri = reference.uri!;
  if (from.isPureDartLayer) {
    if (reference.kind == _RefKind.sdk) {
      if (_pureDartSdkLibraries.contains(uri)) {
        return null;
      }
      return '${from.label} may only import pure Dart SDK libraries; '
          'found $uri';
    }
    return '${from.label} may not import external package $uri';
  }
  if (reference.kind == _RefKind.sdk &&
      _restrictedSystemLibraries.contains(uri) &&
      from.layer != LibraryLayer.data &&
      from.layer != LibraryLayer.platform) {
    return 'System library $uri is restricted to data/platform layers; '
        'found in ${from.label}';
  }
  return null;
}

enum _RefKind { project, sdk, externalPackage, error }

class _ResolvedRef {
  const _ResolvedRef._(
    this.kind, {
    this.projectPath,
    this.uri,
    this.rule,
    this.message,
  });

  factory _ResolvedRef.project(String path) =>
      _ResolvedRef._(_RefKind.project, projectPath: path, uri: path);

  factory _ResolvedRef.sdk(String uri) =>
      _ResolvedRef._(_RefKind.sdk, uri: uri);

  factory _ResolvedRef.externalPackage(String uri) =>
      _ResolvedRef._(_RefKind.externalPackage, uri: uri);

  factory _ResolvedRef.error(String rule, String message) =>
      _ResolvedRef._(_RefKind.error, rule: rule, message: message);

  final _RefKind kind;
  final String? projectPath;
  final String? uri;
  final String? rule;
  final String? message;
}

_ResolvedRef _resolve(
  String sourcePath,
  String rawUri,
  Set<String> projectPaths,
  String packageName,
) {
  final String uri = rawUri.trim();
  if (uri.isEmpty) {
    return _ResolvedRef.error('unresolved-import', 'Empty import URI');
  }
  if (uri.startsWith('dart:')) {
    return _ResolvedRef.sdk(uri);
  }
  if (uri.startsWith('package:')) {
    final String rest = uri.substring('package:'.length);
    final int slash = rest.indexOf('/');
    if (slash <= 0 || slash == rest.length - 1) {
      return _ResolvedRef.error(
        'unresolved-import',
        'Malformed package URI "$uri"',
      );
    }
    final String targetPackage = rest.substring(0, slash);
    if (targetPackage == packageName) {
      final List<String>? segments = _normalizeSegments(
        rest.substring(slash + 1).split('/'),
      );
      if (segments == null) {
        return _ResolvedRef.error(
          'unresolved-import',
          'Invalid project library URI "$uri"',
        );
      }
      final String targetPath = segments.join('/');
      if (!projectPaths.contains(targetPath)) {
        return _ResolvedRef.error(
          'unresolved-import',
          'Missing project library "$targetPath" referenced by "$uri"',
        );
      }
      return _ResolvedRef.project(targetPath);
    }
    return _ResolvedRef.externalPackage(uri);
  }
  if (uri.contains(':')) {
    return _ResolvedRef.error(
      'unresolved-import',
      'Unsupported URI scheme in "$uri"',
    );
  }
  if (uri.startsWith('/')) {
    return _ResolvedRef.error(
      'unresolved-import',
      'Absolute import path "$uri" is not allowed',
    );
  }
  final String baseDir = sourcePath.contains('/')
      ? sourcePath.substring(0, sourcePath.lastIndexOf('/'))
      : '';
  final List<String> rawSegments = <String>[
    if (baseDir.isNotEmpty) ...baseDir.split('/'),
    ...uri.split('/'),
  ];
  final List<String>? segments = _normalizeSegments(rawSegments);
  if (segments == null) {
    return _ResolvedRef.error(
      'escapes-lib',
      'Relative import "$uri" from "$sourcePath" escapes lib/',
    );
  }
  final String targetPath = segments.join('/');
  if (!projectPaths.contains(targetPath)) {
    return _ResolvedRef.error(
      'unresolved-import',
      'Missing project library "$targetPath" referenced by "$uri"',
    );
  }
  return _ResolvedRef.project(targetPath);
}

List<String>? _normalizeSegments(List<String> input) {
  final List<String> stack = <String>[];
  for (final String part in input) {
    if (part.isEmpty || part == '.') {
      continue;
    }
    if (part == '..') {
      if (stack.isEmpty) {
        return null;
      }
      stack.removeLast();
    } else {
      stack.add(part);
    }
  }
  if (stack.isEmpty) {
    return null;
  }
  return stack;
}

String _normalizeSourcePath(String path) {
  final String normalized = path.trim().replaceAll(r'\', '/');
  final List<String> segments = <String>[];
  for (final String part in normalized.split('/')) {
    if (part.isEmpty || part == '.') {
      continue;
    }
    if (part == '..') {
      throw ArgumentError.value(path, 'path', 'must stay inside lib/');
    }
    segments.add(part);
  }
  if (segments.isEmpty) {
    throw ArgumentError.value(path, 'path', 'must not be empty');
  }
  return segments.join('/');
}

enum _DirectiveKind { import, export }

class _Directive {
  const _Directive({required this.kind, required this.uri, required this.line});

  final _DirectiveKind kind;
  final String uri;
  final int line;
}

List<_Directive> _extractDirectives(String source) {
  final List<_Token> tokens = _tokenize(source);
  final List<_Directive> directives = <_Directive>[];
  int braceDepth = 0;
  for (int index = 0; index < tokens.length; index++) {
    final _Token token = tokens[index];
    if (token.kind == _TokenKind.symbol) {
      if (token.text == '{') {
        braceDepth++;
      } else if (token.text == '}' && braceDepth > 0) {
        braceDepth--;
      }
      continue;
    }
    if (braceDepth != 0 ||
        token.kind != _TokenKind.identifier ||
        (token.text != 'import' && token.text != 'export')) {
      continue;
    }
    if (index + 1 >= tokens.length) {
      continue;
    }
    final _Token next = tokens[index + 1];
    if (next.kind != _TokenKind.string) {
      continue;
    }
    final _DirectiveKind kind = token.text == 'import'
        ? _DirectiveKind.import
        : _DirectiveKind.export;
    directives.add(_Directive(kind: kind, uri: next.text, line: token.line));
    // A directive may contain additional conditional URIs:
    // import 'stub.dart' if (dart.library.io) 'io.dart';
    // Every URI in the directive is a dependency and must respect the layers.
    int cursor = index + 2;
    while (cursor < tokens.length) {
      final _Token current = tokens[cursor];
      if (current.kind == _TokenKind.symbol && current.text == ';') {
        break;
      }
      if (current.kind == _TokenKind.symbol &&
          (current.text == '{' || current.text == '}')) {
        break;
      }
      if (current.kind == _TokenKind.string) {
        directives.add(
          _Directive(kind: kind, uri: current.text, line: current.line),
        );
      }
      cursor++;
    }
    final bool endsWithSemicolon =
        cursor < tokens.length &&
        tokens[cursor].kind == _TokenKind.symbol &&
        tokens[cursor].text == ';';
    index = endsWithSemicolon ? cursor : cursor - 1;
  }
  return directives;
}

enum _TokenKind { identifier, string, symbol, other }

class _Token {
  const _Token(this.kind, this.text, this.line);

  final _TokenKind kind;
  final String text;
  final int line;
}

bool _isIdentifierStart(int code) =>
    (code >= 0x41 && code <= 0x5A) ||
    (code >= 0x61 && code <= 0x7A) ||
    code == 0x5F ||
    code == 0x24;

bool _isIdentifierPart(int code) =>
    _isIdentifierStart(code) || (code >= 0x30 && code <= 0x39);

bool _isDigit(int code) => code >= 0x30 && code <= 0x39;

List<_Token> _tokenize(String source) {
  final List<_Token> tokens = <_Token>[];
  final int length = source.length;
  int index = 0;
  int line = 1;
  while (index < length) {
    final int code = source.codeUnitAt(index);
    if (code == 0x0A) {
      line++;
      index++;
      continue;
    }
    if (code == 0x0D || code == 0x20 || code == 0x09 || code == 0xFEFF) {
      index++;
      continue;
    }
    if (code == 0x2F &&
        index + 1 < length &&
        source.codeUnitAt(index + 1) == 0x2F) {
      index += 2;
      while (index < length && source.codeUnitAt(index) != 0x0A) {
        index++;
      }
      continue;
    }
    if (code == 0x2F &&
        index + 1 < length &&
        source.codeUnitAt(index + 1) == 0x2A) {
      int depth = 1;
      index += 2;
      while (index < length && depth > 0) {
        final int current = source.codeUnitAt(index);
        if (current == 0x0A) {
          line++;
          index++;
        } else if (current == 0x2F &&
            index + 1 < length &&
            source.codeUnitAt(index + 1) == 0x2A) {
          depth++;
          index += 2;
        } else if (current == 0x2A &&
            index + 1 < length &&
            source.codeUnitAt(index + 1) == 0x2F) {
          depth--;
          index += 2;
        } else {
          index++;
        }
      }
      continue;
    }
    final bool rawPrefix =
        (code == 0x72 || code == 0x52) &&
        index + 1 < length &&
        (source.codeUnitAt(index + 1) == 0x27 ||
            source.codeUnitAt(index + 1) == 0x22);
    if (rawPrefix) {
      final _ParsedString parsed = _readString(source, index + 1, true, line);
      tokens.add(_Token(_TokenKind.string, parsed.value, line));
      index = parsed.nextIndex;
      line = parsed.nextLine;
      continue;
    }
    if (code == 0x27 || code == 0x22) {
      final _ParsedString parsed = _readString(source, index, false, line);
      tokens.add(_Token(_TokenKind.string, parsed.value, line));
      index = parsed.nextIndex;
      line = parsed.nextLine;
      continue;
    }
    if (_isIdentifierStart(code)) {
      final int start = index;
      index++;
      while (index < length && _isIdentifierPart(source.codeUnitAt(index))) {
        index++;
      }
      tokens.add(
        _Token(_TokenKind.identifier, source.substring(start, index), line),
      );
      continue;
    }
    if (_isDigit(code)) {
      index++;
      while (index < length &&
          (_isIdentifierPart(source.codeUnitAt(index)) ||
              source.codeUnitAt(index) == 0x2E)) {
        index++;
      }
      tokens.add(_Token(_TokenKind.other, 'number', line));
      continue;
    }
    tokens.add(_Token(_TokenKind.symbol, String.fromCharCode(code), line));
    index++;
  }
  return tokens;
}

class _ParsedString {
  const _ParsedString(this.value, this.nextIndex, this.nextLine);

  final String value;
  final int nextIndex;
  final int nextLine;
}

_ParsedString _readString(String source, int start, bool raw, int line) {
  final int quote = source.codeUnitAt(start);
  final bool triple =
      start + 2 < source.length &&
      source.codeUnitAt(start + 1) == quote &&
      source.codeUnitAt(start + 2) == quote;
  final int delimiterLength = triple ? 3 : 1;
  final StringBuffer buffer = StringBuffer();
  int index = start + delimiterLength;
  int currentLine = line;
  final int length = source.length;
  while (index < length) {
    final int code = source.codeUnitAt(index);
    if (code == 0x0A) {
      currentLine++;
    }
    if (!raw && code == 0x5C) {
      if (index + 1 < length) {
        final int escaped = source.codeUnitAt(index + 1);
        if (escaped == 0x0A) {
          currentLine++;
        }
        buffer.writeCharCode(escaped);
        index += 2;
        continue;
      }
      index++;
      continue;
    }
    if (code == quote) {
      if (!triple ||
          (index + 2 < length &&
              source.codeUnitAt(index + 1) == quote &&
              source.codeUnitAt(index + 2) == quote)) {
        return _ParsedString(
          buffer.toString(),
          index + delimiterLength,
          currentLine,
        );
      }
    }
    buffer.writeCharCode(code);
    index++;
  }
  return _ParsedString(buffer.toString(), length, currentLine);
}
