# Quickstart: Inspect the Windows Flutter Package Resolution

The user's first diagnostic run has already confirmed a single Flutter/Dart installation at `D:\flutter_windows_3.47.5-stable\flutter`, Flutter 3.47.5, Dart 3.13.4, and a working Chrome/web installation.

Run this next block from the existing project folder. It is read-only and does not delete or reset files.

```powershell
cd D:\vet_aware_ai_A3_clean

Write-Host "`n=== Flutter package mapping ==="
$packageConfig = Get-Content .dart_tool\package_config.json -Raw | ConvertFrom-Json
$packageConfig.packages |
    Where-Object { $_.name -in @('flutter', 'flutter_test', 'sky_engine') } |
    Select-Object name, rootUri, packageUri

Write-Host "`n=== Flutter SDK public geometry exports ==="
$flutterRoot = 'D:\flutter_windows_3.47.5-stable\flutter'
Select-String -Path "$flutterRoot\packages\flutter\lib\src\painting\basic_types.dart" `
    -Pattern 'export ''dart:ui''|Offset|Radius|Size' |
    Select-Object -First 12

Write-Host "`n=== Preserve and inspect current local modifications ==="
git status --short
git diff -- pubspec.lock
git diff -- linux/flutter/generated_plugin_registrant.cc
git diff -- linux/flutter/generated_plugin_registrant.h
git diff -- linux/flutter/generated_plugins.cmake
git diff -- macos/Flutter/GeneratedPluginRegistrant.swift
git diff -- windows/flutter/generated_plugin_registrant.cc
git diff -- windows/flutter/generated_plugin_registrant.h
git diff -- windows/flutter/generated_plugins.cmake
```

Do not run `flutter clean`, `flutter upgrade`, `git reset`, `git checkout --`, or delete `.dart_tool` before the outputs are captured. Keep the generated registrants and lockfile intact.