# Aplikasi Notifikasi & Profil Mahasiswa

Aplikasi mobile berbasis **Flutter** yang terintegrasi dengan **Firebase Authentication**, **Firebase Cloud Messaging (FCM)**, serta REST API **Flask** dan database **MySQL** untuk sinkronisasi profil mahasiswa dan penerimaan notifikasi secara *real-time*.

## Identitas Mahasiswa
- **Nama:** Aditya Ramadhan Khiang
- **NIM:** 1124160084
- **Kelas:** TI24-P SE 2
- **Program Studi:** Teknik Informatika — Software Engineering
- **Institusi:** Institut Bina Sarana Global

---

## Fitur Utama
- **Autentikasi Akun Google:** Login menggunakan Firebase Authentication dengan pengiriman *Bearer ID Token* otomatis pada setiap *request* ke backend Flask.
- **Sinkronisasi Profil Mahasiswa:** Mengambil dan memperbarui data profil (`name`, `nim`, `prodi`, `angkatan`, `phone`) ke database MySQL beserta validasi input dari server.
- **Registrasi Perangkat Otomatis:** Mendaftarkan *FCM Token* perangkat ke server saat login dan menghapusnya otomatis saat *logout* agar perangkat tidak lagi menerima notifikasi akun sebelumnya.
- **Push Notification Real-Time:** Menerima notifikasi dari Web Admin dalam tiga kondisi aplikasi: aktif (*foreground*), berjalan di latar belakang (*background*), maupun tertutup (*terminated*).
- **Kotak Masuk & Status Baca:** Menampilkan daftar riwayat notifikasi, jumlah pesan belum dibaca (*badge* ikon lonceng), serta menandai pesan sudah dibaca secara otomatis ketika dibuka.

---

## Struktur Folder Utama (`lib/`)

```text
lib/
├── api/
│   ├── api_config.dart              # Konfigurasi baseUrl API dan durasi timeout
│   └── api_service.dart             # Layanan HTTP terpusat dengan Bearer token Firebase
├── models/
│   ├── app_notification.dart        # Model data notifikasi & pagination
│   └── user_profile.dart            # Model data profil mahasiswa
├── screens/
│   ├── auth_wrapper.dart            # Pengarah halaman berdasarkan status login
│   ├── dashboard_screen.dart        # Halaman utama profil, ringkasan, dan badge notifikasi
│   ├── inbox_screen.dart            # Halaman daftar kotak masuk notifikasi
│   ├── login_screen.dart            # Halaman masuk dengan akun Google
│   └── profile_screen.dart          # Form ubah data profil mahasiswa
├── fcm_token_card.dart              # Kartu informasi token FCM perangkat
├── main.dart                        # Entry point aplikasi & inisialisasi Firebase
├── notification_detail_screen.dart  # Halaman detail pesan & penanda sudah dibaca
└── notification_service.dart        # Handler FCM (foreground, background, terminated)
```

---

## Daftar Endpoint REST API

| Method | Endpoint | Fungsi |
| :--- | :--- | :--- |
| `POST` | `/api/me/login` | Mencatat sesi login user ke MySQL dan mengambil profil |
| `GET` | `/api/me` | Mengambil data profil mahasiswa yang sedang login |
| `PUT` | `/api/me` | Memperbarui data profil mahasiswa (`name`, `nim`, `prodi`, `angkatan`, `phone`) |
| `POST` | `/api/me/devices` | Mendaftarkan *FCM Token* perangkat ke server |
| `DELETE` | `/api/me/devices/{token}` | Menghapus *FCM Token* perangkat saat *logout* |
| `GET` | `/api/me/notifications` | Mengambil daftar notifikasi dan jumlah pesan belum dibaca |
| `PATCH` | `/api/me/notifications/{id}/read` | Menandai satu notifikasi sebagai sudah dibaca |
| `PATCH` | `/api/me/notifications/read-all` | Menandai seluruh notifikasi sebagai sudah dibaca |

---

## Cara Menjalankan Aplikasi

### 1. Menjalankan Backend (Flask & MySQL)
1. Nyalakan layanan **MySQL** melalui **XAMPP** atau **Laragon**.
2. Buka terminal di folder backend **`notification_api`**, aktifkan *virtual environment*, lalu jalankan server:
   ```bash
   venv\Scripts\activate
   python app.py
   ```
