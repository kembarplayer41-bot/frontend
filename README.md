# Client Flutter: Sistem Deteksi & Pemfilteran Iklan

Aplikasi mobile ini **mengonsumsi API** dari project `adblock-prototype` (Node.js/Express) yang sudah dibuat sebelumnya. Backend tidak dibuat ulang — cukup dijalankan seperti biasa, lalu Flutter memanggilnya lewat HTTP.

## Arsitektur singkat

```
[Flutter App] --HTTP GET /api/filter?url=...--> [Server Node.js]
      |                                                |
      |                                        fetch + filter HTML
      |                                                |
      <-- JSON {stats, viewUrl} ----------------------
      |
      +-- WebView load viewUrl (http://.../view?url=...) --> tampilkan halaman bersih
```

- **`/api/filter?url=...`** (baru ditambahkan di `server.js`) → mengembalikan JSON statistik jumlah iklan yang difilter, dipakai Flutter untuk menampilkan kartu statistik.
- **`/view?url=...`** (sudah ada sebelumnya) → mengembalikan HTML yang sudah bersih, dimuat langsung oleh **WebView** di Flutter.

## Langkah 1 — Jalankan backend (di komputer, folder `adblock-prototype`)

```powershell
cd adblock-prototype
npm install
npm start
```

Pastikan muncul `Server berjalan di http://localhost:3000`. **Biarkan terminal ini tetap terbuka** selama testing Flutter.

## Langkah 2 — Buat/Salin project Flutter

Kalau belum punya project Flutter untuk tugas ini:

```powershell
flutter create flutter_adfilter
cd flutter_adfilter
```

Lalu:
1. **Timpa/replace** `lib/main.dart` di project kamu dengan `lib/main.dart` dari folder ini.
2. Tambahkan dependency (jalankan di terminal, di dalam folder project Flutter):
   ```powershell
   flutter pub add http
   flutter pub add webview_flutter
   ```
   Perintah ini otomatis menulis versi yang kompatibel ke `pubspec.yaml` kamu — tidak perlu edit manual.
3. Jalankan:
   ```powershell
   flutter pub get
   flutter run
   ```

## Langkah 3 — WAJIB: izinkan koneksi HTTP (bukan HTTPS) khusus untuk testing lokal

Server Node.js kita jalan di `http://` (bukan `https://`). Android & iOS versi baru **memblokir** koneksi HTTP non-terenkripsi secara default. Ini bukan bug di kode kita, tapi kebijakan keamanan sistem operasi.

### Android
Buka `android/app/src/main/AndroidManifest.xml`, tambahkan atribut `android:usesCleartextTraffic="true"` pada tag `<application>`:

```xml
<application
    android:label="flutter_adfilter"
    android:usesCleartextTraffic="true"
    ...>
```

### iOS
Buka `ios/Runner/Info.plist`, tambahkan sebelum `</dict>` penutup terakhir:

```xml
<key>NSAppTransportSecurity</key>
<dict>
    <key>NSAllowsArbitraryLoads</key>
    <true/>
</dict>
```

> Catatan: ini hanya untuk keperluan development/tugas kuliah. Untuk aplikasi produksi, seharusnya API di-deploy dengan HTTPS asli.

## Langkah 4 — Sesuaikan "Alamat Server API" di aplikasi

Nilai default di aplikasi adalah `http://10.0.2.2:3000`. Ini alamat khusus yang berarti *"localhost milik komputer"* **tapi hanya berlaku kalau kamu menjalankan Android Emulator**. Sesuaikan tergantung cara testing kamu:

| Cara menjalankan Flutter | Isi "Alamat Server API" dengan |
|---|---|
| Android Emulator | `http://10.0.2.2:3000` (default, tidak perlu diubah) |
| iOS Simulator | `http://localhost:3000` |
| HP fisik (Android/iOS) via WiFi | `http://<IP-komputer-kamu>:3000` — cek IP dengan `ipconfig` di PowerShell (lihat "IPv4 Address"), HP dan komputer harus di WiFi yang sama |

## Cara pakai aplikasi

1. Pastikan backend Node.js sedang berjalan.
2. Isi/periksa "Alamat Server API" sesuai tabel di atas.
3. Isi "URL website yang ingin difilter", misalnya situs berita/komik yang banyak iklannya.
4. Tekan **"Filter & Buka"**.
5. Kartu statistik muncul (jumlah elemen iklan, skrip/redirect, handler klik yang dibersihkan), diikuti WebView menampilkan halaman yang sudah bersih.

## Troubleshooting singkat

- **"Tidak bisa terhubung ke server API"** → pastikan backend masih jalan, dan alamat API sudah benar sesuai tabel di atas (paling sering salah: pakai `localhost` padahal di Android Emulator harusnya `10.0.2.2`).
- **WebView blank/putih** → beberapa situs sangat bergantung JavaScript untuk merender kontennya; sistem kita menghapus semua `<script>` demi memblokir skrip pengalihan/pop-up, jadi situs seperti ini bisa tampil kosong. Ini batasan yang sama seperti disebutkan di README backend.
