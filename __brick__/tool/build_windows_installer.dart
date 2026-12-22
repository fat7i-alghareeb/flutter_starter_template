// Builds the Windows app and wraps it in a `setup.exe` with Inno Setup — free,
// open source, and the installer users expect: a wizard, a Start menu entry,
// a desktop shortcut option, and an uninstaller.
//
//   dart run tool/build_windows_installer.dart
//   dart run tool/build_windows_installer.dart --skip-build   # reuse the last build
//   dart run tool/build_windows_installer.dart --iscc "C:\Path\To\ISCC.exe"
//
// Needs Inno Setup 6 (https://jrsoftware.org/isinfo.php — free) on a Windows
// PC. The result is `build/installer/<name>-<version>-setup.exe`.
//
// Everything the script needs — name, version, title, the app's GUID —
// is read from the project configuration.
//
// ignore_for_file: avoid_print

import 'dart:io';

Future<void> main(List<String> args) async {
  if (!Platform.isWindows) {
    stderr.writeln('The Windows installer can only be built on Windows.');
    exitCode = 1;
    return;
  }

  if (args.contains('--help') || args.contains('-h')) {
    print('''
Windows Setup Installer Builder

Usage:
  dart run tool/build_windows_installer.dart [options]

Options:
  --skip-build     Skip `flutter build windows --release` and package the existing build.
  --only-iss       Only generate the Inno Setup script (.iss) without compiling.
  --iscc <path>    Explicit path to Inno Setup ISCC.exe compiler.
  --cert <path>    Optional path to .pfx code signing certificate.
  --password <pwd> Optional password for the .pfx certificate.
  -h, --help       Show this help message.
''');
    return;
  }

  final onlyIss = args.contains('--only-iss');
  final skipBuild = onlyIss || args.contains('--skip-build');
  final isccArg = _valueOf(args, '--iscc');
  final certArg = _valueOf(args, '--cert') ?? _valueOf(args, '--pfx');
  final certPassArg = _valueOf(args, '--password') ?? _valueOf(args, '--pass');

  if ((args.contains('--cert') || args.contains('--pfx')) &&
      (certArg == null || !File(certArg).existsSync())) {
    stderr.writeln('A valid signing certificate path is required.');
    exitCode = 1;
    return;
  }
  final project = _Project.read();
  stdout.writeln(
    'Preparing installer for ${project.title} v${project.version}…',
  );

  if (!skipBuild) {
    stdout.writeln(
      'Building Windows release app (flutter build windows --release)…',
    );
    final build = await Process.start(
      'flutter',
      <String>['build', 'windows', '--release'],
      runInShell: true,
      mode: ProcessStartMode.inheritStdio,
    );
    if (await build.exitCode != 0) {
      stderr.writeln('flutter build windows failed.');
      exitCode = 1;
      return;
    }
  }

  final release =
      _releaseFolder(project.name) ??
      (onlyIss ? Directory('build/windows/x64/runner/Release') : null);
  if (release == null) {
    stderr.writeln(
      'No Windows build found under build/windows. Run without --skip-build to compile first.',
    );
    exitCode = 1;
    return;
  }

  final signtool = certArg == null || onlyIss ? null : _findSigntool();
  if (certArg != null && !onlyIss) {
    if (signtool == null) {
      throw StateError('Signing requested but signtool.exe was not found.');
    } else {
      final appExe = '${release.path}/${project.name}.exe';
      await _signFile(
        signtool: signtool,
        filePath: appExe,
        certPath: certArg,
        password: certPassArg,
      );
    }
  }

  final output = Directory('build/installer')..createSync(recursive: true);
  final script = File('${output.path}/${project.name}.iss')
    ..writeAsStringSync(_script(project, release, output.absolute.path));
  stdout.writeln('Generated Inno Setup script: ${script.path}');

  if (onlyIss) {
    stdout.writeln('Done (--only-iss specified).');
    return;
  }

  final iscc = _findIscc(isccArg);
  if (iscc == null) {
    stderr.writeln(
      '\nInno Setup 6 compiler (ISCC.exe) was not found.\n'
      'Install Inno Setup 6 (free) from https://jrsoftware.org/isdl.php, '
      'or pass its location with --iscc.\n'
      'The generated installer script is ready at: ${script.path}',
    );
    exitCode = 1;
    return;
  }

  stdout.writeln('Compiling installer with Inno Setup: $iscc…');
  final compile = await Process.start(iscc, <String>[
    script.absolute.path,
  ], mode: ProcessStartMode.inheritStdio);
  if (await compile.exitCode != 0) {
    stderr.writeln('Inno Setup compilation failed.');
    exitCode = 1;
    return;
  }

  final setupExe = File(
    '${output.path}/${project.name}-${project.version}-setup.exe',
  );

  if (!setupExe.existsSync()) throw StateError('Missing installer output.');
  if (certArg != null && signtool != null) {
    await _signFile(
      signtool: signtool,
      filePath: setupExe.path,
      certPath: certArg,
      password: certPassArg,
    );
  }

  stdout.writeln(
    '\n✅ Installer successfully created at:\n'
    '${setupExe.path}',
  );

  final zipFile = File(
    '${output.path}/${project.name}-${project.version}-windows.zip',
  );
  stdout.writeln('\nPackaging installer archive…');
  final zipProcess = await Process.run(
    '${Platform.environment['SystemRoot']}/System32/tar.exe',
    <String>[
      '-a',
      '-cf',
      zipFile.absolute.path,
      '-C',
      output.absolute.path,
      setupExe.uri.pathSegments.last,
    ],
  );
  if (zipProcess.exitCode != 0 || !zipFile.existsSync()) {
    throw StateError('ZIP packaging failed: ${zipProcess.stderr}');
  } else {
    stdout.writeln('✅ ZIP package created at:\n${zipFile.path}');
  }
}

