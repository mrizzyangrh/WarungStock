# Catatan Perubahan Katalog Bahan Sembako

perubahan katalog dan timeout untuk ditinjau sebelum
perubahan di-commit.

## Perubahan kode

### `lib/services/api_service.dart`

- Request daftar tetap memakai REST API publik DummyJSON:
  `GET https://dummyjson.com/products/category/groceries`.
- Produk API yang dikenali sebagai bahan pangan dipertahankan dan beberapa nama
  diterjemahkan, misalnya `Water` menjadi `Air Mineral`, `Rice` menjadi `Beras`,
  `Eggs` menjadi `Telur`, `Cooking Oil` menjadi `Minyak Goreng`, dan
  `Nescafe Coffee` menjadi `Kopi Nescafe`.
- DummyJSON tidak menyediakan 30 lebih jenis sembako Indonesia. Karena itu,
  service menambahkan 31 item demo lokal—antara lain gula, mi instan, beras,
  air mineral, telur, kopi, minyak, tepung, dan bumbu—jika respons API memiliki
  minimal satu produk yang cocok. Jumlah katalog kemudian lebih dari 30.
- Jika API sukses tetapi tidak ada produk yang cocok, hasil tetap kosong dan
  UI dapat menampilkan empty state.
- Item lokal memiliki ID negatif supaya tidak bertabrakan dengan ID DummyJSON.
  `getProductById()` mencari item lokal terlebih dahulu agar halaman detailnya
  bisa dibuka.
- Semua item lokal kini memiliki URL `thumbnail` dan gambar detail dari CDN
  gambar publik DummyJSON (`cdn.dummyjson.com`). Foto digunakan sebagai
  ilustrasi katalog; beberapa gambar bukan foto produk yang persis sama, jadi
  bukan foto atau bukti stok pemasok. Data produk lokal, harga, merek, dan stok
  tetap data demonstrasi.
- Tampilan kartu dan halaman detail tetap menggunakan gambar jaringan, dengan
  fallback ikon jika URL gambar gagal dimuat atau koneksi tidak tersedia.
- Harga, merek, stok, dan deskripsi item lokal adalah data demonstrasi, bukan
  data pemasok atau harga pasar terverifikasi. DummyJSON juga hanya API contoh.
- Timeout koneksi dinaikkan menjadi **20 detik** dan timeout respons menjadi
  **30 detik** (sebelumnya 10 detik), agar koneksi lambat mendapat waktu lebih
  panjang. Timeout lebih panjang tidak memperbaiki jaringan yang terputus.

### `lib/screens/products/product_list_screen.dart`

- Label sumber katalog menjelaskan bahwa isinya gabungan data DummyJSON dan
  data contoh lokal.
- Bar informasi katalog memakai layout fleksibel agar tidak overflow ketika
  judul jumlah produk dan label sumber tampil bersamaan pada layar sempit.

### Test

- `test/api_test.dart` memeriksa endpoint kategori, jumlah data API dan 31 item
  lokal, nama terjemahan, serta pengambilan detail item lokal.
- `test/product_list_screen_test.dart` memeriksa judul, jumlah barang, harga,
  dan kartu katalog yang sudah diperluas.
- Test menggunakan mock response; tidak bergantung pada internet atau
  ketersediaan server DummyJSON.

## Ketentuan proyek

Perubahan ini tidak mengubah Firebase Auth, Firestore CRUD, Provider, navigasi,
Future/Stream, maupun aturan sorting Firestore. Tinjau perubahan lain di
worktree dan stage hanya file yang memang ingin disertakan dalam commit.

## Verifikasi

Setelah perubahan terakhir, verifikasi dengan:

```bash
flutter analyze
flutter test
```
