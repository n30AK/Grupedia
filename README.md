# Grupedia — rancangan MVP

Grupedia adalah ruang komunitas untuk grup WhatsApp. Impor ekspor `.txt` diproses di browser; Wrapped dan WA Awards memakai statistik hasil impor. Kartu publik default hanya menampilkan agregat, bukan nama atau kutipan. Jangan unggah riwayat chat mentah.

## Anggota
- Portofolio: bio, keahlian, karya, tautan, lencana. Default hanya terlihat oleh pemilik; pemilik dapat memilih visibilitas sesama anggota grup. Kontak pribadi tidak dipublikasikan secara default.
- Undangan: pilih template, isi judul/waktu/lokasi, pratinjau privat, lalu ajukan. Status: draf → diajukan → disetujui atau dikembalikan dengan alasan. Persetujuan mengaktifkan tautan undangan; perubahan isi/templates mengharuskan persetujuan ulang atas versi baru. Admin dapat mencabut tautan. RSVP opsional dan daftar tamu tidak bersifat publik.
- Koleksi: ikon, meme/stiker, bingkai avatar dan lencana yang sudah diperoleh.

## Dashboard admin grup
| Menu | Fungsi |
|---|---|
| Ringkasan | Antrean persetujuan, laporan moderasi, statistik anggota dan penggunaan poin |
| CRM anggota | Keanggotaan, peran, status, tag; catatan internal dengan akses terbatas |
| CMS | Template undangan, meme, kamus, pengumuman, dan konten publik |
| Undangan & RSVP | Pratinjau versi diajukan, setujui/kembalikan, cabut tautan, kelola data RSVP |
| Poin & katalog | Aturan perolehan, batas harian, harga, stok, riwayat, dan koreksi beralasan |
| Moderasi & audit | Laporan konten, riwayat perubahan dan tindakan admin |
| Pengaturan | Peran, privasi grup, retensi data dan pengaturan fitur |

## Poin Grupedia
Poin internal, bukan kripto: tidak dapat dibeli, diuangkan, dipindahtangankan, atau dipakai di luar Grupedia. MVP tanpa kedaluwarsa dan tanpa undian. Contoh aturan yang dapat diubah admin: +10 untuk kontribusi meme yang lolos moderasi dan +20 untuk kontribusi acara terverifikasi. Jangan memberi poin berdasarkan volume chat. Contoh katalog: ikon 25, paket meme 50, bingkai avatar 100. Satu penukaran memberi kepemilikan item; tidak ada pasar sekunder.

Server memverifikasi kejadian, membatasi pemberian berulang, dan mencatat kredit, debit, serta koreksi dalam buku besar append-only. Penukaran harus atomik: validasi keanggotaan, saldo, stok dan kepemilikan; kurangi stok dan saldo serta berikan item dalam satu transaksi. Kunci idempotensi mencegah debit ganda. Koreksi admin membuat entri baru, bukan menghapus riwayat.

## Implementasi dan kriteria rilis
1. Inventaris skema Supabase yang sudah ada; Auth, keanggotaan dan RLS per grup. Peran admin diperiksa di backend, bukan dari UI atau metadata yang bisa diubah anggota.
2. Portofolio, CRM, CMS dan workflow undangan dengan revisi tak berubah setelah diajukan. API publik hanya menyajikan field undangan yang sudah disetujui dan belum dicabut.
3. Ledger, katalog dan koleksi; uji transaksi paralel dan permintaan ulang. Uji juga akses lintas grup, persetujuan oleh anggota biasa, serta akses draf dan undangan yang sudah dicabut.
4. Pasang impor lokal, ekspor Wrapped PNG, WA Awards, galeri meme dan Kamus Bahasa Grup. Jalankan migrasi setelah diuji di lingkungan terpisah dan publikasikan lewat branch/PR.

Dokumen ini rancangan, bukan implementasi. Jangan simpan kunci rahasia Supabase ke Git.

