# Student Companion 📚

Aplikasi mobile untuk mahasiswa: kelola **kuliah, tugas, dan keuangan** dalam satu genggaman.

## ✨ Fitur Utama

| Tab | Fitur |
|-----|-------|
| **Beranda** | Greeting, tanggal, kartu "Tambah Cepat" (Transaksi / Tugas / Catatan / AI), ringkasan keuangan |
| **Jadwal** | Jadwal kuliah harian + detail kelas (dosen, ruangan, waktu, materi, catatan, link Drive) |
| **Tugas** | Daftar tugas dengan tingkat prioritas & deadline |
| **Keuangan** | Saldo, transaksi harian, statistik & anggaran |

Plus:
- **Splash screen** dengan animasi logo + progress bar
- **Quick add** via bottom sheet (pola percakapan AI untuk Transaksi/Tugas/Catatan)
- **Empty states** (Tugas, Jadwal, Keuangan, Beranda) + loading skeleton + error/sync state
- **Onboarding** (3 step) + **Keamanan PIN** + sinkronisasi **Google Sheets**

## 🎨 Design System

Sesuai desain Figma (file `UOD7AaWgVKHsQ1TOAUMVfr`):
- Palet hijau: primary `#2d6a4f`, background `#f2f7f5`, text `#1b2e25`
- Tipografi: **Inter** (tab utama) + **Plus Jakarta Sans** (overlay quick add)
- Kartu rounded 16–24px dengan soft shadow
- Ukuran layar 400×900

## 🛠️ Teknologi

- [Flutter](https://flutter.dev) (Dart)
- [google_fonts](https://pub.dev/packages/google_fonts) — loading font Inter & Plus Jakarta Sans saat runtime

## 🚀 Menjalankan

```bash
# 1. Install Flutter (lihat https://docs.flutter.dev/get-started/install)
# 2. Clone repo
git clone https://github.com/AhmadRifai19/student-companion.git
cd student-companion

# 3. Jalankan
flutter pub get
flutter run
```

Perangkat: Android / iOS / Desktop / Web (`flutter run -d chrome`).

## 📁 Struktur Proyek

```
lib/
├── main.dart              # App shell + 4 tab (Beranda, Jadwal, Tugas, Keuangan)
└── screens/
    └── splash_screen.dart # Splash screen dengan animasi
```

## 📄 Lisensi

Proprietary / private.