class _Project {
  _Project({
    required this.name,
    required this.version,
    required this.title,
    required this.guid,
    required this.scheme,
  });

  final String name;
  final String version;
  final String title;
  final String guid;
  final String? scheme;

  static _Project read() {
    String read(String path) {
      final file = File(path);
      if (!file.existsSync()) {
        throw StateError('$path not found — run from the project root.');
      }
      return file.readAsStringSync();
    }

    String? first(String source, String pattern) =>
        RegExp(pattern, multiLine: true).firstMatch(source)?.group(1);

    final pubspec = read('pubspec.yaml');
    final config = read('lib/core/config/app_config.dart');

    final name = first(pubspec, r'''^name:\s*['"]?([a-zA-Z0-9_-]+)['"]?''');
    // Extracts clean semantic version without build number (e.g. 3.0.66 from 3.0.66+110).
    final rawVersion = first(pubspec, r'''^version:\s*['"]?([^\s+]+)''');
    final version = rawVersion?.replaceAll(RegExp(r'''['"]'''), '');
    final title =
        first(config, r'''appTitle\s*=\s*['"]([^'"]+)['"]''') ??
        first(config, r'''windowTitle\s*=\s*['"]([^'"]+)['"]''') ??
        name;
    final guid =
        first(config, r'''windowsToastGuid\s*=\s*\n?\s*['"]([^'"]+)['"]''') ??
        name;

    // Check for optional app_links URL scheme
    final linksFile = File('lib/core/router/app_links.dart');
    final scheme = linksFile.existsSync()
        ? first(
            linksFile.readAsStringSync(),
            r'''static const String scheme = ['"]([^'"]+)['"]''',
          )
        : null;

    if (name == null || version == null || title == null || guid == null) {
      throw StateError('Could not read name or version from pubspec.yaml.');
    }
    return _Project(
      name: name,
      version: version,
      title: title,
      guid: guid == '00000000-0000-4000-8000-000000000000' ? name : guid,
      scheme: scheme,
    );
  }
}

String? _valueOf(List<String> args, String flag) {
  final index = args.indexOf(flag);
  return index >= 0 && index + 1 < args.length ? args[index + 1] : null;
}

/// Flutter writes the build to `build/windows/x64/runner/Release` (or `build/windows/runner/Release`).
Directory? _releaseFolder(String name) {
  for (final path in <String>[
    'build/windows/x64/runner/Release',
    'build/windows/runner/Release',
  ]) {
    final dir = Directory(path);
    if (File('${dir.path}/$name.exe').existsSync()) return dir;
  }
  return null;
}

String? _findIscc(String? given) {
  final candidates = <String>[
    ?given,
    for (final base in <String?>[
      Platform.environment['LOCALAPPDATA'] == null
          ? null
          : '${Platform.environment['LOCALAPPDATA']}\\Programs',
      Platform.environment['ProgramFiles(x86)'],
      Platform.environment['ProgramFiles'],
    ])
      if (base != null) '$base\\Inno Setup 6\\ISCC.exe',
  ];
  for (final path in candidates) {
    if (File(path).existsSync()) return path;
  }
  final result = Process.runSync('where', <String>[
    'ISCC.exe',
  ], runInShell: true);
  if (result.exitCode == 0) {
    final line = (result.stdout as String).split('\n').first.trim();
    if (line.isNotEmpty && File(line).existsSync()) return line;
  }
  return null;
}

String _innoVersion(String version) {
  final parts = version.split('-').first.split('.');
  while (parts.length < 4) {
    parts.add('0');
  }
  return parts.take(4).join('.');
}

