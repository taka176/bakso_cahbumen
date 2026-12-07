# Bakso Cahbumen — Aplikasi Pemesanan & Pengelolaan Menu Warung Bakso

Tugas Uji Level Kompetensi Keahlian (UKK) RPL — SMK Taruna Bhakti TA 2026/2027

---

## 📁 Struktur Workspace Proyek
```
QOQO/
├── database/
│   └── db_bakso_cahbumen.sql        # Skrip DDL + DML + Akun Pengujian
├── backend/
│   ├── src/                         # REST API Express.js + TypeScript Strict
│   ├── uploads/menu/                # Folder penyimpanan upload foto
│   ├── .env                         # Konfigurasi environment
│   ├── package.json
│   └── tsconfig.json
└── frontend/
    ├── lib/                         # Aplikasi Mobile Flutter + Provider
    └── pubspec.yaml
```

---

## 🔑 Akun Uji Coba

| Role | Email | Password |
| :--- | :--- | :--- |
| **Admin (Pemilik)** | `admin@cahbumen.com` | `admin123` |
| **Pelanggan** | `pelanggan@cahbumen.com` | `pelanggan123` |

---

## 🚀 Langkah Menjalankan Proyek di VS Code

### 1. Database MySQL
Pastikan MySQL sudah berjalan (misal via XAMPP). Import file database:
```bash
mysql -u root -p < database/db_bakso_cahbumen.sql
```

### 2. Backend (Node.js + Express + TypeScript)
Buka terminal VS Code:
```bash
cd backend
npm install
npm run dev
```
Backend akan berjalan di `http://localhost:5000`.

### 3. Frontend (Flutter)
Buka terminal baru di VS Code:
```bash
cd frontend
flutter pub get
flutter run
```
> **Catatan Endpoint Flutter:**
> - Android Emulator: default `http://10.0.2.2:5000/api`
> - HP Fisik: jalankan dengan
>   `flutter run --dart-define=API_BASE_URL=http://192.168.1.5:5000/api --dart-define=IMAGE_BASE_URL=http://192.168.1.5:5000/uploads`
> - Konfigurasi base URL berada di `frontend/lib/services/api_service.dart`.
