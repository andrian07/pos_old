# pos_old (Flutter, Windows desktop)

Port aplikasi POS Roxy Cell (CodeIgniter 3) ke Flutter. **Database dan alur
aplikasi tidak diubah**: app ini memanggil endpoint CodeIgniter yang sudah ada
(login pakai cookie session `ci_session`, persis seperti browser).

## Menjalankan

1. Pastikan Laragon (Apache + MySQL) menyala dan web lama bisa dibuka.
2. `cd flutter/pos_old`
3. `flutter pub get`
4. `flutter run -d windows` (atau `flutter build windows --release`)
5. Di layar login, alamat server bawaan `http://localhost/roxy/`.
   Ubah lewat tombol alamat di pojok kanan bawah bila berbeda
   (mis. `http://roxy.test/`).

## Sisi server (satu-satunya tambahan)

`application/controllers/Api.php` — endpoint **baca saja** (JSON) untuk data
yang sebelumnya hanya dirender di view PHP (daftar user/produk/transaksi,
dashboard, detail purchase/opname, data struk). Memakai model yang sudah ada,
tanpa mengubah tabel/query. Semua aksi tulis memakai endpoint lama
(`Login/processlogin`, `Pos/processaddtemp`, `Pos/savetransaction`,
`Masterdata/*`, `Purchase/*`, `Opname/*`, `Report/*_excell`, dst).

## Pemetaan fitur

| Menu (sama dengan sidebar web) | Layar Flutter |
|---|---|
| POS | `screens/pos_screen.dart` |
| Dashboard (+ Master Data: Product, User, Category, Unit, Supplier) | `dashboard_screen.dart`, `master_screens.dart` |
| Transaction List (cetak ulang, batalkan) | `transaction_list_screen.dart` |
| Laporan (Excel) | `report_screen.dart` |
| Cetak Laporan (struk kasir) | `print_report_screen.dart` |
| Purchase, Opname | `purchase_screens.dart`, `opname_screens.dart` |
| Ubah Password | `changepass_screen.dart` |

Menu Dashboard/Purchase/Opname hanya tampil untuk role Owner & SPV, sama seperti web.

## Struk

Struk 58mm dibuat sebagai PDF (`core/receipt_printer.dart`) dan dikirim lewat
dialog cetak Windows (paket `printing`), mengikuti layout `invoice.php`.
