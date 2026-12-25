# natarmia_hijab

Aplikasi penjualan hijab Natarmia (Flutter).

## Tampilan

![Kolase tampilan Natarmia Hijab](screenshots/kolase.png)

| Beranda | Detail produk | Produk | Keranjang |
|---|---|---|---|
| <img src="screenshots/01_beranda.png" width="180"> | <img src="screenshots/03_detail.png" width="180"> | <img src="screenshots/02_produk.png" width="180"> | <img src="screenshots/04_keranjang.png" width="180"> |

| Validasi form | Kelola produk | Daftar akun | Konfirmasi hapus |
|---|---|---|---|
| <img src="screenshots/06_form_validasi.png" width="180"> | <img src="screenshots/05_kelola_produk.png" width="180"> | <img src="screenshots/07_daftar.png" width="180"> | <img src="screenshots/08_konfirmasi_hapus.png" width="180"> |

## Fitur

- Beranda: banner koleksi, kategori bergambar, Koleksi Terbaru, Produk Unggulan.
- Produk: pencarian (nama, kategori, warna), filter kategori, dan urutan harga/diskon.
- Detail produk: pilih warna dan jumlah, tambah ke keranjang, atau pesan via WhatsApp.
- Keranjang: warna wajib dipilih, catatan per item, total hemat, checkout via WhatsApp.
- Kelola Produk (CRUD) dengan deskripsi, daftar warna, label BARU, dan link gambar.
- Tema mengikuti logo Natarmia (dusty rose, mocha, krem) dan ikon aplikasi dari logo.

## Ikon aplikasi

Sumber ikon ada di `assets/icon/`. Setelah mengganti logo, buat ulang ikon:

```bash
dart run flutter_launcher_icons
```

## Menambah produk bawaan

Tambahkan produk ke `dummyProducts` (`lib/models/product.dart`), lalu naikkan
`ProductRepository.catalogVersion` dan catat id-nya di `_introducedIn`
(`lib/services/product_service.dart`). Produk baru otomatis ikut masuk ke
katalog yang sudah tersimpan di Firestore maupun penyimpanan lokal.

## Penyimpanan data

Data aplikasi disimpan permanen dengan **Firebase**:

| Data | Firebase | Lokasi |
| --- | --- | --- |
| Akun & sesi login | Authentication (email/password) | — |
| Profil pengguna (nama, email, WhatsApp) | Cloud Firestore | `users/{uid}` |
| Produk katalog (CRUD) | Cloud Firestore | `products/{id}` |
| Keranjang belanja | Cloud Firestore | `carts/{uid}` |

Bila Firebase belum dikonfigurasi (mis. saat pengujian otomatis atau
dijalankan di Windows desktop), aplikasi otomatis memakai penyimpanan lokal
cadangan (SharedPreferences) agar tetap bisa dijalankan.

## Menyiapkan Firebase

1. Buat proyek di <https://console.firebase.google.com>.
2. Aktifkan **Authentication** → Sign-in method → **Email/Password**.
3. Buat database **Cloud Firestore**.
4. Daftarkan aplikasi Android dengan package name
   `com.example.natarmia_hijab`, lalu pasang Firebase CLI dan jalankan:

   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```

   Perintah ini menimpa `lib/firebase_options.dart` dengan konfigurasi asli
   proyek Anda. (Alternatif: isi manual nilai di file tersebut dari
   Firebase Console → Project settings.)

5. Aturan Firestore sudah tersedia di `firestore.rules` (deploy dengan
   `firebase deploy --only firestore:rules`). Ringkasannya:

   ```
   rules_version = '2';
   service cloud.firestore {
     match /databases/{database}/documents {
       match /users/{uid} {
         allow read, write: if request.auth != null && request.auth.uid == uid;
       }
       match /carts/{uid} {
         allow read, write: if request.auth != null && request.auth.uid == uid;
       }
       match /products/{product} {
         allow read: if true;
         allow write: if request.auth != null;
       }
       match /meta/{doc} {
         allow read, write: if request.auth != null;
       }
     }
   }
   ```

   > Untuk produksi, batasi penulisan produk hanya untuk admin.

## Menjalankan

```bash
flutter pub get
flutter run
```

## Pengujian

```bash
flutter test
flutter analyze
```
