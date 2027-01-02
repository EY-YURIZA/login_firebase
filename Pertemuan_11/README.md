# Aplikasi Notifikasi, Profil, Chat, Pelacak Lari & Asisten Suara AI (SuaraLokal)

Aplikasi mobile berbasis **Flutter** yang terintegrasi dengan **Firebase Authentication**, **Firebase Cloud Messaging (FCM)**, **OpenStreetMap**, serta REST API **Flask** dan database **MySQL** untuk sinkronisasi profil mahasiswa, penerimaan notifikasi secara *real-time*, fitur **chat antar-pengguna** layaknya WhatsApp, **pelacak lari berbasis GPS** dengan riwayat per akun, dan asisten suara serta **chat AI (SuaraLokal)** berbasis **Whisper**, **Ollama**, dan **Piper TTS**.

## Identitas Mahasiswa
- **Nama:** Aditya Ramadhan Khiang
- **NIM:** 1124160084
- **Kelas:** TI24-P SE 2
- **Program Studi:** Teknik Informatika — Software Engineering
- **Institusi:** Institut Bina Sarana Global

---

## Fitur Utama

### Notifikasi, Profil & Chat
- **Autentikasi Akun Google:** Login menggunakan Firebase Authentication dengan pengiriman *Bearer ID Token* otomatis pada setiap *request* ke backend Flask.
- **Sinkronisasi Profil Mahasiswa:** Mengambil dan memperbarui data profil (`name`, `nim`, `prodi`, `angkatan`, `phone`) ke database MySQL beserta validasi input dari server.
- **Registrasi Perangkat Otomatis:** Mendaftarkan *FCM Token* perangkat ke server saat login dan menghapusnya otomatis saat *logout* agar perangkat tidak lagi menerima notifikasi akun sebelumnya.
- **Push Notification Real-Time:** Menerima notifikasi dari Web Admin dalam tiga kondisi aplikasi: aktif (*foreground*), berjalan di latar belakang (*background*), maupun tertutup (*terminated*).
- **Kotak Masuk & Status Baca:** Menampilkan daftar riwayat notifikasi, jumlah pesan belum dibaca (*badge*), serta menandai pesan sudah dibaca secara otomatis ketika dibuka.
- **Fitur Chat & Kontak Kampus:** Memulai percakapan pribadi dengan mahasiswa atau dosen melalui pencarian kontak (`nama`, `email`, atau `NIM`), lengkap dengan daftar percakapan, *badge* jumlah pesan belum dibaca di Dashboard, dan aktivitas terbaru gabungan.
- **Pesan Real-Time & Anti-Duplikasi:** Pengiriman pesan menggunakan *optimistic UI* (tampil dulu saat dikirim) dengan `client_id` unik agar tidak dobel saat dikirim ulang, serta pembaruan pesan lewat kombinasi *push* FCM dan *polling* otomatis (5 detik di ruang chat, 10 detik di daftar chat).
- **Status Centang & Notifikasi Chat Cerdas:** Indikator status pengiriman seperti WhatsApp (jam, centang satu `✓`, centang dua abu-abu `✓✓`, dan centang dua biru `✓✓` lewat sinyal *data-only* `chat_read`). Notifikasi dari ruang chat yang sama saling menggantikan melalui `tag` FCM dan tidak muncul sebagai *pop-up* saat ruang chat tersebut sedang dibuka.

