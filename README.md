# FitAI — Your Intelligent Fitness Companion

Aplikasi kebugaran mobile berbasis Flutter (Android) berbahasa Indonesia untuk melacak aktivitas lari berbasis GPS, latihan kekuatan (*strength training*), asupan nutrisi harian, target kebugaran pribadi, analitik progres, serta konsultasi AI Personal Coach menggunakan **BangunWeb AI Router** (`OpenAI-compatible`).

---

## Fitur Utama

1. **Design System Dark Mode & Navigasi 5 Tab**
   - Palet warna teknologi kebugaran dark mode (`#0B0F0D` Background, `#141A16` Surface, `#1C241E` Surface Elevated, `#B7F34A` Primary).
   - 12 komponen UI reusable di `lib/widgets/design_system/` (`PrimaryButton`, `SecondaryButton`, `FitnessCard`, `StatCard`, `ProgressRing`, `ProgressBar`, `SectionHeader`, `InputField`, `MetricDisplay`, `EmptyState`, `LoadingState`, `ErrorState`).
   - Navigasi bawah 5 menu: **Beranda**, **Lari**, **Latihan**, **Nutrisi**, dan **AI Coach**, dengan akses **Profil** melalui avatar atau tombol AppBar di Beranda.

2. **Dashboard & Profil Pengguna**
   - Header dinamis dengan sapaan berdasarkan waktu, nama pengguna, inisial avatar berwarna, dan tanggal lokal.
   - Ringkasan Aktivitas Harian (`Kalori Terbakar`, `Jarak Lari`, `Durasi Latihan`, `Sesi Workout`) dan Ringkasan Nutrisi Harian (`Kalori Masuk`, `Target Kalori`, `Protein`, `Karbohidrat`, `Lemak`) yang dihitung murni dari data tersimpan di SQLite (0 untuk pengguna baru, tanpa data dummy).
   - Manajemen profil lengkap (`Nama`, `Usia`, `Tinggi badan`, `Berat saat ini`, `Target berat`, `Jenis kelamin opsional`, `Target Kebugaran`, `Tingkat Aktivitas`, `Preferensi Latihan`).
   - Perhitungan energi transparan menggunakan persamaan **Mifflin-St Jeor** yang membedakan **BMR** dan **TDEE** serta menyertakan disclaimer non-medis.

3. **Pelacak Lari GPS (`geolocator`)**
   - Kontrol penuh `Mulai`, `Jeda`, `Lanjutkan`, `Selesai`, serta mode alternatif `Catat Manual`.
   - Pemeriksaan layanan GPS & izin lokasi, filter koordinat tidak valid (`NaN`, di luar batas, `(0,0)`), filter akurasi (`> 25 m`), filter *micro-drift* (`< 2 m`) & lonjakan kecepatan (`> 12 m/s`), serta kalkulasi jarak menggunakan rumus **Haversine**.
   - Peta rute vektor lokal (`RouteMapPreview`) dan Ringkasan Sesi Lari yang disimpan ke SQLite.

4. **Strength Workout Tracker**
   - **Pustaka Latihan** offline untuk 7 kelompok otot (*Chest, Back, Shoulders, Biceps, Triceps, Legs, Core*) lengkap dengan alat, tingkat kesulitan, dan instruksi.
   - Pencatatan set, repetisi, beban (`kg`), **Rest Timer** (`Start`, `Pause`, `Resume`, `Reset`, durasi preset & kustom), kalkulasi volume (`sets × reps × beban`), serta riwayat sesi & detail gerakan.

5. **Nutrition Tracker**
   - Input manual makanan dengan fitur tambah, edit, dan hapus (`AddFoodScreen`, `NutritionScreen`).
   - Mendukung `Ukuran Porsi`, `Waktu Konsumsi`, kategori makan (`Sarapan`, `Makan Siang`, `Makan Malam`, `Camilan`), progress indikator makronutrien, serta agregasi ketat berdasarkan tanggal lokal tanpa duplikasi.