3. Pastikan server aktif pada `http://localhost:5000` (Web Admin) dan `http://10.0.2.2:5000/api` (Emulator Android).

### 2. Membuka Akses Publik dengan ngrok *(Opsional — untuk Beda Jaringan / Antar-Perangkat)*
Gunakan **ngrok** apabila aplikasi dijalankan pada HP fisik dengan jaringan internet berbeda (paket data seluler atau Wi-Fi terpisah) agar tetap terhubung ke server Flask lokal:
1. Pastikan **ngrok** sudah terpasang dan *authtoken* telah terdaftar (`ngrok config add-authtoken <TOKEN_NGROK>`).
2. Buka terminal baru (biarkan server `python app.py` tetap berjalan), lalu jalankan tunnel ke port `5000`:
   ```bash
   ngrok http 5000
   ```
3. Salin URL publik HTTPS yang muncul pada baris **`Forwarding`** (contoh: `https://a1b2-36-72-10-5.ngrok-free.app`).
4. *(Catatan untuk pengujian antar-perangkat)*: Pastikan perangkat klien menggunakan file konfigurasi Firebase yang sama (`android/app/google-services.json` dan `lib/firebase_options.dart`) agar *FCM Token* dikenali oleh server.

### 3. Menjalankan Aplikasi Flutter
1. Buka terminal di folder proyek **`pertemuan_11`**.
2. Unduh seluruh dependensi lalu jalankan aplikasi sesuai skenario pengujian:
   ```bash
   flutter pub get

   # 1. Menjalankan di Android Emulator
   flutter run

   # 2. Menjalankan di HP Fisik dalam satu jaringan Wi-Fi (sesuaikan IPv4 laptop)
   flutter run --dart-define=API_BASE_URL=[http://192.168.1.10:5000/api](http://192.168.1.10:5000/api)

   # 3. Menjalankan di HP Fisik beda jaringan menggunakan URL ngrok
   flutter run --dart-define=API_BASE_URL=[https://a1b2-36-72-10-5.ngrok-free.app/api](https://a1b2-36-72-10-5.ngrok-free.app/api)
   ```

---

## Cara Menggunakan Aplikasi

1. **Login dengan Akun Google**
   - Buka aplikasi pada emulator atau HP Android, lalu ketuk tombol **Masuk dengan Google**.
   - Pilih akun Google yang aktif. Aplikasi akan otomatis menyinkronkan profil ke database MySQL, mendaftarkan *FCM Token* perangkat, dan menampilkan halaman **Dashboard**.

2. **Melengkapi & Mengubah Profil Mahasiswa**
   - Apabila data NIM dan Program Studi belum diisi, ketuk kartu peringatan **Lengkapi profil Anda** atau pilih menu **Ubah profil** di halaman Dashboard.
   - Lengkapi kolom **Nama Lengkap**, **NIM**, **Program Studi**, **Angkatan**, dan **No. HP**, lalu tekan **Simpan Profil**. Data akan tersimpan ke server dan langsung diperbarui pada tampilan Dashboard.

3. **Menerima & Membaca Notifikasi**
   - Kirim notifikasi dari **Web Admin** (`http://localhost:5000`) ke akun mahasiswa yang sedang login.
   - Notifikasi akan muncul pada bilah status Android dan angka merah (*badge*) pada ikon lonceng di kanan atas Dashboard bertambah secara otomatis.
   - Ketuk ikon lonceng atau kartu **Kotak Masuk** untuk membuka daftar pesan. Pesan yang belum dibaca ditandai dengan judul cetak tebal.
   - Ketuk salah satu pesan untuk membuka halaman **Detail Notifikasi**; status pesan otomatis berubah menjadi **sudah dibaca** dan jumlah *badge* berkurang.

4. **Logout**
   - Ketuk ikon **Logout** di pojok kanan atas Dashboard untuk keluar dari sesi akun sekaligus menghapus *FCM Token* perangkat dari server.

---

## Dokumentasi / Bukti Screenshot Status Pesan

| Pesan Belum Dibaca | Pesan Sudah Dibaca |
| :---: | :---: |
| ![Pesan Belum Dibaca](screenshots/belum_dibaca.png) | ![Pesan Sudah Dibaca](screenshots/sudah_dibaca.png) |