String? _findSigntool() {
  final kits = Directory(
    "${Platform.environment['ProgramFiles(x86)']}/Windows Kits/10",
  );
  final bin = Directory('${kits.path}/bin');
  final versions = bin.existsSync()
      ? bin.listSync().whereType<Directory>().map((dir) => dir.path).toList()
      : <String>[];
  versions.sort((a, b) => b.compareTo(a));
  final candidates = <String>[
    for (final path in versions) '$path/x64/signtool.exe',
    '${kits.path}/App Certification Kit/signtool.exe',
    '${bin.path}/x64/signtool.exe',
  ];
  for (final path in candidates) {
    if (File(path).existsSync()) return path;
  }
  final result = Process.runSync('where', <String>[
    'signtool.exe',
  ], runInShell: true);
  if (result.exitCode == 0) {
    final line = (result.stdout as String).split('\n').first.trim();
    if (line.isNotEmpty && File(line).existsSync()) return line;
  }
  return null;
}

Future<void> _signFile({
  required String signtool,
  required String filePath,
  required String certPath,
  String? password,
}) async {
  stdout.writeln('Signing $filePath…');
  final args = <String>[
    'sign',
    '/f',
    certPath,
    if (password != null && password.isNotEmpty) ...['/p', password],
    '/fd',
    'SHA256',
    '/tr',
    'http://timestamp.digicert.com',
    '/td',
    'SHA256',
    filePath,
  ];
  final result = await Process.run(signtool, args);
  if (result.exitCode != 0) {
    stderr.writeln('Signing failed: ${result.stderr}\n${result.stdout}');
    throw StateError('Signing failed for $filePath');
  }
  stdout.writeln('Successfully signed $filePath');
}

String _script(_Project p, Directory release, String outputDir) {
  final exe = '${p.name}.exe';
  final source = release.absolute.path.replaceAll('/', '\\');
  final outDir = outputDir.replaceAll('/', '\\');
  final icon = File('windows/runner/resources/app_icon.ico');
  final iconPath = icon.absolute.path.replaceAll('/', '\\');

  final registrySection = p.scheme != null
      ? '''
[Registry]
; ${p.scheme}://… opens the app. HKA is current user for per-user install and machine for all-users.
Root: HKA; Subkey: "Software\\Classes\\${p.scheme}"; ValueType: string; ValueName: ""; ValueData: "URL:${p.title}"; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\\Classes\\${p.scheme}"; ValueType: string; ValueName: "URL Protocol"; ValueData: ""
Root: HKA; Subkey: "Software\\Classes\\${p.scheme}\\shell\\open\\command"; ValueType: string; ValueName: ""; ValueData: """{app}\\$exe"" ""%1"""
'''
      : '';

  return '''
; Generated by tool/build_windows_installer.dart — edit the tool, not this file.
[Setup]
; Inno Setup uses AppId to recognise an earlier install of the SAME app,
; so an update upgrades cleanly instead of installing side-by-side.
AppId=${p.guid}
AppName=${p.title}
AppVersion=${p.version}
AppPublisher=${p.title}
VersionInfoVersion=${_innoVersion(p.version)}
VersionInfoCompany=${p.title}
VersionInfoDescription=${p.title} Setup
VersionInfoProductName=${p.title}
VersionInfoProductVersion=${p.version}
VersionInfoCopyright=Copyright (C) ${DateTime.now().year} ${p.title}
DefaultDirName={autopf}\\${p.title}
DefaultGroupName=${p.title}
OutputDir=$outDir
OutputBaseFilename=${p.name}-${p.version}-setup
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
; Per-user install: zero admin rights required, no UAC prompts, avoids C:\\Program Files policy blocks.
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=commandline
CloseApplications=yes
CloseApplicationsFilter=*.exe,*.dll
RestartApplications=no
UninstallDisplayName=${p.title}
UninstallDisplayIcon={app}\\$exe
${icon.existsSync() ? 'SetupIconFile=$iconPath' : '; SetupIconFile: add windows/runner/resources/app_icon.ico'}

[Languages]
Name: "arabic"; MessagesFile: "compiler:Languages\\Arabic.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"

[Files]
Source: "$source\\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion

[Icons]
Name: "{group}\\${p.title}"; Filename: "{app}\\$exe"
Name: "{autodesktop}\\${p.title}"; Filename: "{app}\\$exe"; Tasks: desktopicon

$registrySection
[Run]
; shellexec delegates launching to the Windows Shell as the logged-on user (runasoriginaluser),
; preventing elevation mismatch and "CreateProcess failed; code 4551" application control errors.
Filename: "{app}\\$exe"; Description: "{cm:LaunchProgram,${p.title}}"; Flags: nowait postinstall skipifsilent shellexec runasoriginaluser
''';
}