6. **BangunWeb AI Personal Coach**
   - Terintegrasi dengan BangunWeb AI Router (`https://router.bangunweb.com/v1/chat/completions`, model `bw-swift`, format OpenAI-compatible).
   - Membangun ringkasan konteks kebugaran yang ringkas dan bebas data pribadi sensitif (`UserCoachContextBuilder`).
   - Menggunakan instruksi sistem *evidence-informed* yang membedakan data aktual vs estimasi dan tidak memberikan diagnosis medis.
   - Menyimpan riwayat percakapan di SQLite (`ai_conversations`), mendukung *Quick Prompts*, status loading/error, tombol **Coba Lagi**, serta mode ringkasan lokal bila API key belum diisi.

7. **Progress Analytics (`fl_chart`)**
   - Grafik garis tren jarak lari (`LineChart`), grafik batang durasi aktif / volume latihan / kalori masuk (`BarChart`), dan grafik progres target (`ProgressRing` & `ProgressBar`).
   - Filter periode **7 Hari**, **30 Hari**, **90 Hari**, dan **Kustom** (`showDateRangePicker`), lengkap dengan *empty state* bila belum ada data serta insight faktual.

---

## Arsitektur Proyek

```text
lib/
├── data/            # Database helper SQLite, exception validasi/DB, dan repository
├── models/          # Entitas domain (UserProfile, RunningSession, WorkoutSession, WorkoutExercise, FoodEntry, FitnessGoalRecord, AiConversationMessage, ExerciseLibrary)
├── providers/       # State management reaktif (FitAiProvider, RunningTrackerController, RestTimerController)
├── screens/         # Layar utama & fitur (MainShellScreen, DashboardScreen, ProfileScreen, RunningScreen, WorkoutScreen, NutritionScreen, AddFoodScreen, AiCoachScreen, AnalyticsScreen)
├── services/        # Kalkulator BMR/TDEE, format tanggal, Haversine & filter GPS, analitik workout & progres, klien BangunWeb AI Router
├── theme/           # Palet warna, tipografi, dan ThemeData dark mode FitAI
└── widgets/         # Komponen Design System reusable, kartu dashboard, peta rute, dan modal bottom sheet
```

Seluruh UI membaca dan menulis data hanya melalui `FitAiProvider` → `FitAiRepository` → `FitAiDatabaseHelper` (SQLite), tanpa akses database langsung dari widget.

---

## Technology Stack

- **Framework**: Flutter (Dart SDK `^3.14.3`)
- **UI & Design System**: `material_ui` (Material 3 Dark Theme)
- **Database Lokal**: `sqflite`, `sqflite_common_ffi`, `path`
- **GPS & Lokasi**: `geolocator`
- **AI Client**: `http` (BangunWeb AI Router `https://router.bangunweb.com/v1/chat/completions`, model `bw-swift`)
- **Grafik Analitik**: `fl_chart`

---

## Instalasi & Menjalankan Aplikasi

1. Masuk ke direktori proyek dan ambil dependensi:
   ```powershell
   cd d:\Projects\fitai
   flutter pub get
   ```

2. Jalankan pada Android Emulator (contoh `emulator-5554`):
   ```powershell
   flutter run -d emulator-5554
   ```

3. Menjalankan demo dengan BangunWeb API key (opsional, tanpa hardcode di kode):
   ```powershell
   flutter run -d emulator-5554 --dart-define=BANGUNWEB_API_KEY=KUNCI_API_ANDA
   ```

4. Menjalankan pengujian otomatis:
   ```powershell
   flutter test
   ```

---

## Struktur Database SQLite (`fitai.db`, Versi 2)

Database menggunakan `PRAGMA foreign_keys = ON` dan mendukung migrasi skema `v1 → v2` (`createV1Schema` → `migrateV1ToV2`).

