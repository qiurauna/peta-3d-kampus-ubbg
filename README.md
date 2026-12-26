# Peta 3D Digital Kampus UBBG

Aplikasi peta digital 3D interaktif untuk **Gedung Rektorat UBBG Banda Aceh**, dibuat dengan Godot 4.6.2 untuk perangkat Android (mode portrait). Projek ini dibuat sebagai skripsi Ilmu Komputer dan disiapkan agar bisa dikembangkan oleh peneliti selanjutnya.

- **Penulis:** Muhammad Rizqi Teruna
- **NIM:** 23210138
- **Program Studi:** Ilmu Komputer, UBBG Banda Aceh
- **Dosen Pembimbing 1:** Prof. Dr. Hj. Lili Kasmini, S.Si., M.Si
- **Dosen Pembimbing 2:** Dr. Ully Muzakir, MT

## Fitur

- Model 3D gedung yang bisa diputar, digeser, dan di-zoom dengan sentuhan.
- Pilih lantai (1, 2, 3). Hanya satu lantai yang tampil sekaligus supaya ringan di HP.
- Pin ruangan di tiga lantai (jumlah dan isinya mengikuti `main.tscn`).
- Ketuk pin untuk melihat nama ruangan, deskripsi, dan foto (carousel yang bisa digeser).
- Pencarian ruangan dengan filter per lantai. Memilih hasil akan memindahkan peta ke lantai dan pin tersebut.
- Tombol Label untuk menampilkan atau menyembunyikan nama semua pin.
- Tombol rumah untuk mengembalikan kamera ke posisi awal.
- Panduan penggunaan (tombol "?") dalam 2 halaman.

## Cara memakai (kontrol sentuhan)

| Gerakan | Fungsi |
|---|---|
| 1 jari geser | Memutar bangunan |
| 2 jari geser bersamaan | Menggeser posisi peta |
| 2 jari dijauhkan atau didekatkan | Zoom |
| Ketuk pin | Membuka info ruangan |
| Tombol rumah | Kembali ke posisi awal |

Di PC (untuk uji coba): klik kiri = putar, klik kanan = geser, scroll = zoom.

## Teknologi

- Godot **4.6.2** (renderer **Mobile**), bahasa GDScript.
- Target: Android, hanya `arm64-v8a`, orientasi portrait.
- Model 3D dibuat di Blender (hasil import `.glb`).

## Cara membuka projek

1. Pasang **Godot 4.6.2** (versi standar, bukan .NET) dari godotengine.org.
2. Clone atau unduh repository ini.
3. Di Godot, klik **Import**, pilih file `project.godot`.
4. Tunggu proses import pertama selesai (folder `.godot/` dibuat otomatis).
5. Tekan **F5** untuk menjalankan. Main scene: `res://scenes/main.tscn`.

## Struktur folder

```
res://
  models/        GEDUNG REKTORAT.glb dan teksturnya
  photos/        foto ruangan, dipisah per lantai (lantai1, lantai2, lantai3)
  scenes/
    main.tscn            scene utama (gedung, kamera, 50 pin, menu)
    marker.tscn          template pin ruangan
    main.gd, marker.gd, camera_rig.gd, floor_manager.gd
    ui/
      info_panel_ui.tscn / .gd   panel info ruangan (Autoload)
      search_panel.gd            panel pencarian (Autoload)
      home_button.gd             tombol kembali ke posisi awal (Autoload)
      guide_button.gd            tombol dan pop up panduan (Autoload)
      label_toggle.gd            sakelar tampil/sembunyi nama pin
      floor_menu.gd              menu pilih lantai
  ui_assets/     gambar tombol dari Figma
```

Catatan: scene `splash` dan folder `bgloading` masih ada di projek, tetapi bukan Main Scene dan layar pembuka bawaan Godot dimatikan.

Autoload yang harus terdaftar (huruf besar-kecil harus persis): `InfoPanelUI`, `SearchPanel`, `HomeButton`, `GuideButton`.

## Struktur scene `main.tscn`

