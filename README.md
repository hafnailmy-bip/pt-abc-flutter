# Sistem Informasi Absensi Pegawai PT ABC — Flutter

## Fitur prototipe
- Pergantian peran Pegawai, Admin/Absensi, dan Bagian Penggajian.
- Dashboard, data acuan pegawai, absensi masuk/pulang, aktivitas keluar/kembali, riwayat.
- Pengelolaan pegawai, jadwal kerja, area kerja, otorisasi dan pemeriksaan lembur.
- Laporan absensi/hari kerja, laporan lembur, dan ringkasan laporan final.
- Data demo disimpan lokal melalui `shared_preferences`.
- Validasi geofence memakai koordinat dan radius area kerja.
- Kamera/selfie dipanggil saat absensi; prototipe hanya memeriksa apakah foto wajah sudah didaftarkan dan selfie diambil.

## Menjalankan
1. Install Flutter SDK dan Android Studio / VS Code.
2. Ekstrak folder proyek.
3. Dari terminal pada folder proyek jalankan:
   ```bash
   flutter pub get
   flutter run -d chrome
   ```
   Untuk Android, aktifkan USB debugging atau jalankan emulator lalu `flutter run`.
4. Untuk web release: `flutter build web`.

## Izin Android
Tambahkan izin berikut di `android/app/src/main/AndroidManifest.xml`, sebelum tag `<application>`:
```xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
```

## Catatan kesesuaian laporan
- Keterlambatan masuk ditolak jika selisih dari jadwal **10 menit atau lebih**; artinya yang diterima harus kurang dari 10 menit.
- Ketentuan keterlambatan tidak diterapkan pada absensi pulang.
- Foto acuan dan selfie belum dibandingkan menggunakan algoritma pengenalan wajah/biometrik. Implementasi ini belum dapat disebut verifikasi wajah otomatis.
- Data masih lokal untuk prototipe, belum terhubung ke MySQL/API. Untuk penggunaan multi-perangkat diperlukan backend dan skema database 3NF dalam laporan: Divisi, Pegawai, Jadwal_Kerja, Area_Kerja, Data_Wajah, Absensi, Aktivitas_Keluar, Otorisasi_Lembur.
- Pemilihan bukti lembur saat ini mengambil gambar dari galeri sebagai prototipe bukti.
