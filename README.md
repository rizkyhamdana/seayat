<p align="center">
  <img src="ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png" alt="Ikon Seayat" width="96">
</p>

<h1 align="center">Seayat: Daily Quotes</h1>

<p align="center">
  <em>Apa yang ingin kamu dengar hari ini?</em><br>
  Pilih sumber dan suasana hati. Baca satu kutipan langsung dari layar iPhone.
</p>

<p align="center">
  <strong>iOS 16+</strong> &nbsp; · &nbsp; Flutter &nbsp; · &nbsp; SwiftUI &nbsp; · &nbsp; WidgetKit
</p>

<p align="center">
  <img src="docs/images/beranda.jpg" width="30%" alt="Beranda Seayat dengan penggalan QS. Gafir 40:60">
  <img src="docs/images/jelajahi.jpg" width="30%" alt="Pilihan bacaan untuk suasana hati Semangat">
  <img src="docs/images/widget.jpg" width="30%" alt="Editor widget Layar Utama dengan tema Malam">
</p>

Seayat menyimpan **104 bacaan** di perangkat. Kamu bisa memilih satu sumber atau menggabungkan beberapa, lalu mempersempit pilihan dengan delapan suasana hati. Misalnya, pilih *Lelah* untuk menemukan bacaan tentang istirahat. Ketuk penggalan ayat Al-Qur’an untuk membaca ayat lengkap, konteks, dan pertanyaan renungan.

## Yang bisa kamu atur

- **Bacaan** — 40 ayat Al-Qur’an, 16 bacaan Alkitab, dan masing-masing 16 tulisan Seayat untuk Umum, Filosofi, dan Motivasi. Teks kutipan tersedia dalam bahasa Indonesia dan Inggris.
- **Rotasi** — harian, setiap 12 jam, 6 jam, atau 3 jam. Siklus dimulai pukul 05.00 waktu setempat. Selama filter tetap sama, semua bacaan yang cocok mendapat giliran sebelum berulang.
- **Tampilan** — pilih tema Gunung, Laut, Malam, Terang, atau foto dari galeri. Sesuaikan huruf, warna teks, posisi foto, blur, dan kecerahan, lalu simpan sebagai preset.
- **Koleksi** — simpan favorit, lihat 40 bacaan terakhir, atau ekspor kutipan sebagai wallpaper statis.

## Widget iPhone

| Lokasi | Cara memakai |
| --- | --- |
| Layar Kunci | Tekan lama layar, pilih **Sesuaikan → Layar Kunci**, lalu tambahkan **Seayat Hari Ini** atau **Ayat Arab**. |
| Layar Utama | Tambahkan widget **Seayat Hari Ini** ukuran sedang untuk menampilkan kutipan di atas latar pilihanmu. |
| Aplikasi | Buka **Preferensi → Rujukan bacaan**. Atur **Lengkap**, **Ringkas**, atau **Sembunyikan** secara terpisah untuk aplikasi dan masing-masing layar. |

Di iOS 17 ke atas, ketuk widget saat mengeditnya untuk mengatur bacaan secara mandiri. Agar widget mengikuti aplikasi, matikan **Atur bacaan di widget** dan pilih **Rujukan → Ikuti preferensi**. Widget **Ayat Arab** selalu mengambil bacaan Al-Qur’an.

### Memeriksa sinkronisasi

Setelah menyimpan perubahan, buka kembali **Preferensi → Sinkronisasi widget → Cek lagi**.

| Status | Artinya |
| --- | --- |
| Sudah dibaca | Setidaknya satu widget di layar tersebut telah membaca revisi terbaru. iOS menentukan kapan tampilan diperbarui. |
| Menunggu widget | Belum ada tanda terima untuk revisi ini. Periksa apakah widget terpasang di layar tersebut. |
| Akses bersama belum tersedia | Periksa ekstensi dan izin App Group pada aplikasi serta widget. Pengaturan langsung di widget tetap tersedia di iOS 17+. |

## Menjalankan proyek

Gunakan macOS dengan Xcode, iOS Simulator, Flutter, dan Python 3 untuk skrip pemeriksaan. Versi yang dipakai saat pengembangan adalah Flutter 3.50.3 dan Dart 3.14.3. Katalog dan gambar sudah disertakan.

```bash
git clone https://github.com/rizkyhamdana/seayat.git
cd seayat
flutter pub get
open -a Simulator
flutter devices
flutter run -d "<id-simulator>"
```

Ganti `<id-simulator>` dengan ID dari `flutter devices`. Setelah aplikasi terbuka, pilih sumber bacaan dan pasang widget di simulator.