```
Main (main.gd)
  WorldEnvironment            langit abu, tonemap Filmic
  CameraRig (camera_rig.gd)   orbit, geser, zoom, tombol rumah
    DirectionalLight3D        lampu utama (ikut berputar bersama kamera)
    FillLight                 lampu pengisi sisi belakang
    Camera3D
      CameraLight
  Markers
    Lantai1                   berisi Marker ruangan Lantai 1
    Lantai2                   berisi Marker ruangan Lantai 2
    Lantai3                   berisi Marker ruangan Lantai 3
  FloorManager (floor_manager.gd)   ganti lantai (satu lantai tampil sekaligus)
  UI
    FloorButtons              tombol lantai lama, disembunyikan dan tidak dipakai
    FloorMenu (floor_menu.gd) tombol +, 1, 2, 3, dan search
      FabButton
      OptionsPanelBg
        OptionsPanel
          Btn1, Btn2, Btn3, BtnSearch
  GEDUNG REKTORAT             model gedung (.glb dari Blender), Scale 0.5
```

Tombol Label, tombol rumah, tombol panduan, panel info, dan panel pencarian tidak ada di scene ini. Semuanya dibuat lewat kode oleh Autoload dan `marker.gd`.

## Mengubah data ruangan

Data tiap ruangan **tersimpan di `main.tscn`**, bukan di kode. Pin berada di `Markers > Lantai1/Lantai2/Lantai3`.

- **Menambah pin:** pilih satu Marker, tekan Ctrl+D, geser posisinya, lalu ganti **Room Title** dan **Room Description** di Inspector.
- **Nama node induk pin harus persis** `Lantai1`, `Lantai2`, atau `Lantai3`. Nomor lantai dibaca dari nama induk ini (dipakai oleh pencarian dan badge lantai).
- **Pencarian** membaca Room Title semua pin secara otomatis. Tidak ada daftar terpisah yang perlu diperbarui.
- Cadangkan `main.tscn` sebelum mengedit banyak pin.

## Menambah foto ruangan

1. Kecilkan foto ke rasio **4:3**, lebar maksimal **1024 px**, format **JPG** kualitas sekitar 80%.
2. Simpan di `res://photos/lantaiX/` dengan nama tanpa spasi, misalnya `ruang_lpm_1.jpg`.
3. Pilih foto di FileSystem, buka tab **Import**, ubah **Compress Mode** ke `VRAM Compressed`, lalu **Reimport**.
4. Klik kanan foto, **Copy Path**, lalu tempel di **Photo Paths** pada pin. Urutan elemen = urutan geser di carousel.
5. **Jangan mengisi field Room Image.** Field itu memuat foto saat scene dibuka dan membuat aplikasi berat. Dengan Photo Paths, foto hanya dimuat saat pin diketuk dan dilepas saat panel ditutup.

## Pengaturan penting

- Viewport 1080 x 2400, stretch mode `canvas_items`, aspect `expand`.
- Orientasi harus portrait: Project Settings > Display > Window > Handheld.
- Jangan menambah SSAO atau SSR (berat di HP).
- Saran performa: **Max FPS = 60** dan **Rendering > Scaling 3D > Scale = 0.75**.

## Export Android

- Hanya `arm64-v8a`. Centang **Export With Debug** (mode release butuh keystore).
- Jika APK gagal dipasang dengan pesan "package invalid", samakan Build Tools dengan Target SDK:

```
sdkmanager "build-tools;35.0.1" "platforms;android-35"
```

Lalu export ulang.

## Pengembangan selanjutnya

- [ ] Tambah gedung atau area kampus lain.

## Catatan teknis untuk pengembang

- Sentuhan yang dimulai di atas UI diabaikan kamera lewat group `blocks_camera` dan fungsi `blocks_point(pos)` pada tiap node UI.
- Kamera tidak memakai raycast anti-tembus (pernah menyebabkan kamera loncat ke dalam gedung). Pengamannya adalah `min_zoom` dan batas sudut kamera.
- Nama Autoload bersifat case-sensitive. Salah huruf besar-kecil membuat panel tidak muncul.
- Pesan error Godot biasanya berasal dari salah nama node atau path. Cek ejaan dan huruf besar-kecil dulu sebelum mengubah logika.
- `floor_heights` di `floor_manager.gd` mengatur ketinggian fokus kamera tiap lantai (nilai sekarang `[0, 60, 120]`). Sesuaikan dengan tinggi lantai pada model bila perlu.
- Menu lantai dan pencarian sekarang disusun untuk satu gedung. Untuk menambah gedung atau area baru, import model `.glb` baru ke `models/`, buat induk pin baru di bawah `Markers`, dan perluas logika di `floor_manager.gd`, `floor_menu.gd`, dan `search_panel.gd`.