### Pelacak Lari (GPS & OpenStreetMap)
- **Pelacakan Real-Time di Peta:** Menampilkan posisi saat ini, jalur lari, titik awal, dan penanda tiap kilometer di atas peta **OpenStreetMap** (`flutter_map`, tanpa API key) dengan alur lengkap: **Siap lari → Sedang lari ⇄ Jeda → Ringkasan → Simpan**.
- **Perhitungan Haversine & Penyaring GPS:** Menghitung jarak, durasi aktif (tanpa waktu jeda), *pace* kini (30 detik terakhir), *pace* rata-rata, serta *split* per kilometer langsung di HP secara *offline*. Titik GPS disaring berdasarkan akurasi (`≤ 25 m`), perpindahan minimum (`≥ 3 m`), dan kecepatan maksimum wajar (`≤ 12 m/s`) untuk mencegah lompatan sinyal.
- **Foreground Service Latar Belakang:** Pelacakan GPS tetap aktif di Android saat layar dimatikan atau aplikasi diminimalkan melalui *foreground service* dengan notifikasi tetap (`"Sedang lari"`).
- **Label Nama Jalan Otomatis:** Menampilkan nama jalan lokasi saat ini dan lokasi awal melalui *reverse geocoding* (dibatasi maksimal 1 kali setiap 45 detik agar hemat baterai dan kuota; pelacakan tetap berjalan tanpa internet).
- **Penyimpanan Idempoten & Riwayat per User:** Seluruh ringkasan, *split*, dan titik GPS dikirim sekali saat menekan **Simpan** menggunakan `client_id` unik sehingga pengiriman ulang tidak membuat data dobel. Halaman **Riwayat** menampilkan total akumulasi (jarak, durasi, jumlah lari, 7 hari terakhir), *thumbnail* jalur (`CustomPainter`), *pagination* (`before_id`), halaman detail jalur lengkap, dan fitur hapus.
- **Monitoring Web Admin (`/runs`):** Riwayat lari seluruh pengguna dapat dipantau melalui Web Admin lengkap dengan pencarian nama/email, total ringkasan, *split* per kilometer, dan tampilan jalur berbasis SVG.

### Asisten Suara & Chat AI (SuaraLokal)
- **Input Suara & Teks Fleksibel:** Pengguna dapat bertanya melalui rekaman mikrofon (WAV 16 kHz mono, batas otomatis 55 detik dari batas server 60 detik / 5 MB) maupun mengetik pertanyaan langsung di kolom chat.
- **Speech-to-Text (STT) Lokal:** Backend mengonversi audio WAV (dibaca langsung menggunakan `wave` + `numpy`) menjadi teks Bahasa Indonesia menggunakan `faster-whisper` (model `small`, mode CPU `int8`).
- **Jawaban AI Streaming:** Pertanyaan dan riwayat maksimal **8 pesan terakhir** dikirim ke **Ollama** (`llama3.2:3b`) dengan respons *streaming* berformat `application/x-ndjson` sehingga jawaban muncul bertahap di gelembung chat.
- **Text-to-Speech (TTS) Otomatis:** Teks jawaban AI (dibersihkan dari karakter markdown) diubah menjadi audio `audio/wav` menggunakan **Piper TTS** (`id_ID-news_tts-medium.onnx`) dan diputar otomatis di aplikasi, lengkap dengan tombol hentikan suara dan hapus percakapan.
- **Dukungan Mode Lokal & Proxy:** Blueprint `voice_api.py` mendukung mode lokal maupun penerusan ke server proxy lewat konfigurasi `.env` (`VOICE_MODE=local` atau `VOICE_MODE=proxy`), disertai endpoint pengecekan kesehatan layanan (`/api/me/voice/health`).

---

## Struktur Folder Utama

