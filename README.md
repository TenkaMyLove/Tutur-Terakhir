# Melestarikan: Tutur Terakhir

![Melestarikan: Tutur Terakhir](assets/thumbnail.png)

Puzzle kata naratif tempat kamu merekam **bahasa Banjar** dari penutur terakhir sebelum ceritanya berakhir.

Duduk bersama Nenek Wati di pelataran rumah panggungnya saat senja. Tebak makna kata dari gestur, benda di sekitar, dan alur cerita, bukan dari terjemahan langsung.

## Mode permainan

| Mode | Isi |
| :--- | :--- |
| **Pendatang** | Cerita berbahasa Indonesia + 20 kata Banjar bergaris bawah. Cocok untuk pemain baru. |
| **Penutur** | **100% Bahasa Banjar** dengan **20 kata Banjar baru**. Pemain bertanya dalam Bahasa Indonesia dan Nenek menjawab dalam Bahasa Banjar, tebak dari gestur, ikon, dan konteks. Terbuka setelah tamat Mode Pendatang (≥15/20 benar). |

## Cara main

1. Berjalan menuju rumah panggung Nenek Wati dan naiki tangga pelatarannya.
2. Dengarkan cerita Nenek, kata Banjar yang muncul masuk ke **Buku Kosakata**.
3. Amati gestur Nenek dan ikon benda yang tersorot.
4. Boleh bertanya (kuota terbatas) untuk petunjuk, tanpa diberi arti langsung.
5. Buka Buku Kosakata untuk menebak arti (maks. 2 percobaan per kata).
6. Catat minimal **15 dari 20** kata sebelum energi Nenek habis saat malam tiba.

## Kontrol

- **Berjalan (scene pendekatan):** `A` / `D`, tombol panah `Kiri` / `Kanan`, atau tombol `< Jalan terus` di layar.
- **Dialog:** Klik kotak dialog, `Spasi`, atau `Enter` untuk mempercepat / melanjutkan.
- **Buku Kosakata:** Klik kata bergaris bawah atau tombol **Buku**, tutup lewat tombol **`X`** di pojok kanan atas atau `Esc`.

## Menjalankan

- **Engine:** Godot 4.5 (`GL Compatibility`)
- Buka `project.godot` di Godot Editor, lalu Play (`F5`).
- Target utama: **Web (HTML5)** untuk desktop browser, lihat [EXPORT_WEB.md](EXPORT_WEB.md).

## Struktur

```text
assets/        # Sprite pixel art, thumbnail, dan audio (BGM pedesaan, ambience, SFX)
data/          # Cerita, kosakata, pertanyaan, tutorial, ending, config
scenes/        # Title, approach, main game, vocab, settings, ending
scripts/       # Autoload (AudioManager, GameData, GameState, SaveManager, UiTheme) & util
CREDITS.txt    # Daftar lengkap lisensi & kredit audio (CC BY 4.0 & CC0 1.0)
```

## Kredit

- Bahasa Banjar divalidasi langsung oleh pengembang selaku penutur asli, seluruh sprite & narasi dibuat untuk *Melestarikan: Tutur Terakhir*.
- **Musik latar (CC BY 4.0):** PeriTune (*Guitar Gentle*, *Breeze*, *Memories2*).
- **Ambience & SFX (CC0 1.0):** Wolfgang_, Kenney, StarNinjas, Spring Spring, artisticdude, dan Fantozzi.
- Rincian tautan sumber dan lisensi lengkap tersedia di [CREDITS.txt](CREDITS.txt).

Detail desain: [GDD.md](GDD.md).
