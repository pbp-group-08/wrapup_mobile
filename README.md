<div align="center">

<img src="assets/branding/wrapup-logo.png" alt="Logo WrapUp" width="320">

# WrapUp Mobile

### Aplikasi Flutter untuk Patungan Beli UMKM yang Ingin Naik Kelas ke Kemasan Ramah Lingkungan

[![Flutter](https://img.shields.io/badge/built%20with-Flutter-02569B?logo=flutter&logoColor=white)](https://flutter.dev/)
[![Web Service](https://img.shields.io/badge/web%20service-Django%20REST%20Framework-092E20?logo=django&logoColor=white)](#alur-integrasi-mobile-dan-web)
[![Website](https://img.shields.io/badge/website-PWS-blue)](https://deandra-sulthan-wrapup.pws.cs.ui.ac.id)
[![Figma](https://img.shields.io/badge/design-Figma-F24E1E?logo=figma&logoColor=white)](https://www.figma.com/design/EfUN84sRjbwXeiXRltKVze/WrapUp?m=auto&t=NMA61nJoOGDJYv7M-1)

</div>

---

## Daftar Isi

- [Anggota Tim](#anggota-tim)
- [Tentang WrapUp Mobile](#tentang-wrapup-mobile)
- [Modul Aplikasi](#modul-aplikasi)
- [Peran Pengguna](#peran-pengguna)
- [Alur Integrasi Mobile dan Web](#alur-integrasi-mobile-dan-web)
- [Daftar Endpoint](#daftar-endpoint)
- [Desain Figma](#desain-figma)
- [Tautan APK](#tautan-apk)
- [Video Promosi](#video-promosi)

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

## Tentang WrapUp Mobile

**WrapUp Mobile** adalah versi mobile dari situs web [WrapUp](https://deandra-sulthan-wrapup.pws.cs.ui.ac.id) yang dibangun di Proyek Tengah Semester. Aplikasi dibuat dengan Flutter dan memakai data yang sama dengan situs web: tidak ada data statis di dalam aplikasi, semuanya diambil dan dikirim lewat web service Django REST Framework (DRF) milik situs web tersebut.

<details open>
<summary><b>Untuk siapa aplikasi ini dibuat?</b></summary>
<br>

UMKM kecil seperti warung, katering rumahan, toko kue, atau pedagang online yang ingin beralih ke kemasan ramah lingkungan, serta pemasok kemasan alternatif yang ingin menjangkau UMKM kecil.
</details>

<details open>
<summary><b>Masalah apa yang ingin diselesaikan?</b></summary>
<br>

Pemasok kemasan ramah lingkungan (kertas daur ulang, serat mendong, pandan, bambu, dan sejenisnya) umumnya menetapkan minimum order (MOQ) dalam jumlah besar, misalnya 1000 pcs. Satu UMKM kecil biasanya hanya butuh dalam jumlah yang jauh lebih sedikit, sehingga tidak pernah bisa memenuhi syarat itu dan akhirnya kembali memakai kemasan plastik sekali pakai.
</details>

<details open>
<summary><b>Bagaimana WrapUp menyelesaikannya?</b></summary>
<br>

WrapUp menyediakan fitur **patungan pembelian**, tempat UMKM menggabungkan kebutuhan mereka untuk bersama-sama mencapai MOQ pemasok. Target kampanye patungan selalu sama dengan MOQ produk. Sistem melacak komitmen tiap peserta, menghitung progres, lalu mengubah status kampanye menjadi terkunci ketika target tercapai atau gagal ketika batas waktu terlewati.

Dengan aplikasi mobile, UMKM bisa memantau dan bergabung ke kampanye kapan saja dari ponsel, tanpa harus membuka situs web.
</details>

---

## Modul Aplikasi

Setiap anggota mengerjakan satu modul, melanjutkan modul yang sama dengan Proyek Tengah Semester. Satu modul mencakup endpoint DRF di proyek situs web Django dan halaman-halaman Flutter yang terhubung ke endpoint tersebut.

| Modul | Fitur di aplikasi mobile | PIC |
|---|---|---|
| **Autentikasi dan Profil Pemasok** | Registrasi (UMKM atau Supplier), login, dan logout. Supplier membuat dan mengelola profil usaha. Daftar pemasok dapat dicari dan disaring berdasarkan lokasi dan status verifikasi. | Dean |
| **Katalog Produk Kemasan** | Menampilkan daftar dan detail produk kemasan beserta harga, material, dan MOQ. Supplier menambah, mengubah, dan menghapus produk. Katalog dapat dicari dan disaring berdasarkan material. | Davin |
| **Patungan Beli** | Menampilkan daftar kampanye patungan beserta progres dan statusnya (terbuka, terkunci, gagal). UMKM membuat kampanye dengan komitmen jumlah sendiri, bergabung ke kampanye lain, mengubah deadline, membatalkan komitmen, dan membatalkan kampanye miliknya. Daftar dapat dicari dan disaring berdasarkan status, material, food grade, dan kampanye milik sendiri. | Kemas |
| **Review dan Rating Pemasok** | Pengguna yang login memberi ulasan dan rating untuk pemasok, serta mengubah dan menghapus ulasannya sendiri. | Baby |
| **Papan Kebutuhan UMKM** | UMKM memposting kebutuhan kemasan yang belum tersedia di katalog (jenis, jumlah, wilayah), lalu mengubah, menghapus, dan menandainya sebagai terpenuhi. | Rania |

---

## Peran Pengguna

Aplikasi memiliki dua peran yang dipakai di aplikasi mobile, yaitu **UMKM** dan **Supplier**, serta **Guest** sebagai pengguna yang belum login. **Admin** mengelola platform lewat situs web (Django admin) dan tidak memiliki antarmuka di aplikasi mobile.

<details>
<summary><b>UMKM, target pengguna utama</b></summary>
<br>

UMKM adalah usaha kecil seperti warung makan, kedai minuman, bakery, dan katering yang butuh kemasan dalam jumlah kecil. UMKM dapat:
- Melihat dan mencari katalog kemasan ramah lingkungan
- Melihat profil supplier
- Memposting kebutuhan kemasan di Papan Kebutuhan
- Membuat atau bergabung ke kampanye patungan dan memantau progres pemenuhan MOQ
- Memberi ulasan dan rating untuk supplier
</details>

<details>
<summary><b>Supplier</b></summary>
<br>

Supplier adalah produsen atau distributor kemasan ramah lingkungan. Supplier dapat:
- Membuat dan mengelola profil usaha
- Menambah dan mengelola produk beserta harga dan MOQ
- Melihat kebutuhan dan kampanye patungan yang sedang berlangsung (hanya UMKM yang dapat membuat atau bergabung ke kampanye)
- Menerima ulasan dan rating dari UMKM
</details>

<details>
<summary><b>Guest</b></summary>
<br>

Guest adalah pengunjung yang belum login. Guest dapat melihat katalog, profil supplier yang telah diverifikasi, kampanye patungan, Papan Kebutuhan, dan ulasan. Untuk membuat kebutuhan, membuat atau bergabung ke kampanye, dan memberi ulasan, pengguna harus registrasi dan login.
</details>

---

## Alur Integrasi Mobile dan Web

Data aplikasi tidak disimpan di aplikasi mobile. Seluruh data berada di database situs web WrapUp (PWS) dan diakses lewat web service Django REST Framework.

```
┌────────────────┐   HTTP + JSON   ┌──────────────────────────┐        ┌───────────────┐
│  Flutter app   │ ──────────────▶ │ Django REST Framework    │ ─────▶ │  Database     │
│  (wrapup_mobile)│ ◀────────────── │ (proyek web WrapUp, PWS) │ ◀───── │  (PostgreSQL) │
└────────────────┘                 └──────────────────────────┘        └───────────────┘
```

1. **Pengguna berinteraksi** dengan widget di aplikasi Flutter, misalnya membuka daftar kampanye atau menekan tombol gabung.
2. **Flutter memanggil endpoint** DRF di PWS lewat HTTP secara asinkron (`async`/`await`). Permintaan yang butuh login membawa kredensial sesi pengguna.
3. **Django REST Framework** memvalidasi permintaan, menerapkan aturan bisnis yang sama dengan situs web (misalnya target kampanye adalah MOQ dan komitmen tidak boleh melebihi sisa kuota), lalu membaca atau menulis data lewat serializer dan view/viewset.
4. **Respons JSON** dikembalikan ke Flutter. Aplikasi mengubahnya menjadi model Dart, lalu menampilkannya di widget. Jika permintaan ditolak, aplikasi menampilkan pesan kesalahan dari respons (misalnya `409` untuk aturan yang dilanggar).
5. **Satu sumber data.** Data yang dibuat di aplikasi mobile langsung terlihat di situs web, dan sebaliknya, karena keduanya memakai database dan aturan bisnis yang sama.

---

## Daftar Endpoint

> Base URL: `https://deandra-sulthan-wrapup.pws.cs.ui.ac.id`
>
> Semua endpoint mengikuti standar API bersama di `wrapup/api.py` (repo web): login memakai session Django (cookie), balasan sukses berisi objek atau `{"results": [...]}`, balasan gagal berbentuk `{"error": "..."}` atau `{"errors": {...}}` untuk validasi (400). Endpoint bertanda 🔒 butuh login.

### Autentikasi (Dean)

| Metode | Endpoint | Keterangan |
|---|---|---|
| POST | `/auth/api/register/` | Registrasi akun baru (UMKM atau Supplier) |
| POST | `/auth/api/login/` | Login, menyimpan cookie session |
| POST | `/auth/api/logout/` | Logout |
| GET 🔒 | `/auth/api/me/` | Data akun yang sedang login |

### Profil Pemasok (Dean)

| Metode | Endpoint | Keterangan |
|---|---|---|
| GET | `/suppliers/api/` | Daftar pemasok |
| GET | `/suppliers/api/<id>/` | Detail pemasok |
| GET / POST 🔒 | `/suppliers/api/profile/` | Lihat atau ubah profil pemasok milik sendiri |
| POST 🔒 | `/suppliers/api/create/` | Buat profil pemasok |
| POST 🔒 | `/suppliers/api/<id>/update/` | Ubah profil pemasok |
| POST 🔒 | `/suppliers/api/<id>/delete/` | Hapus profil pemasok |

### Katalog Produk (Davin)

| Metode | Endpoint | Keterangan |
|---|---|---|
| GET | `/catalog/api/products/` | Daftar produk kemasan |
| GET | `/catalog/api/products/<id>/` | Detail produk |
| POST 🔒 | `/catalog/api/products/create/` | Tambah produk |
| POST 🔒 | `/catalog/api/products/<id>/update/` | Ubah produk |
| POST 🔒 | `/catalog/api/products/<id>/delete/` | Hapus produk |

### Patungan Beli (Kemas)

| Metode | Endpoint | Keterangan |
|---|---|---|
| GET | `/groupbuy/api/campaigns/` | Daftar kampanye beserta progres dan status |
| GET | `/groupbuy/api/campaigns/<id>/` | Detail kampanye beserta daftar peserta |
| POST 🔒 | `/groupbuy/api/campaigns/create/` | Buat kampanye (`product`, `my_qty`, `deadline`), khusus UMKM |
| POST 🔒 | `/groupbuy/api/campaigns/<id>/update/` | Ubah deadline kampanye milik sendiri |
| POST 🔒 | `/groupbuy/api/campaigns/<id>/delete/` | Hapus kampanye milik sendiri |
| POST 🔒 | `/groupbuy/api/campaigns/<id>/join/` | Gabung ke kampanye (`qty`), khusus UMKM |
| POST 🔒 | `/groupbuy/api/commitments/<id>/cancel/` | Batalkan komitmen sendiri |
| GET 🔒 | `/groupbuy/api/supplier/campaigns/` | Kampanye untuk produk milik supplier yang login |

### Review dan Rating (Baby)

| Metode | Endpoint | Keterangan |
|---|---|---|
| GET | `/reviews/api/` | Daftar ulasan |
| GET | `/reviews/api/<id>/` | Detail ulasan |
| GET | `/reviews/api/supplier/<supplier_id>/` | Ulasan untuk satu pemasok |
| POST 🔒 | `/reviews/api/create/` | Tulis ulasan |
| POST 🔒 | `/reviews/api/supplier/<supplier_id>/create/` | Tulis ulasan untuk pemasok tertentu |
| POST 🔒 | `/reviews/api/<id>/update/` | Ubah ulasan milik sendiri |
| POST 🔒 | `/reviews/api/<id>/delete/` | Hapus ulasan milik sendiri |

### Papan Kebutuhan (Rania)

| Metode | Endpoint | Keterangan |
|---|---|---|
| GET | `/needs/api/needs/` | Daftar kebutuhan kemasan |
| GET | `/needs/api/needs/<id>/` | Detail kebutuhan |
| POST 🔒 | `/needs/api/needs/create/` | Posting kebutuhan baru |
| POST 🔒 | `/needs/api/needs/<id>/update/` | Ubah kebutuhan milik sendiri |
| POST 🔒 | `/needs/api/needs/<id>/delete/` | Hapus kebutuhan milik sendiri |
| POST 🔒 | `/needs/api/needs/<id>/fulfill/` | Tandai kebutuhan sebagai terpenuhi |

---

## Desain Figma

<div align="center">

[![Figma Design](https://img.shields.io/badge/Lihat_Desain-Figma-F24E1E?style=for-the-badge&logo=figma&logoColor=white)](https://www.figma.com/design/EfUN84sRjbwXeiXRltKVze/WrapUp?m=auto&t=NMA61nJoOGDJYv7M-1)

</div>

---

## Tautan APK

- **GitHub Release (versi tes):** https://github.com/pbp-group-08/wrapup_mobile/releases/tag/v0.1.0-test
- **Bitrise (halaman instal):** https://app.bitrise.io/app/907d7a86-3ad2-4945-9597-200239873083/installable-artifacts/24303910ab2ed68a/public-install-page/e3a628c4884ad20b81b949d1fb7d21cf

---

## Video Promosi

[![Tonton video promosi WrapUp](https://img.youtube.com/vi/DKFm0FhaC1k/maxresdefault.jpg)](https://youtu.be/DKFm0FhaC1k)

[WrapUp! PBP C08 (YouTube)](https://youtu.be/DKFm0FhaC1k)

---

<div align="center">

Dibuat oleh **C08**

</div>