```text
pertemuan_11/
├── lib/
│   ├── api/
│   │   ├── api_config.dart              # Konfigurasi baseUrl API dan durasi timeout
│   │   └── api_service.dart             # Layanan HTTP terpusat (profil, notifikasi, chat, lari, SuaraLokal)
│   ├── models/
│   │   ├── activity.dart                # Model gabungan aktivitas terbaru (chat & notifikasi)
│   │   ├── app_notification.dart        # Model data notifikasi & pagination
│   │   ├── chat.dart                    # Model ChatUser, ChatMessage, Conversation, & MessageStatus
│   │   ├── run.dart                     # Model RunPoint, RunSplit, RunSummary, RunDetail, RunTotals, & formatter
│   │   ├── user_profile.dart            # Model data profil mahasiswa
│   │   └── voice_message.dart           # Model VoiceStage, VoiceTurn, & VoiceMessage
│   ├── screens/
│   │   ├── auth_wrapper.dart            # Pengarah halaman berdasarkan status login
│   │   ├── chat_list_screen.dart        # Halaman daftar percakapan & badge belum dibaca
│   │   ├── chat_room_screen.dart        # Halaman ruang chat, polling pesan, & status centang
│   │   ├── contacts_screen.dart         # Halaman pilih & cari kontak untuk memulai chat
│   │   ├── dashboard_screen.dart        # Halaman utama profil, chat, Lari & Riwayat, SuaraLokal, statistik, aksi cepat
│   │   ├── inbox_screen.dart            # Halaman daftar kotak masuk notifikasi
│   │   ├── login_screen.dart            # Halaman masuk dengan akun Google
│   │   ├── profile_screen.dart          # Form ubah data profil mahasiswa
│   │   ├── run_detail_screen.dart       # Halaman detail lari (jalur penuh, split, & hapus)
│   │   ├── run_history_screen.dart      # Halaman riwayat lari per user & pagination
│   │   ├── run_screen.dart              # Halaman pelacak lari (Siap, Sedang lari, Jeda, Ringkasan)
│   │   └── voice_assistant_screen.dart  # Halaman asisten suara & chat AI (SuaraLokal)
│   ├── services/
│   │   ├── location_service.dart        # Izin lokasi, foreground service GPS, & reverse geocoding
│   │   └── run_tracker.dart             # Logika murni Dart (Haversine, filter GPS, jeda, split)
│   ├── utils/
│   │   └── chat_format.dart             # Formatter jam, waktu daftar chat, & pemisah tanggal
│   ├── widgets/
│   │   ├── chat_widgets.dart            # Widget avatar, centang status, bubble pesan, & label tanggal
│   │   ├── dashboard_widgets.dart       # Widget kartu, ikon, statistik, aktivitas, & aksi cepat dashboard
│   │   └── run_widgets.dart             # Palet lari, RunMap (OSM), RouteThumbnail, & SplitBars
│   ├── fcm_token_card.dart              # Kartu informasi token FCM perangkat
│   ├── main.dart                        # Entry point aplikasi & inisialisasi Firebase
│   ├── notification_detail_screen.dart  # Halaman detail pesan & penanda sudah dibaca
│   └── notification_service.dart        # Handler FCM (notif biasa, tag chat, & data-only chat_read)
└── test/
    └── run_test.dart                    # 13 unit test untuk RunTracker, formatter, & parsing JSON lari
```

*(Opsional: tambahkan `test/chat_test.dart` jika menjalankan unit test untuk model dan format waktu chat.)*

---

## Dependensi Utama (`pubspec.yaml`)
- **Autentikasi, Push & Backend:** `firebase_core`, `firebase_auth`, `firebase_messaging`, `flutter_local_notifications`, `cloud_firestore`, `http`
- **Pelacak Lari & Peta:** `geolocator`, `flutter_map`, `latlong2`, `geocoding`, `url_launcher` (untuk tautan atribusi `© OpenStreetMap` dan tombol telepon di ruang chat)
- **Asisten Suara & Chat AI (SuaraLokal):** `record`, `path_provider`, `audioplayers` *(dengan izin `RECORD_AUDIO` di `AndroidManifest.xml` dan `minSdk` umumnya minimal `24` di Android)*

---

## Daftar Endpoint REST API

