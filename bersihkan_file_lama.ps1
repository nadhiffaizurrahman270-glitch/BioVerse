# Jalankan dari folder root proyek (yang ada pubspec.yaml):
#   powershell -ExecutionPolicy Bypass -File .\bersihkan_file_lama.ps1
# Menghapus file lama yang sudah tidak dipakai (menyalin zip tidak menghapusnya).
$files = @(
  'lib\screens\materi_screen.dart',
  'lib\screens\gemini_chat_screen.dart',
  'lib\services\gemini_service.dart',
  'lib\widgets\google_web_button_stub.dart',
  'lib\widgets\google_web_button_web.dart',
  'lib\views\widgets\learning_chart.dart',
  'assets\image\LOGO GOOGLE.png',
  'assets\image\NADIP DI TP.png',
  'assets\image\dwi ajeng.jpeg',
  'assets\image\Indasyifa Debian.jpeg'
)
foreach ($f in $files) {
  if (Test-Path -LiteralPath $f) { Remove-Item -LiteralPath $f -Force; Write-Host "dihapus: $f" }
}
if (Test-Path 'assets\image\animations') { Remove-Item 'assets\image\animations' -Recurse -Force; Write-Host 'dihapus: assets\image\animations' }
if ((Test-Path 'lib\widgets') -and -not (Get-ChildItem 'lib\widgets' -Force)) { Remove-Item 'lib\widgets'; Write-Host 'dihapus: lib\widgets (kosong)' }
Write-Host 'Selesai. Lanjut: flutter clean; flutter pub get'
