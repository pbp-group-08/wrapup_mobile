<div align="center">

# WrapUp

### Solusi Patungan Beli untuk UMKM yang Ingin Naik Kelas ke Kemasan Ramah Lingkungan

[![Status](https://img.shields.io/badge/status-active-brightgreen)](#deployment)
[![Deployment](https://img.shields.io/badge/deployment-PWS-blue)](https://deandra-sulthan-wrapup.pws.cs.ui.ac.id)
[![Figma](https://img.shields.io/badge/design-Figma-F24E1E?logo=figma&logoColor=white)](https://www.figma.com/design/EfUN84sRjbwXeiXRltKVze/WrapUp?m=auto&t=NMA61nJoOGDJYv7M-1)
[![Public API](https://img.shields.io/badge/public%20API-wilayah.id-199900)](https://wilayah.id/)
[![Mock API](https://img.shields.io/badge/mock%20API-Django-092E20?logo=django&logoColor=white)](https://deandra-sulthan-wrapup.pws.cs.ui.ac.id/mock-api/)

</div>

---

## Daftar Isi

- [Anggota Tim](#anggota-tim)
- [Tentang WrapUp](#tentang-wrapup)
- [Perbandingan dengan Solusi Lain](#perbandingan-dengan-solusi-lain)
- [Modul Aplikasi](#modul-aplikasi)
- [Public API & Mock API](#public-api--mock-api)
- [Sumber Data Awal](#sumber-data-awal)
- [Peran Pengguna](#peran-pengguna)
- [Deployment](#deployment)
- [Menjalankan Secara Lokal](#menjalankan-secara-lokal)
- [AI Disclosure](#ai-disclosure)
- [Desain Figma](#desain-figma)

---

## Anggota Tim

| Nama | NPM |
|---|---|
| Deandra Sulthan Al Yudasswara | 2506592743 |
| Kemas Xavier Alvaresyah | 2506656886 |
| Davin Tristan Hansano | 2506620513 |
| Baby Akiko Gracia | 2506625224 |
| Rania Tsabitah Firsa | 2506616693 |

---

## Tentang WrapUp

<details open>
<summary><b>Untuk siapa aplikasi ini dibuat?</b></summary>
<br>

UMKM kecil seperti warung, katering rumahan, toko kue, atau pedagang online yang ingin beralih ke kemasan ramah lingkungan, serta pemasok kemasan alternatif yang ingin menjangkau UMKM kecil.
</details>

<details open>
<summary><b>Masalah apa yang ingin diselesaikan?</b></summary>
<br>

Pemasok kemasan ramah lingkungan (kertas daur ulang, serat mendong, pandan, bambu, dan sejenisnya) umumnya menetapkan minimum order dalam jumlah besar, misalnya 1000 pcs. Satu UMKM kecil biasanya hanya butuh dalam jumlah yang jauh lebih sedikit, sehingga tidak pernah bisa memenuhi syarat itu dan akhirnya kembali memakai kemasan plastik sekali pakai.
</details>

<details open>
<summary><b>Bagaimana WrapUp menyelesaikannya?</b></summary>
<br>

WrapUp menyediakan fitur **patungan pembelian**, tempat UMKM di wilayah yang sama menggabungkan kebutuhan mereka untuk bersama-sama mencapai minimum order pemasok. Sistem melacak komitmen tiap peserta secara otomatis, menghitung progres kampanye, dan mengubah status kampanye menjadi terkunci ketika target tercapai atau gagal ketika batas waktu terlewati.

Di luar fitur inti ini, WrapUp juga menyediakan:
- Katalog produk kemasan
- Profil dan verifikasi pemasok
- Sistem ulasan
- Papan kebutuhan bagi UMKM yang produknya belum tersedia di katalog
</details>

<details open>
<summary><b>Apa yang membuat aplikasi ini berbeda?</b></summary>
<br>

WrapUp bukan sekadar direktori atau marketplace kemasan. Nilai utamanya ada pada penghapusan beban koordinasi manual: patungan informal lewat grup WhatsApp biasanya berhenti karena selalu ada satu orang yang kerepotan menagih dan melacak siapa sudah membayar. WrapUp mengambil alih peran itu, sehingga UMKM cukup fokus pada komitmen jumlah pesanan.
</details>

---

## Perbandingan dengan Solusi Lain

| Fitur / Aspek | Patungan Konvensional | E-commerce Biasa | **WrapUp** |
|---|---|---|---|
| **Penyelesaian MOQ** | Mengandalkan inisiatif manual, sering gagal di tengah jalan | Tidak ada (umumnya jual satuan atau grosir dengan MOQ tinggi per toko) | Fitur **Patungan Beli** otomatis menggabungkan pesanan lintas UMKM hingga mencapai target |
| **Pelacakan & Penagihan** | Manual oleh satu orang koordinator, rawan salah dan konflik | Tidak ada fitur patungan | **Otomatis** melacak komitmen peserta, progres, dan status kampanye (terkunci / gagal) |
| **Fokus Produk** | Tidak spesifik, tergantung inisiatif masing-masing | Umum, mencakup berbagai jenis kemasan termasuk yang tidak ramah lingkungan | Khusus kemasan ramah lingkungan (kertas daur ulang, mendong, pandan, bambu, dan sejenisnya) |
| **Papan Kebutuhan** | Tidak ada wadah khusus | Hanya bisa cari produk yang sudah ada | Menyediakan **Papan Kebutuhan** untuk permintaan kemasan yang belum ada di katalog |

---

## Modul Aplikasi

| Modul | Deskripsi | PIC |
|---|---|---|
| **Katalog Produk Kemasan** | Pemasok mendaftarkan, mengubah, dan menghapus produk kemasan beserta harga, material, dan minimum order. Pengguna dapat mencari produk dan menyaring katalog berdasarkan material serta sifat food grade yang diambil dari mock API. | Davin |
| **Patungan Beli** | UMKM membuat kampanye patungan untuk satu produk dengan target jumlah dan batas waktu tertentu. UMKM lain bergabung dengan komitmen jumlah masing-masing tanpa reload halaman. Sistem menghitung progres secara otomatis dan mengubah status kampanye menjadi terkunci bila target tercapai, atau gagal bila melewati batas waktu. Daftar kampanye dapat disaring berdasarkan status, produk, material dan food grade (dari mock API), serta kampanye milik sendiri. Hanya akun UMKM yang dapat membuat dan bergabung ke kampanye; seluruh operasi buat, ubah, hapus, gabung, dan batal berjalan tanpa reload halaman (HTMX). Akses dibatasi decorator kepemilikan (403 dengan pesan jelas) dan rate limiting pada endpoint gabung dan buat kampanye. | Kemas |
| **Autentikasi dan Profil Pemasok** | Registrasi (UMKM atau Supplier), login, dan logout. Supplier membuat dan mengelola profil usaha (nama, deskripsi, provinsi, kota, alamat). Status verifikasi ditetapkan oleh admin. Daftar pemasok dapat dicari dan disaring berdasarkan lokasi dan status verifikasi. | Dean |
| **Review dan Rating Pemasok** | Pengguna yang login dapat memberi ulasan dan rating untuk pemasok, serta mengubah dan menghapus ulasannya sendiri tanpa reload halaman. | Baby |
| **Papan Kebutuhan UMKM** | UMKM memposting kebutuhan kemasan yang belum tersedia di katalog, mencakup jenis, jumlah, dan wilayah (provinsi dan kota dari wilayah.id). Penulis dapat mengubah, menghapus, dan menandai kebutuhan sebagai terpenuhi. | Rania |

---

## Public API & Mock API

Aplikasi ini menggunakan satu Public API dan satu mock API, karena tidak ditemukan Public API yang menyediakan data harga dan sifat material kemasan ramah lingkungan secara spesifik.

### Public API — wilayah.id
Menyediakan data wilayah administratif Indonesia (provinsi dan kabupaten/kota) berdasarkan Kepmendagri. Digunakan di modul Papan Kebutuhan untuk dropdown provinsi dan kota pada form, serta filter provinsi pada daftar kebutuhan.

```
GET https://wilayah.id/api/provinces.json
GET https://wilayah.id/api/regencies/<kode_provinsi>.json
```

Diakses dari server dengan `timeout=5`, lalu diteruskan ke frontend lewat `GET /needs/api/provinces/` dan `GET /needs/api/cities/<kode_provinsi>/`.
Dokumentasi: [wilayah.id](https://wilayah.id/)

### Mock API — app `mockapi` (satu project dengan WrapUp)
Menyediakan data harga dan katalog material kemasan yang tidak tersedia di Public API mana pun. Berupa app Django `mockapi` di project ini, bukan deployment terpisah.

```
GET /mock-api/
GET /mock-api/materials/
GET /mock-api/materials/<id>/
```

Filter yang didukung untuk `/mock-api/materials/`:

```
food_grade
water_resistant
name
biodegradable_level
price_max
```

Base URL: [deandra-sulthan-wrapup.pws.cs.ui.ac.id/mock-api/](https://deandra-sulthan-wrapup.pws.cs.ui.ac.id/mock-api/)

**Aturan akses:** modul lain **wajib** mengambil data material lewat HTTP request (`requests.get`) melalui helper `wrapup/materials_client.py` (`fetch_materials()` dan `fetch_material()`), **bukan** lewat `import mockapi.models` atau query ORM langsung. Alamat server dibaca dari environment variable `MOCKAPI_BASE_URL` (di PWS diisi dengan domain WrapUp sendiri).

**Mitigasi jika API eksternal gagal:** semua pemanggilan memakai `timeout=5`. Hasil yang berhasil disimpan di cache Django, dan jika request gagal, helper mengembalikan data cache terakhir. Jika cache juga kosong, helper mengembalikan list kosong dan mencatat warning, sehingga halaman tidak error 500.

---

## Sumber Data Awal

Data awal disimpan sebagai fixture di setiap app (`<app>/fixtures/initial_data.json`). Seluruh data adalah **data sintetis buatan tim** untuk keperluan demo, dengan total **86 data**. PWS tidak menjalankan baris `release` di `Procfile`, sehingga fixture dimuat manual satu kali lewat terminal PWS dengan `python manage.py loaddata <app>/fixtures/initial_data.json`. Database terpisah dari kode, jadi deploy berikutnya tidak menghapus data.

| Data | Jumlah | Fixture |
|---|---|---|
| Material kemasan (mock API) | 24 | `mockapi` |
| Produk katalog | 10 | `catalog` |
| Kampanye patungan | 8 | `groupbuy` |
| Komitmen patungan | 14 | `groupbuy` |
| Ulasan pemasok | 11 | `reviews` |
| Kebutuhan kemasan | 10 | `needs` |
| Akun pengguna | 7 | `accounts`, `reviews` |
| Profil pemasok | 2 | `suppliers` |

Data provinsi dan kota tidak disimpan di database, melainkan diambil langsung dari wilayah.id.

---

## Peran Pengguna

Aplikasi ini memiliki tiga peran utama, yaitu **UMKM, Supplier, dan Admin**, serta **Guest** sebagai pengguna yang belum melakukan autentikasi.

> Target utama aplikasi adalah **UMKM yang ingin menggunakan kemasan ramah lingkungan tetapi menghadapi kendala harga dan Minimum Order Quantity (MOQ)**. Aplikasi mengatasi masalah tersebut dengan menggabungkan kebutuhan beberapa UMKM melalui mekanisme **collective buying**, sehingga UMKM dapat memenuhi MOQ supplier dan memperoleh kemasan ramah lingkungan dengan harga yang lebih kompetitif.

<details>
<summary><b>UMKM — Target User Utama</b></summary>
<br>

UMKM merupakan target pengguna utama aplikasi, khususnya usaha kecil seperti warung makan, kedai minuman, bakery, catering, dan usaha kuliner lainnya yang membutuhkan kemasan untuk kegiatan operasional. UMKM seringkali membutuhkan kemasan dalam jumlah yang relatif kecil, sementara supplier menetapkan Minimum Order Quantity (MOQ) yang cukup tinggi. Hal ini dapat menjadi salah satu hambatan bagi UMKM untuk beralih ke kemasan yang lebih ramah lingkungan.

Melalui aplikasi ini, UMKM dapat:
- Melihat dan mencari katalog kemasan ramah lingkungan
- Melihat informasi dan profil supplier
- Membuat kebutuhan kemasan sesuai jumlah yang diperlukan
- Membuat / bergabung dalam **collective buying** dengan UMKM lain
- Melihat progress pemenuhan MOQ
- Memberi ulasan dan rating untuk supplier
</details>

<details>
<summary><b>Supplier</b></summary>
<br>

Supplier merupakan produsen atau distributor yang menyediakan kemasan ramah lingkungan, seperti kemasan berbahan bambu, kertas, serat alam, maupun material berkelanjutan lainnya. Supplier dapat memanfaatkan aplikasi untuk memperoleh permintaan dalam jumlah yang lebih besar melalui penggabungan kebutuhan beberapa UMKM.

Supplier dapat:
- Membuat dan mengelola profil usaha
- Menambahkan dan mengelola produk kemasan
- Menentukan harga dan Minimum Order Quantity (MOQ)
- Melihat kebutuhan dan collective buying yang sedang berlangsung (hanya UMKM yang dapat membuat atau bergabung ke kampanye patungan)
- Memperbarui informasi produk
- Menerima review dan rating dari UMKM
</details>

<details>
<summary><b>Admin</b></summary>
<br>

Admin merupakan pihak yang bertanggung jawab terhadap pengelolaan dan validitas platform.

Admin mengelola platform melalui Django admin (`/admin/`). Admin mampu:
- Mengelola data pengguna
- Memverifikasi supplier
- Mengelola data produk dan katalog
- Mengelola collective buying
- Memastikan informasi yang tersedia pada platform tetap valid dan terpercaya
</details>

<details>
<summary><b>Guest</b></summary>
<br>

Guest merupakan pengunjung yang belum melakukan login atau registrasi. Guest dapat mengakses informasi umum sebagai tahap awal sebelum menjadi pengguna terdaftar. Guest harus melakukan **registrasi dan login** untuk melakukan aktivitas seperti membuat kebutuhan, membuat atau bergabung dalam collective buying, serta memberikan review.

Guest dapat:
- Melihat katalog kemasan
- Melihat informasi supplier yang telah diverifikasi
- Melihat collective buying yang tersedia
- Melihat papan kebutuhan dan ulasan supplier
</details>

---

## Desain Figma

<div align="center">

[![Figma Design](https://img.shields.io/badge/Lihat_Desain-Figma-F24E1E?style=for-the-badge&logo=figma&logoColor=white)](https://www.figma.com/design/EfUN84sRjbwXeiXRltKVze/WrapUp?m=auto&t=NMA61nJoOGDJYv7M-1)

</div>

---

<div align="center">

Dibuat oleh **C08**

</div>