# Aplikasi Notifikasi, Profil & Chat Mahasiswa

Aplikasi mobile berbasis **Flutter** yang terintegrasi dengan **Firebase Authentication**, **Firebase Cloud Messaging (FCM)**, serta REST API **Flask** dan database **MySQL** untuk sinkronisasi profil mahasiswa, penerimaan notifikasi secara *real-time*, dan fitur **chat antar-pengguna** layaknya WhatsApp.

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
- **Fitur Chat & Kontak Kampus:** Memulai percakapan pribadi dengan mahasiswa atau dosen melalui pencarian kontak (`nama`, `email`, atau `NIM`), lengkap dengan daftar percakapan dan *badge* jumlah pesan belum dibaca di Dashboard.
- **Pesan Real-Time & Anti-Duplikasi:** Pengiriman pesan menggunakan *optimistic UI* (tampil dulu saat dikirim) dengan `client_id` unik agar tidak dobel saat dikirim ulang, serta pembaruan pesan lewat kombinasi *push* FCM dan *polling* otomatis (5 detik di ruang chat, 10 detik di daftar chat).
- **Status Centang & Notifikasi Chat Cerdas:** Indikator status pengiriman seperti WhatsApp (jam, centang satu `✓`, centang dua abu-abu `✓✓`, dan centang dua biru `✓✓` lewat sinyal *data-only* `chat_read`). Notifikasi dari ruang chat yang sama saling menggantikan melalui `tag` FCM dan tidak muncul sebagai *pop-up* saat ruang chat tersebut sedang dibuka.

---

## Struktur Folder Utama (`lib/`)

```text
lib/
├── api/
│   ├── api_config.dart              # Konfigurasi baseUrl API dan durasi timeout
│   └── api_service.dart             # Layanan HTTP terpusat (profil, notifikasi, dan chat)
├── models/
│   ├── app_notification.dart        # Model data notifikasi & pagination
│   ├── chat.dart                    # Model ChatUser, ChatMessage, Conversation, & MessageStatus
│   └── user_profile.dart            # Model data profil mahasiswa
├── screens/
│   ├── auth_wrapper.dart            # Pengarah halaman berdasarkan status login
│   ├── chat_list_screen.dart        # Halaman daftar percakapan & badge belum dibaca
│   ├── chat_room_screen.dart        # Halaman ruang chat, polling pesan, & status centang
│   ├── contacts_screen.dart         # Halaman pilih & cari kontak untuk memulai chat
│   ├── dashboard_screen.dart        # Halaman utama profil, ringkasan, serta badge notif & chat
│   ├── inbox_screen.dart            # Halaman daftar kotak masuk notifikasi
│   ├── login_screen.dart            # Halaman masuk dengan akun Google
│   └── profile_screen.dart          # Form ubah data profil mahasiswa
├── utils/
│   └── chat_format.dart             # Formatter jam, waktu daftar chat, & pemisah tanggal
├── widgets/
│   └── chat_widgets.dart            # Widget avatar, centang status, bubble pesan, & label tanggal
├── fcm_token_card.dart              # Kartu informasi token FCM perangkat
├── main.dart                        # Entry point aplikasi & inisialisasi Firebase
├── notification_detail_screen.dart  # Halaman detail pesan & penanda sudah dibaca
└── notification_service.dart        # Handler FCM (notif biasa, tag chat, & data-only chat_read)
```

*(Opsional: tambahkan `test/chat_test.dart` jika menjalankan unit test untuk model dan format waktu chat.)*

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
| `GET` | `/api/me/contacts` | Mengambil daftar user yang bisa diajak chat (mendukung query `?search=`) |
| `GET` | `/api/me/chats` | Mengambil daftar percakapan dan total pesan chat belum dibaca |
| `POST` | `/api/me/chats` | Membuka atau membuat ruang chat pribadi (`user_id`) |
| `GET` | `/api/me/chats/{id}/messages` | Mengambil isi pesan (mendukung `after_id` untuk pesan baru & `before_id` untuk pesan lama) |
| `POST` | `/api/me/chats/{id}/messages` | Mengirim pesan baru dengan `client_id` anti-duplikat |
| `PATCH` | `/api/me/chats/{id}/read` | Menandai seluruh pesan di ruang chat sebagai sudah dibaca (memicu sinyal `chat_read`) |

---

## Cara Menjalankan Aplikasi

### 1. Menjalankan Backend (Flask & MySQL)
1. Nyalakan layanan **MySQL** melalui **XAMPP** atau **Laragon**.
2. Pastikan **`schema.sql`** dan **`schema_chat.sql`** sudah di-import ke database proyek (`kampus_notif` atau sesuai konfigurasi `.env`) agar tabel **`conversations`**, **`conversation_members`**, dan **`messages`** tersedia.
3. Buka terminal di folder backend **`notification_api`**, aktifkan *virtual environment*, lalu jalankan server:
   ```bash
   venv\Scripts\activate
   python app.py
   ```
4. Pastikan server aktif pada `http://localhost:5000` (Web Admin) dan `http://10.0.2.2:5000/api` (Emulator Android), serta file `service-account.json` dan `.env` menggunakan kredensial lokal masing-masing.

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

*(Opsional)* Untuk memeriksa kode dan menjalankan unit test fitur chat (bila `test/chat_test.dart` ikut ditambahkan):
```bash
flutter analyze
flutter test test/chat_test.dart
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

4. **Menggunakan Fitur Chat**
   - Ketuk ikon **Chat** di kanan atas Dashboard atau kartu **Chat** untuk membuka daftar percakapan.
   - Tekan tombol hijau (**Chat baru**) di kanan bawah untuk membuka halaman **Pilih kontak**, lalu cari nama, email, atau NIM pengguna yang ingin diajak chat.
   - Ketik dan kirim pesan di ruang chat; indikator status berubah dari ikon jam (mengirim), `✓` (tersimpan di server), `✓✓` abu-abu (terkirim), hingga `✓✓` biru (dibaca lawan bicara).
   - Jika pengiriman gagal karena koneksi, ketuk gelembung pesan merah untuk mengirim ulang tanpa membuat pesan duplikat.
   - Saat ruang chat sedang tidak dibuka, pesan masuk akan muncul sebagai notifikasi push; mengetuk notifikasi tersebut langsung membuka ruang chat terkait.

5. **Logout**
   - Ketuk ikon **Logout** di pojok kanan atas Dashboard untuk keluar dari sesi akun sekaligus menghapus *FCM Token* perangkat dari server.

---

## Dokumentasi / Bukti Screenshot

### 1. Status Notifikasi

| Pesan Belum Dibaca | Pesan Sudah Dibaca |
| :---: | :---: |
| ![Pesan Belum Dibaca](screenshots/belum_dibaca.png) | ![Pesan Sudah Dibaca](screenshots/sudah_dibaca.png) |

### 2. Daftar Chat & Pilih Kontak

| Daftar Chat | Pilih Kontak |
| :---: | :---: |
| ![Daftar Chat](screenshots/daftar_chat.png) | ![Pilih Kontak](screenshots/pilih_kontak.png) |

### 3. Ruang Chat & Status Pesan

| Ruang Chat (Terkirim) | Ruang Chat (Sudah Dibaca) |
| :---: | :---: |
| ![Ruang Chat Terkirim](screenshots/ruang_chat.png) | ![Ruang Chat Dibaca](screenshots/chat_dibaca.png) |