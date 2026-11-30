Refleksi 1
1. Foto disalin ke folder documents karena lokasi sementara dari image_picker tidak dijamin tetap tersedia setelah aplikasi atau proses sistem berubah. Menyalin foto ke penyimpanan aplikasi membuat file dapat digunakan kembali.
2. Note menyimpan path relatif agar data tidak bergantung pada alamat folder absolut perangkat. NotesPage menggabungkan rootPath dengan path foto menggunakan p.join untuk mendapatkan path lengkap saat file ditampilkan.

Refleksi 2
1. _player.play() tidak di-await karena Future dari play dapat menunggu hingga audio dijeda atau dihentikan. Jika di-await, fungsi handler bisa tertahan selama audio berjalan. unawaited digunakan untuk memulai proses tanpa menunggu Future tersebut selesai.
2. Jika isClosed dihapus, callback penyelesaian audio berpotensi mengirim PlaybackFinished ke Bloc yang sudah ditutup. Hal ini dapat menimbulkan error ketika pengguna keluar dari halaman saat audio masih diputar.

Refleksi 3
1. Jika close() tidak ditimpa, resource yang digunakan repository dapat tetap terbuka atau subscription dapat terus berjalan. Hal tersebut berisiko menimbulkan penggunaan resource yang tidak perlu, proses audio yang tidak berhenti, atau masalah saat plugin digunakan  cenari.
2. Penghapusan file dan pembaruan notes.json perlu dilakukan sebagai satu alur karena keduanya mewakili data yang sama. Jika file dihapus tetapi indeks tidak diperbarui, catatan dapat menunjuk ke file yang tidak ada. Jika indeks dihapus tetapi file tertinggal, penyimpanan menjadi berisi file yang tidak lagi digunakan.

sekian dari saya terimakasih