- **`users`**: `id` (PK), `name`, `age`, `height`, `current_weight`, `target_weight`, `gender`, `fitness_goal`, `activity_level`, `workout_preferences`, `avatar_color_index`, `updated_at`
- **`running_sessions`**: `id` (PK), `user_id` (FK → `users.id`), `title`, `start_time`, `end_time`, `duration_seconds`, `distance_meters`, `average_pace`, `calories_burned`, `route_data` (JSON koordinat), `notes`
- **`workout_sessions`**: `id` (PK), `user_id` (FK → `users.id`), `workout_name`, `category`, `start_time`, `end_time`, `duration_seconds`, `calories_burned`, `total_sets`, `notes`
- **`workout_exercises`**: `id` (PK), `session_id` (FK → `workout_sessions.id ON DELETE CASCADE`), `exercise_name`, `sets`, `reps`, `weight_kg`, `rest_seconds`
- **`food_entries`**: `id` (PK), `user_id` (FK → `users.id`), `food_name`, `serving_size`, `calories`, `protein`, `carbohydrates`, `fat`, `meal_category`, `consumed_at`
- **`fitness_goals`**: `id` (PK), `user_id` (FK → `users.id ON DELETE CASCADE`), `goal_type`, `target_value`, `unit`, `start_date`, `end_date`, `status`
- **`ai_conversations`**: `id` (PK), `user_id` (FK → `users.id`), `role`, `message`, `created_at`

---

## Konfigurasi & Keamanan BangunWeb AI Router

- API key **tidak pernah** di-hardcode di kode sumber dan **tidak ditampilkan** di log maupun UI. Untuk pengujian lokal, gunakan `--dart-define=BANGUNWEB_API_KEY=...` atau masukkan key sementara sesi melalui tombol ikon kunci di layar **AI Coach** (disimpan hanya di memori sesi).
- **Keterbatasan Mobile**: Menyimpan atau mengirim API key langsung dari aplikasi mobile dapat diekstrak dari paket aplikasi (*reverse engineering*). **Untuk lingkungan produksi, seluruh permintaan ke BangunWeb AI Router wajib melewati backend server sebagai perantara.**
- **Manajemen Biaya**: Aplikasi tidak memanggil API saat dashboard dibuka, membatasi panjang ringkasan konteks (`maxContextChars`), dan membatasi riwayat percakapan yang dikirim (`maxHistoryMessages = 6`). Kuota dan biaya bergantung pada akun BangunWeb AI Anda.

---

## Izin Android (`AndroidManifest.xml`)

- `android.permission.INTERNET` — komunikasi HTTPS ke BangunWeb AI Router (`router.bangunweb.com`).
- `android.permission.ACCESS_FINE_LOCATION` & `android.permission.ACCESS_COARSE_LOCATION` — pelacakan rute dan jarak lari berbasis GPS.

---

## Keterbatasan yang Diketahui

1. **Background GPS Tracking di Android**: Pelacakan lokasi saat ini berjalan optimal selama aplikasi berada di *foreground*. Ketika layar dikunci dalam durasi lama atau penghemat baterai aktif, Android dapat menghentikan pembaruan lokasi di latar belakang karena belum menggunakan *Android Foreground Service* khusus.
2. **Pengujian GPS Emulator**: Pengujian pada Android Emulator menggunakan koordinat simulasi dan tidak menggantikan pengujian lapangan GPS dunia nyata terhadap gangguan sinyal gedung/cuaca.
3. **Input Nutrisi Manual**: Pencatatan makanan menggunakan input manual dan template porsi umum lokal; aplikasi tidak menyertakan pemindai barcode atau database pangan eksternal.
4. **Estimasi Energi (BMR/TDEE/Kalori Terbakar)**: Angka BMR, TDEE, dan estimasi kalori terbakar adalah perhitungan matematis (Mifflin-St Jeor & MET), bukan pengukuran klinis/medis.