## Locker pribadi dan publikasi anggota
Locker menyimpan kapsul waktu, jurnal kenangan, draf karya, dan koleksi lencana atau memorabilia pribadi. Default hanya pemilik; berbagi bersifat opt-in per item, untuk akun tertentu, baca-saja, dengan opsi kedaluwarsa dan pencabutan. CRM/CMS admin grup tidak punya akses ke isi Locker. Storage privat dan otorisasi backend per item wajib; tautan akses berumur pendek dan pencabutan tidak menghapus salinan yang sudah diunduh. Ini bukan janji enkripsi end-to-end.

Semua anggota grup aktif dapat menerbitkan foto, teks, dan karya ke feed grup tanpa persetujuan terlebih dahulu, berbeda dari undangan publik. Gunakan alur publikasi terpisah; jangan pernah mengubah izin file Locker secara otomatis. Feed hanya untuk anggota grup secara default, dengan fitur lapor dan hapus posting sendiri.

## Studio Podcast Live
Host menjadwalkan sesi. Pemerhati masuk tanpa mikrofon dan bisa berkomentar live atau mengirim pertanyaan. Anggota dapat mengajukan diri menjadi narasumber; host menerima dan memberi akses panggung. Mikrofon tetap mati sampai narasumber mengaktifkannya. Host dapat membisukan, menurunkan narasumber, menghapus komentar, dan mengaktifkan mode lambat. Gunakan Supabase Realtime untuk komentar/status panggung dan layanan audio WebRTC untuk media. Perekaman mati secara default; jika diaktifkan beri pemberitahuan dan minta persetujuan narasumber sebelum merekam.

## Kejutan: Museum Masa Depan
Anggota dapat menyimpan foto atau pesan suara untuk dibuka pada tanggal tertentu. Saat waktunya tiba, pemilik mendapat notifikasi pribadi. Pemilik boleh membuat salinan untuk Galeri Kenangan bersama; tidak ada penerbitan otomatis. Ini fitur pembukaan terjadwal, bukan jaminan kriptografis.

### Implementasi awal Locker
Migrasi `supabase/migrations/20261217000100_private_locker.sql` menyiapkan Locker teks dengan RLS. `supabase/tests/locker_access.sql` menguji privasi, berbagi baca-saja, dan pencabutan pada proyek uji. Jalankan migrasi dan skrip uji di lingkungan uji sebelum produksi. Aplikasi belum menyediakan UI atau pencarian penerima; sebelum membuka fitur kepada pengguna, tambahkan pemeriksaan bahwa penerima adalah sesama anggota grup. `opens_at` menunda akses penerima, bukan pemilik, dan belum menjadwalkan notifikasi.

### Pemulihan kata sandi di Live Preview
Tambahkan URL halaman preview yang persis sama ke **Authentication → URL Configuration → Redirect URLs** pada Supabase. Pastikan template Reset Password masih menggunakan tautan konfirmasi Supabase (misalnya `{{ .ConfirmationURL }}`). Pengguna mengisi email dan publishable key lalu memilih **Lupa kata sandi?**. Halaman reset menerima tautan yang mengembalikan token recovery lewat fragmen URL, menghapus fragmen dari bilah alamat, dan tidak menyimpan token di penyimpanan browser. Bila template proyek menggunakan PKCE atau callback kustom, alur tersebut perlu diintegrasikan secara terpisah. Untuk pemakaian publik, konfigurasikan redirect URL domain HTTPS tetap dan jangan gunakan wildcard preview.

## Beranda, login, dan pengembangan paralel
- `index.html` adalah landing publik. `locker.html` adalah aplikasi anggota awal. `opsi-1.html` adalah demo Ruang Grup.
- Operator deployment mengisi `publishableKey` proyek di `grupedia-config.js` sekali, bukan pengguna. Kunci publishable memang dapat dibaca browser dan tidak memberi hak admin; otorisasi memakai sesi dan RLS. Jangan gunakan secret/service-role key. Untuk reset, daftarkan URL `locker.html` di Redirect URLs.
- Bangun tiga antarmuka di atas kontrak data bersama: aplikasi anggota (Locker, feed, ruang); admin grup (CRM/CMS, persetujuan, poin, audit sesuai grup); pengembang (status layanan, versi migrasi, error teragregasi). Dashboard pengembang tidak perlu akses isi Locker. Gunakan staging sebelum produksi; uji alur lintas peran dan akses lintas grup sebelum meluncurkan dashboard atau membungkus web sebagai APK.