### Build untuk AltStore

```bash
bash scripts/package_altstore.sh
```

Skrip membuat `build/Seayat.ipa`, menyertakan entitlement App Group melalui tanda tangan ad hoc, lalu memeriksa isi paket. Impor IPA melalui **My Apps** di AltStore, pertahankan ekstensi jika diminta, dan buka Seayat satu kali. AltStore menandatangani ulang paket menggunakan akun yang dipilih di perangkat.

Aplikasi dan widget membaca grup yang disediakan AltStore melalui `ALTAppGroups` dan memeriksa akses ke kontainernya. Sinkronisasi sudah diuji di simulator. Izin setelah penandatanganan ulang perlu dikonfirmasi di iPhone melalui indikator sinkronisasi.

### Signing langsung dari Xcode

Buka `ios/Runner.xcworkspace`. Untuk memakai tim pribadi, buat `ios/LocalSigning.xcconfig` dengan satu baris berikut dan ganti nilai contoh dengan Team ID milikmu.

```xcconfig
DEVELOPMENT_TEAM = YOUR_TEAM_ID
```

File tersebut diabaikan Git. Pastikan target Runner dan SelaWidget memiliki akses ke App Group yang sama. Nama internal `sela` dan `SelaWidget` dipertahankan dari versi sebelumnya.

## Pengujian

Jalankan dari folder utama proyek setelah `flutter pub get`.

```bash
flutter analyze
flutter test
python3 scripts/check_rotation.py
python3 scripts/check_widget_sync.py
```

Tes rotasi membandingkan urutan Flutter dan Swift untuk 310 kombinasi sumber dan suasana hati. Tes sinkronisasi memeriksa pemilihan App Group, perubahan revisi, dan tanda terima kedua layar. Untuk memeriksa ulang paket yang sudah dibuat, jalankan `python3 scripts/verify_ipa.py build/Seayat.ipa`.

## Struktur proyek

| Lokasi | Isi |
| --- | --- |
| [lib/domain](lib/domain) | Model bacaan, filter, rotasi, dan tampilan |
| [lib/ui](lib/ui) | Halaman Flutter, editor, pratinjau, dan pengelolaan status |
| [lib/data](lib/data) | Katalog lokal dan komunikasi dengan iOS |
| [ios/Shared.swift](ios/Shared.swift) | App Group, sinkronisasi dan tampilan bersama |
| [ios/SelaWidget](ios/SelaWidget) | WidgetKit, konfigurasi widget, dan jadwal pembaruan |
| [scripts](scripts) | Persiapan konten, pengujian lintas platform, dan pengemasan IPA |

Lihat [arsitektur](ARCHITECTURE.md) dan [privasi](PRIVACY.md) untuk rincian penyimpanan lokal. Favorit dan riwayat tidak dikirim ke widget.

## Sumber bacaan

Teks Arab Utsmani berasal dari [Tanzil Project](https://tanzil.net/). Terjemahan Indonesia Kementerian Agama RI berasal dari [QuranEnc](https://quranenc.com/en/browse/indonesian_affairs/) melalui [Quran JSON](https://quran-json.risanb.com/). Pertahankan teks dan pemberitahuan hak cipta di [katalog](assets/verses.json). Catatan konteks merujuk pada Tafsir Kemenag melalui [EQuran.id](https://equran.id/apidev/v2).

Teks Inggris Alkitab memakai [Bible in Basic English](https://github.com/thiagobodruk/bible/blob/master/json/en_bbe.json). Terjemahan Indonesianya, kutipan Inggris Al-Qur’an, dan pertanyaan renungan merupakan karya editorial Seayat yang perlu ditinjau sebelum publikasi.

<details>
<summary>Memperbarui katalog secara lokal</summary>

Langkah ini opsional dan akan menulis ulang katalog. Siapkan berkas sumber di folder `data-raw/` yang diabaikan Git.

- `q-chapters.json`, `q-text-uthmani-quran.json`, dan `q-translations-id-affairs-quran.json` dari Quran JSON.
- `tafsir/<nomor-surah>.json` berisi respons EQuran v2 untuk surah yang dirujuk.
- `en_bbe.json` dari koleksi Bible in Basic English.

```bash
python3 scripts/select_verses.py data-raw
python3 scripts/build_study.py data-raw/tafsir
python3 scripts/build_sela.py data-raw/en_bbe.json
flutter test
```

Periksa perubahan isi, urutan, dan kesesuaian terjemahan sebelum membuat rilis.

</details>
