# Panduan Instalasi Rlove

Rlove adalah aplikasi chat privat untuk 2 orang (User 1 dan User 2). Pesan dikirim lewat internet
menggunakan Firebase Firestore (gratis). Panduan ini dibagi 4 tahap:

1. Siapkan Firebase (sekali saja)
2. Isi konfigurasi di kode
3. Build APK lewat GitHub
4. Pasang di 2 HP dan mulai chat

---

## Tahap 1 - Siapkan Firebase (±10 menit)

1. Buka https://console.firebase.google.com dan login dengan akun Google.
2. Klik **Create a project** (Buat project). Beri nama bebas, misalnya `rlove`.
   Matikan **Google Analytics**, lalu klik **Create project**.
3. Di halaman project, klik ikon **Android** (robot hijau) untuk menambah aplikasi.
   - **Android package name**: `com.himasive.duachat` (harus persis seperti ini)
   - Nickname boleh dikosongkan, lalu klik **Register app**.
4. Klik **Download google-services.json** dan simpan. Langkah berikutnya klik **Next** sampai selesai
   (tidak perlu menambah apa pun).
5. Di menu kiri pilih **Build > Firestore Database > Create database**.
   - Lokasi: **asia-southeast2 (Jakarta)**
   - Mode: **Start in production mode**, lalu **Create**.
6. Buka tab **Rules**:
   - Hapus semua isinya.
   - Salin isi file `firestore.rules` dari proyek ini, tempel, lalu klik **Publish**.

## Tahap 2 - Isi konfigurasi

Buka `google-services.json` dengan Notepad, lalu cari 4 nilai berikut dan isikan ke file
`lib/firebase_config.dart` (ganti tulisan `ISI_...`):

| Isi di firebase_config.dart | Cari di google-services.json |
|---|---|
| `projectId` | `project_info` > `project_id` |
| `messagingSenderId` | `project_info` > `project_number` |
| `appId` | `client` > `client_info` > `mobilesdk_app_id` |
| `apiKey` | `client` > `api_key` > `current_key` |

Contoh hasil (nilainya hanya contoh):

```dart
const firebaseOptions = FirebaseOptions(
  apiKey: 'AIzaSyXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX',
  appId: '1:123456789012:android:abcdef1234567890',
  messagingSenderId: '123456789012',
  projectId: 'rlove-12345',
);
```

Pastikan tanda kutip `'` tetap ada dan tidak ada spasi tambahan.

## Tahap 3 - Build APK lewat GitHub

1. Buat repository baru di GitHub (misalnya `rlove`). Jangan pakai repo aplikasi lain.
2. Upload seluruh isi proyek, termasuk folder tersembunyi `.github`.
   Lewat terminal VS Code:
   ```
   git init
   git add .
   git commit -m "first commit"
   git branch -M main
   git remote add origin https://github.com/USERNAME/rlove.git
   git push -u origin main
   ```
3. Buka tab **Actions** di repository. Tunggu sampai ikon berubah menjadi centang hijau
   (sekitar 6 sampai 10 menit untuk build pertama).
4. Klik nama run yang berhasil, scroll ke bawah ke bagian **Artifacts**, lalu unduh **duachat-apk**.
5. Ekstrak file zip hasil unduhan. Di dalamnya ada `app-release.apk`.

Kalau ikon merah (gagal), buka langkah yang bertanda silang, cari tulisan `What went wrong`,
lalu kirim bagian itu untuk dicek.

## Tahap 4 - Pasang di kedua HP

1. Kirim file `app-release.apk` ke kedua HP (WhatsApp, Google Drive, kabel USB, atau Bluetooth).
2. Di HP, buka file APK tersebut.
3. Jika muncul peringatan **"Install dari sumber tidak dikenal"**, ketuk **Pengaturan**, aktifkan
   **Izinkan dari sumber ini**, lalu kembali dan ketuk **Install**.
4. Jika muncul peringatan **Play Protect**, ketuk **Install anyway / Tetap instal**.
   Ini muncul karena aplikasi tidak berasal dari Play Store.
5. Setelah terpasang, buka aplikasi **Rlove**.

## Pertama kali dipakai

**HP pertama**
1. Isi **Kode ruang** (rahasia, minimal 6 karakter), misalnya `rlove-kita-2026`.
2. Pilih **User 1**.
3. Isi nama Anda, lalu ketuk **Mulai**.

**HP kedua**
1. Isi **kode ruang yang sama persis**.
2. Pilih **User 2**.
3. Isi nama, lalu ketuk **Mulai**.

Selesai. Kedua HP sudah bisa saling chat selama terhubung internet.

## Fitur harian

- **Ubah nama**: menu titik tiga (⋮) di kanan atas > **Ubah nama saya**. Nama baru langsung terlihat di HP lawan.
- **Hapus pesan**: tekan lama pada pesan milik sendiri.
- **Keluar ruang**: menu ⋮ > **Keluar ruang**. Pesan tetap tersimpan, masuk lagi dengan kode yang sama.
- **Centang**: ⏱ sedang terkirim, ✓ terkirim, ✓✓ biru sudah dibaca.

## Memperbarui aplikasi

Setiap build di GitHub memakai tanda tangan (signature) yang berbeda, jadi versi baru tidak bisa
dipasang di atas versi lama. Caranya:

1. **Uninstall** Rlove lama di HP.
2. Pasang APK yang baru.
3. Masukkan kode ruang dan pilih User yang sama seperti sebelumnya.

Riwayat chat tidak hilang karena tersimpan di Firebase, bukan di HP.

## Masalah umum

| Masalah | Solusi |
|---|---|
| "Gagal terhubung" saat menekan Mulai | Cek internet. Pastikan Firestore sudah dibuat (Tahap 1 no. 5) dan Rules sudah **Publish**. Cek 4 nilai di `firebase_config.dart`. |
| Aplikasi langsung tertutup saat dibuka | Nilai di `firebase_config.dart` masih `ISI_...` atau salah ketik. Perbaiki lalu build ulang. |
| Pesan terkirim tapi tidak muncul di HP lawan | Kode ruang di kedua HP harus sama persis (huruf besar/kecil diabaikan). Pastikan kedua HP memilih User yang berbeda. |
| Tidak ada notifikasi saat aplikasi ditutup | Memang belum ada fitur notifikasi push. Pesan masuk otomatis saat aplikasi dibuka. |
| Gagal install: "aplikasi tidak terpasang" | Uninstall versi lama dulu, lalu pasang lagi. |

## Tips keamanan

- Pakai kode ruang yang panjang dan sulit ditebak. Siapa pun yang tahu kode ruang bisa membaca obrolan.
- Pesan tidak dienkripsi end-to-end, tetapi hanya bisa diakses lewat kode ruang.
- Jangan bagikan file `firebase_config.dart` atau kode ruang ke orang lain.
