# Quickstart: Capture the Windows Flutter Environment

Run this block from the existing project directory. It is read-only and does not clean, reset, upgrade, or delete project files.

```powershell
cd D:\vet_aware_ai_A3_clean

Write-Host "`n=== Flutter commands found ==="
Get-Command flutter -All | Format-Table CommandType, Source, Definition -AutoSize
where.exe flutter

Write-Host "`n=== Dart commands found ==="
Get-Command dart -All | Format-Table CommandType, Source, Definition -AutoSize
where.exe dart

Write-Host "`n=== Active versions ==="
flutter --version
dart --version

Write-Host "`n=== Flutter doctor ==="
flutter doctor -v

Write-Host "`n=== Package config Flutter SDK reference ==="
if (Test-Path .dart_tool\package_config.json) {
    Select-String -Path .dart_tool\package_config.json -Pattern '"name": "flutter"|"rootUri"|"name": "flutter_test"' -Context 0,1
} else {
    Write-Host "No .dart_tool/package_config.json was found."
}

Write-Host "`n=== Current local changes (preserve these) ==="
git status --short
```

Return the complete output. Do not run `flutter clean`, `flutter upgrade`, `git reset`, `git checkout --`, or delete `.dart_tool` before capturing it. The generated registrant and lockfile changes shown by the earlier `git status` are intentionally being preserved until their cause is known.
