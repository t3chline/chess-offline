# Chess Offline
Catur offline (bot 4 karakter + 2 pemain), sound + haptic native. Fan-made, bukan produk resmi Duolingo; semua bidak/suara dibuat orisinal.

## Cara build APK (dari HP)
1. Buka github.com/new, nama repo `chess-offline`, Create repository.
2. Extract ZIP ini, lalu Add file > Upload files: upload ISI folder `chess-offline` (folder `app`, `.github`, `settings.gradle`, dst) ke root repo. Pastikan folder `.github` ikut ke-upload (kalau HP nggak nampilin folder tersembunyi, buat manual: Add file > Create new file, ketik `.github/workflows/build-apk.yml` dan paste isinya).
3. Tab Actions > Build Android APK > Run workflow.
4. Tunggu centang hijau (sekitar 5-8 menit), buka run-nya, bagian Artifacts download `chess-offline-apk`, extract, install `app-debug.apk`. Izinkan "install dari sumber tidak dikenal".