### Aplikasi Mobile (`Authorization: Bearer <Firebase ID Token>`)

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
| `GET` | `/api/me/contacts` | Mengambil daftar user yang bisa diajak chat (mendukung `?search=`) |
| `GET` | `/api/me/chats` | Mengambil daftar percakapan dan total pesan chat belum dibaca |
| `POST` | `/api/me/chats` | Membuka atau membuat ruang chat pribadi (`user_id`) |
| `GET` | `/api/me/chats/{id}/messages` | Mengambil isi pesan (`after_id` untuk pesan baru & `before_id` untuk pesan lama) |
| `POST` | `/api/me/chats/{id}/messages` | Mengirim pesan baru dengan `client_id` anti-duplikat |
| `PATCH` | `/api/me/chats/{id}/read` | Menandai seluruh pesan di ruang chat sebagai sudah dibaca (memicu sinyal `chat_read`) |
| `POST` | `/api/me/runs` | Menyimpan satu sesi lari (ringkasan, `splits`, dan titik GPS) dengan `client_id` anti-duplikat |
| `GET` | `/api/me/runs` | Mengambil riwayat lari user & ringkasan total (mendukung `?limit=` dan `?before_id=`) |
| `GET` | `/api/me/runs/{id}` | Mengambil detail satu lari beserta seluruh titik GPS |
| `DELETE` | `/api/me/runs/{id}` | Menghapus satu data riwayat lari milik user |
| `GET` | `/api/me/voice/health` | Mengecek kesiapan Ollama & model Piper (atau server proxy suara) |
| `POST` | `/api/me/voice/stt` | Mengubah file audio WAV (maks. 5 MB / 60 detik) menjadi teks (`faster-whisper`) |
| `POST` | `/api/me/voice/chat/stream` | Mengirim pertanyaan + riwayat (maks. 8 pesan) ke Ollama dengan respons streaming NDJSON |
| `POST` | `/api/me/voice/tts` | Mengubah teks balasan AI menjadi audio `audio/wav` (`Piper TTS`) |

### Web Admin (`X-API-Key`)

| Method | Endpoint | Fungsi |
| :--- | :--- | :--- |
| `GET` | `/api/runs` | Mengambil semua riwayat lari seluruh user (mendukung `?user_id=` dan `?search=`) |
| `GET` | `/api/runs/{id}` | Mengambil detail lari pengguna tertentu beserta jalur GPS lengkap |

---

## Cara Menjalankan Aplikasi

### 1. Menjalankan Backend (Flask, MySQL & Engine AI SuaraLokal)
1. Nyalakan layanan **MySQL** melalui **XAMPP** atau **Laragon**.
2. Pastikan **`schema.sql`**, **`schema_chat.sql`**, dan **`schema_lari.sql`** sudah di-import ke database proyek (`kampus_notif` atau sesuai konfigurasi `.env`) agar tabel chat (`conversations`, `conversation_members`, `messages`) dan tabel pelacak lari (`runs`, `run_points`) tersedia. *(Fitur SuaraLokal tidak memerlukan tabel SQL tambahan karena riwayat percakapan dikirim langsung dari aplikasi.)*
3. Untuk fitur **SuaraLokal** mode lokal, pastikan:
   - Aplikasi **Ollama** aktif dan model **`llama3.2:3b`** sudah terunduh (`ollama pull llama3.2:3b`).
   - Library `faster-whisper` dan `numpy` terpasang di virtual environment backend *(pada transkripsi pertama, model Whisper `small` akan diunduh otomatis)*.
   - Binary **Piper TTS** serta file model **`models/id_ID-news_tts-medium.onnx`** tersedia dan sesuai dengan variabel `.env` (`VOICE_MODE=local`, `PIPER_BIN=venv\Scripts\piper.exe`, `PIPER_MODEL=models/id_ID-news_tts-medium.onnx`).
4. Buka terminal di folder backend **`notification_api`**, aktifkan *virtual environment*, lalu jalankan server:
   ```bash
   venv\Scripts\activate
   python app.py
   ```
   *(Jika PowerShell memblokir aktivasi script, jalankan langsung dengan `.\venv\Scripts\python.exe app.py`.)*
5. Pastikan server aktif pada `http://localhost:5000` (Web Admin), `http://localhost:5000/runs` (Riwayat Lari Web Admin), dan `http://10.0.2.2:5000/api` (Emulator Android), serta file `service-account.json` dan `.env` menggunakan kredensial lokal masing-masing.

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
2. Unduh seluruh dependensi lalu jalankan aplikasi sesuai skenario pengujian *(gunakan build penuh `flutter run`, bukan hot reload, karena ada plugin native GPS, foreground service, mikrofon, dan audio)*:
   ```bash
   flutter pub get

   # 1. Menjalankan di Android Emulator
   flutter run

   # 2. Menjalankan di HP Fisik dalam satu jaringan Wi-Fi (sesuaikan IPv4 laptop)
   flutter run --dart-define=API_BASE_URL=[http://192.168.1.10:5000/api](http://192.168.1.10:5000/api)

   # 3. Menjalankan di HP Fisik beda jaringan menggunakan URL ngrok
   flutter run --dart-define=API_BASE_URL=[https://a1b2-36-72-10-5.ngrok-free.app/api](https://a1b2-36-72-10-5.ngrok-free.app/api)
   ```
   *(Jika menguji mikrofon SuaraLokal di Android Emulator, aktifkan **Virtual microphone uses host audio input** pada **Extended Controls (`⋯`) → Microphone**.)*
