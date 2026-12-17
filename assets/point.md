# point.md — Catatan Diskusi: Chess Offline
Diupdate: 16 Des 2026

## Cara pakai (untuk AI berikutnya)
Ini lanjutan proyek, bukan mulai baru. Baca Chess_Offline_Handoff_Short.txt + file ini, lalu lanjut dari "Status terakhir". Gaya bicara: Indonesia kasual (gw/lu), langsung, praktis. User pemula GitHub/APK: jelaskan satu langkah per satu, pakai nama tombol persis. Tanya hanya pertanyaan berikutnya yang perlu.

## Tujuan
- App catur Android 100% offline, rasa & tampilan semirip mungkin Duolingo Chess (untuk pemakaian pribadi, bukan klaim resmi, tanpa aset proprietary).
- Device uji: Xiaomi 15T.

## Keputusan tetap
- Stack: Flutter/Dart, haptic API Android, audio lokal, rules lib + Stockfish (atau setara), build APK via GitHub Actions.
- Sound + haptic wajib sinkron: select = micro-click, move = "tuk" tajam, capture = clack lebih dalam, check = double pulse, checkmate = pola khas + suara menang. Bukan getar panjang.
- Mode: lawan bot offline + 2 pemain lokal.
- Bot berkarakter (kepribadian, dialog, difficulty, playstyle) — 4 sistem terpisah. Nama archetype (Beginner/Trickster/Strategist/Grandmaster) BELUM disetujui.

## Roadmap
- v0.1 build & install di Xiaomi 15T
- v0.2 visual mirip Duolingo + animasi
- v0.3 sound + haptic
- v0.4 aturan lengkap + bot
- v0.5 2 pemain lokal + karakter bot
- v1.0 final

## Status terakhir
- Starter ZIP (Chess_Offline_Starter.zip) pernah dibuat; hanya prototipe visual/pipeline. Belum ada validasi langkah, bot, suara, haptic.
- BELUM dikonfirmasi user: download ZIP, bikin repo, upload file, jalanin Actions, install APK.

## Poin diskusi sesi ini
1. Handoff file di-upload; konteks proyek dibaca.
2. Preferensi user: semua poin diskusi dicatat di point.md, terutama sebelum limit token.
3. User jawab: belum mulai apa-apa (posisi = langkah 1). Handoff file ke-2 yang di-upload identik dengan yang pertama.
4. Starter ZIP dibuat ulang (Chess_Offline_Starter.zip): pubspec.yaml, lib/main.dart (papan 8x8 + bidak Unicode sementara + tap-to-move tanpa validasi + tombol reset), workflow build-apk.yml (workflow_dispatch, Java 17 + Flutter stable, flutter create shell, artifact chess-offline-release-apk), .gitignore, README.md. Belum dites build karena sandbox tanpa Flutter.

5. User sudah extract ZIP di HP (pubspec.yaml, main.dart, README.md keliatan; .github hidden). User pakai browser HP, jadi upload folder nggak bisa: file di subfolder dibuat manual lewat Add file > Create new file.
6. Repo GitHub sudah dibuat: t3chline/chess-offline (public). Masih kosong.

7. Upload A, B, C selesai: repo punya pubspec.yaml, README.md, lib/main.dart, .github/workflows/build-apk.yml (.gitignore sengaja dilewati, nggak wajib).

8. BUILD v0.1 SUKSES: APK ke-install di Xiaomi 15T, papan tampil (hijau, bidak Unicode). User kirim screenshot referensi Duolingo: tema gelap navy, papan 2 tone gelap tanpa label, bidak tebal-bulat flat + bayangan lembut, HUD pill (points + timer) di atas, judul 'Play Chess', karakter lawan + speech bubble di atas papan.
9. Batas: bidak/aset Duolingo TIDAK ditiru 1:1; dibuat orisinal dengan nuansa serupa (chunky, rounded, flat, soft shadow). Karakter bot juga orisinal.
10. Usulan v0.2: (a) tema gelap + HUD pill + panel bot dengan speech bubble + papan baru, (b) bidak orisinal via CustomPainter/SVG.

11. User akan gambar sendiri karakter bot (PNG transparan 1024x1024, banyak ekspresi: neutral/happy/sad/surprised, nama file huruf kecil mis. trickster_neutral.png) DAN bidak catur sendiri. Bidak: 12 PNG (6 jenis x 2 warna), transparan, persegi 512x512, tanpa bayangan (bayangan dibuat di kode), nama w_king.png dst. Desain orisinal, bukan trace aset Duolingo. Kode v0.2 harus pakai placeholder dulu + fallback kalau gambar belum ada. Upload gambar lewat GitHub HP (folder assets/ dibuat via Create new file / upload ke path).

12. User kirim 3 sheet gambar buatan sendiri: papan (206055), bidak 32 buah (206067, RGBA), ekspresi karakter 12 (206068). Gw potong jadi 24 PNG transparan di folder FLAT assets/: w_/b_ + king|queen|rook|bishop|knight|pawn.png (512x512, baseline sejajar) dan trickster_{neutral,thinking,smug,shocked,angry,confident,nervous,crying,cool,surprised,win,bored}.png (768x682). Papan digambar di kode (warna dari gambar user: gelap 151E25, terang 283942, frame 34404C).
13. v0.2(a) kode selesai: main.dart (HUD pill points+timer statis 15:00, judul, panel bot + speech bubble ekspresi berubah saat langkah/capture, papan dark, bidak dari assets dgn fallback Unicode, points naik saat putih capture), pubspec.yaml (assets: - assets/), workflow ditambah baris 'cp -r assets build_shell/assets' setelah 'cp -r lib build_shell/lib'. Belum dites build.
14. Cara update di GitHub HP: (1) Create new file 'assets/README.txt' lalu masuk folder assets dan Upload files 24 PNG, (2) buka folder lib > Add file > Upload files > main.dart (menimpa), (3) root > Upload files > pubspec.yaml (menimpa), (4) edit workflow via pensil, tambah baris cp assets, (5) Actions > Run workflow, (6) install APK.

## Rencana upload (A-C DONE)
- A: upload pubspec.yaml + README.md ke root (Add file > Upload files)
- B: Create new file 'lib/main.dart' (paste isi)
- C: Create new file '.github/workflows/build-apk.yml' (paste isi)
- D: Actions > Build Android APK > Run workflow

## Next action
Pandu user langkah 14 satu per satu. Kalau build gagal, minta screenshot log. Setelah v0.2 jalan: v0.3 suara+haptic, v0.4 aturan lengkap + bot AI (Stockfish/engine), v0.5 2 pemain lokal + karakter bot lain. Kalau Actions gagal, minta log error asli, jangan nebak.
