# Seayat

## Stack
State menggunakan ChangeNotifier dan ListenableBuilder. Injeksi dependensi lewat konstruktor di lib/config/setup.dart. Navigator menangani URL seayat://verse/94:6. Model ditulis manual.

## Struktur hybrid
- lib/ui/daily/widgets menampilkan state dan menangani navigasi.
- lib/ui/daily/view_models memiliki state layar, jadwal pergantian hari dan status tulis.
- lib/domain/models menyimpan tipe ayat dan perhitungan hari.
- lib/data/repositories memuat katalog dan menyediakan kontrak penyimpanan.
- lib/data/services memanggil MethodChannel dan membaca asset.
- ios/SelaWidget membaca salinan assets/verses.json dari bundle ekstensi.
- ios/Shared.swift menampung pengaturan bersama. Favorit hanya disimpan di aplikasi.

## Keputusan
Jam lokal 05.00 menggunakan tanggal kalender Gregorian dengan acuan 6 April 2026. Pertahankan urutan katalog dan aturan yang sama di Swift dan Dart. Gunakan ID surah dan ayat untuk tautan dan favorit. Widget tidak memerlukan proses Flutter di latar belakang. Versi awal memakai penyimpanan preferensi native. Pertimbangkan database saat jurnal memerlukan pencarian, dan router deklaratif saat navigasi bertambah rumit.

## Intentional exceptions
None.

## Known debt
None.

## Personalisasi
Appearance menyimpan pilihan tema, gaya huruf, ukuran, perataan dan jenis pratinjau. Urutan indeks di appearance.dart dan ReadingStyle di Shared.swift harus konsisten. WidgetSettings memegang draf lokal sampai Simpan ditekan, lalu DailyModel mengirim satu operasi melalui repository. AppDelegate menyimpan salinan lokal dan menyalin ke App Group jika tersedia. WidgetKit mengambil gaya ketika menyusun timeline. File gambar tercantum di pubspec.yaml dan target Runner serta SelaWidget. WideReading digunakan untuk widget sedang dan untuk ekspor wallpaper statis melalui ImageRenderer.

## Foto lokal dan widget
PhotosUI menyerahkan satu foto ke Runner. JPEG yang diimpor diberi nama UUID relatif sehingga tetap valid saat direktori aplikasi berpindah. Preferensi dan preset tersimpan lokal. Satu gambar 840 × 394 untuk widget lebar dirender di luar thread UI dan ditulis secara atomik ke App Group. Saat gambar hilang, repository menyelesaikan pemulihan sebelum membuka editor agar tidak menimpa perubahan baru. WidgetKit hanya membaca bitmap kecil. Warna pada widget layar kunci tetap diatur iOS.