3. *(Opsional)* Jalankan analisis kode dan unit test pelacak lari:
   ```bash
   flutter analyze
   flutter test test/run_test.dart
   ```

---

## Cara Menggunakan Aplikasi

1. **Login dengan Akun Google**
   - Buka aplikasi pada emulator atau HP Android, lalu ketuk tombol **Masuk dengan Google**.
   - Pilih akun Google yang aktif. Aplikasi akan otomatis menyinkronkan profil ke database MySQL, mendaftarkan *FCM Token* perangkat, dan menampilkan halaman **Dashboard**.

2. **Melengkapi & Mengubah Profil Mahasiswa**
   - Apabila data NIM dan Program Studi belum diisi, ketuk bagian header profil atau pilih **Ubah Profil** pada menu **Aksi Cepat** di Dashboard.
   - Lengkapi kolom **Nama Lengkap**, **NIM**, **Program Studi**, **Angkatan**, dan **No. HP**, lalu tekan **Simpan Profil**. Data tersimpan ke server dan langsung diperbarui pada tampilan Dashboard.

3. **Menerima & Membaca Notifikasi**
   - Kirim notifikasi dari **Web Admin** (`http://localhost:5000`) ke akun mahasiswa yang sedang login.
   - Notifikasi akan muncul pada bilah status Android dan jumlah notifikasi belum dibaca bertambah pada statistik di Dashboard.
   - Ketuk kartu **Kotak Masuk** (atau statistik **Notifikasi baru**) untuk membuka daftar pesan. Pesan yang belum dibaca ditandai dengan judul cetak tebal.
   - Ketuk salah satu pesan untuk membuka halaman **Detail Notifikasi**; status pesan otomatis berubah menjadi **sudah dibaca** dan jumlah belum dibaca berkurang.

4. **Menggunakan Fitur Chat**
   - Ketuk ikon **Chat** di kanan atas Dashboard atau kartu **Chat** untuk membuka daftar percakapan.
   - Tekan tombol hijau (**Chat baru**) di kanan bawah untuk membuka halaman **Pilih kontak**, lalu cari nama, email, atau NIM pengguna yang ingin diajak chat.
   - Ketik dan kirim pesan di ruang chat; indikator status berubah dari ikon jam (mengirim), `✓` (tersimpan di server), `✓✓` abu-abu (terkirim), hingga `✓✓` biru (dibaca lawan bicara).
   - Jika pengiriman gagal karena koneksi, ketuk gelembung pesan merah untuk mengirim ulang tanpa membuat pesan duplikat.
   - Saat ruang chat sedang tidak dibuka, pesan masuk akan muncul sebagai notifikasi push; mengetuk notifikasi tersebut langsung membuka ruang chat terkait.

5. **Menggunakan Fitur Pelacak Lari**
   - Ketuk kartu **Lari** di Dashboard untuk membuka halaman pelacak, atau tekan tombol **Riwayat** di kanan kartu untuk langsung melihat daftar lari tersimpan.
   - Berikan izin lokasi saat diminta dan pastikan GPS HP aktif hingga kapsul indikator di atas peta menampilkan **GPS akurat**.
   - Tekan **Start** untuk mulai merekam jalur, jarak, waktu, *pace* kini, dan *pace* rata-rata. Layar dapat dimatikan saat berlari karena layanan latar belakang menampilkan notifikasi tetap **Sedang lari**.
   - Tekan **Jeda** / **Lanjut** untuk berhenti sejenak (durasi dan perpindahan selama jeda tidak dihitung), lalu tekan **Finish** untuk membuka ringkasan dan grafik batang *pace* tiap kilometer.
   - Tekan **Simpan** untuk mengirim sesi lari ke server (atau **Lanjut lari** jika ingin meneruskan). Jika gagal menyimpan karena jaringan, data tetap ada di memori sehingga tombol **Simpan** dapat ditekan ulang tanpa membuat data dobel.
   - Di halaman **Riwayat**, ketuk salah satu baris untuk melihat jalur lengkap pada peta beserta penanda tiap kilometer, atau ketuk ikon hapus di kanan atas untuk menghapus data lari.

6. **Menggunakan Asisten Suara & Chat AI (SuaraLokal)**
   - Ketuk kartu **SuaraLokal** di Dashboard untuk membuka halaman asisten suara & chat AI.
   - **Via suara:** ketuk ikon mikrofon, izinkan akses mikrofon bila diminta, ucapkan pertanyaan, lalu ketuk tombol stop. Audio akan diubah menjadi teks oleh Whisper, dijawab secara *streaming* oleh Ollama, lalu dibacakan otomatis oleh Piper TTS.
   - **Via teks:** ketik pertanyaan di kolom input lalu ketuk ikon kirim (**pesawat kertas**) untuk menerima jawaban *streaming* beserta audio balasan.
   - Saat audio balasan sedang diputar, ketuk tombol stop berwarna oranye untuk menghentikan suara. Ketuk ikon hapus di kanan atas untuk mengosongkan riwayat percakapan.

7. **Logout**
   - Ketuk ikon **Info & Logout** di pojok kanan atas Dashboard, lalu pilih **Logout** untuk keluar dari sesi akun sekaligus menghapus *FCM Token* perangkat dari server.

---

## Dokumentasi / Bukti Screenshot

### 1. Tampilan Mobile Dashboard & Chat AI (SuaraLokal)

*(Simpan screenshot hasil uji ke folder `screenshots/` dengan nama file berikut, atau sesuaikan jalurnya.)*

| Tampilan Mobile Dashboard | Tampilan Chat AI (SuaraLokal) |
| :---: | :---: |
| ![Tampilan Mobile Dashboard](screenshots/dashboard_mobile.png) | ![Tampilan Chat AI (SuaraLokal)](screenshots/chat_ai.png) |

### 2. Status Notifikasi

| Pesan Belum Dibaca | Pesan Sudah Dibaca |
| :---: | :---: |
| ![Pesan Belum Dibaca](screenshots/belum_dibaca.png) | ![Pesan Sudah Dibaca](screenshots/sudah_dibaca.png) |

### 3. Daftar Chat & Pilih Kontak

| Daftar Chat | Pilih Kontak |
| :---: | :---: |
| ![Daftar Chat](screenshots/daftar_chat.png) | ![Pilih Kontak](screenshots/pilih_kontak.png) |

### 4. Ruang Chat & Status Pesan

| Ruang Chat (Terkirim) | Ruang Chat (Sudah Dibaca) |
| :---: | :---: |
| ![Ruang Chat Terkirim](screenshots/ruang_chat.png) | ![Ruang Chat Dibaca](screenshots/chat_dibaca.png) |

### 5. Pelacak Lari, Riwayat & Web Admin

*(Simpan screenshot hasil uji ke folder `screenshots/` dengan nama file berikut, atau sesuaikan jalurnya.)*

| Siap Lari / Sedang Lari | Ringkasan Setelah Finish |
| :---: | :---: |
| ![Pelacak Lari](screenshots/lari_aktif.png) | ![Ringkasan Lari](screenshots/lari_ringkasan.png) |

| Riwayat Lari | Detail Jalur & Split |
| :---: | :---: |
| ![Riwayat Lari](screenshots/lari_riwayat.png) | ![Detail Lari](screenshots/lari_detail.png) |

| Web Admin Riwayat Lari (`/runs`) |
| :---: |
| ![Web Admin Runs](screenshots/web_runs.png) |