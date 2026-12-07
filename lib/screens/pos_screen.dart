import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
import '../core/receipt_printer.dart';
import '../core/theme.dart';
import '../widgets/clock.dart';
import '../widgets/decor.dart';
import '../core/util.dart';
import '../models/models.dart';
import '../services/pos_service.dart';
import '../state/auth_state.dart';
import '../state/pos_controller.dart';
import '../widgets/common.dart';
import '../widgets/product_image.dart';

class PosScreen extends StatelessWidget {
  const PosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => PosController(),
      child: const _PosView(),
    );
  }
}

class _PosView extends StatefulWidget {
  const _PosView();

  @override
  State<_PosView> createState() => _PosViewState();
}

class _PosViewState extends State<_PosView> {
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  final _disc = TextEditingController(text: '0');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await guarded(context, () => context.read<PosController>().init());
      if (mounted) _searchFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    _disc.dispose();
    super.dispose();
  }

  Future<void> _run(Future<String?> Function() action) async {
    final err = await guarded(context, action);
    if (err != null && mounted) await showError(context, err);
  }

  Future<void> _scan(String text) async {
    final pos = context.read<PosController>();
    final res = await guarded(context, () => pos.scan(text.trim()));
    if (res == null || !mounted) return;
    if (res.error != null) {
      await showError(context, res.error!);
    } else if (res.found) {
      _search.clear();
      pos.onSearchChanged('');
    }
    _searchFocus.requestFocus();
  }

  Future<void> _clearCart() async {
    final ok = await confirmDialog(
      context,
      text: 'Transaksi Akan Hilang Apakah Anda Yakin?',
      confirmLabel: 'Hapus',
    );
    if (!ok || !mounted) return;
    final pos = context.read<PosController>();
    final err = await guarded(context, pos.clear);
    if (!mounted) return;
    if (err != null) {
      await showError(context, err);
    } else {
      showToast(context, 'Sukses Batalkan Transaksi !');
    }
  }

  Future<void> _editNote(CartItem item) async {
    final res = await formDialog(
      context,
      title: 'Catatan',
      fields: [FormFieldSpec('note', 'Catatan Pesanan', initial: item.noted)],
    );
    if (res == null || !mounted) return;
    final pos = context.read<PosController>();
    final err = await guarded(
      context,
      () => pos.setNote(item, res['note'] ?? ''),
    );
    if (!mounted) return;
    if (err != null) {
      await showError(context, err);
    } else {
      showToast(context, 'Berhasil Tambah Catatan');
    }
  }

  Future<void> _pay() async {
    final pos = context.read<PosController>();
    if (pos.totals.total == 0) {
      await showError(context, 'Transaksi Masih Kosong');
      return;
    }
    final inv = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ChangeNotifierProvider.value(
        value: pos,
        child: const _PaymentDialog(),
      ),
    );
    if (inv == null || !mounted) return;
    _disc.text = '0';
    showToast(context, 'Sukses Simpan Transaksi !');
    // Struk dicetak setelah pembayaran tersimpan; kegagalan cetak tidak membatalkan transaksi.
    try {
      final rows = await PosService().receipt(inv);
      await ReceiptPrinter.printInvoice(rows);
    } on SessionExpiredException {
      if (mounted) context.read<AuthState>().sessionExpired();
    } catch (e) {
      if (mounted)
        await showError(
          context,
          'Transaksi $inv tersimpan, tetapi struk gagal dicetak: $e',
        );
    }
    if (mounted) _searchFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthState>().user!;
    final pos = context.watch<PosController>();

    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.f10): _pay},
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
            child: Row(
              children: [
                const Icon(
                  Icons.shopping_cart_outlined,
                  size: 46,
                  color: Color(0xFF0B1F4D),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'POS',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0B1F4D),
                        ),
                      ),
                      Text(
                        'Transaksi penjualan produk HP & Accessories',
                        style: TextStyle(
                          color: Color(0xFF0B1F4D),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const _HeaderCard(child: HeaderClock()),
                const SizedBox(width: 14),
                _HeaderCard(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Brand.blue, width: 1.6),
                        ),
                        child: const Icon(
                          Icons.person_outline,
                          color: Brand.blue,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.name,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            user.role,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 18),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .94),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: Brand.softBorder),
                            boxShadow: Brand.softShadow(.08),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _search,
                                      focusNode: _searchFocus,
                                      decoration: InputDecoration(
                                        prefixIcon: const Icon(
                                          Icons.search,
                                          color: AppColors.text,
                                        ),
                                        hintText: 'Cari produk (kode, nama, atau barcode) ...',
                                        filled: true,
                                        fillColor: Colors.white,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              vertical: 16,
                                            ),
                                        border: _pill(Brand.softBorder),
                                        enabledBorder: _pill(
                                          const Color(0xFF1A4FC4),
                                        ),
                                        focusedBorder: _pill(Brand.blue, 2),
                                      ),
                                      onChanged: pos.onSearchChanged,
                                      onSubmitted: _scan,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Material(
                                    color: Brand.blue,
                                    borderRadius: BorderRadius.circular(14),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(14),
                                      onTap: () {
                                        if (_search.text.trim().isEmpty) {
                                          _searchFocus.requestFocus();
                                        } else {
                                          _scan(_search.text);
                                        }
                                      },
                                      child: const SizedBox(
                                        width: 56,
                                        height: 52,
                                        child: Icon(
                                          Icons.qr_code_scanner,
                                          color: Colors.white,
                                          size: 28,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              SizedBox(
                                height: 46,
                                child: ListView(
                                  scrollDirection: Axis.horizontal,
                                  clipBehavior: Clip.none,
                                  children: [
                                    _CategoryChip(
                                      label: 'Semua',
                                      icon: Icons.grid_view_rounded,
                                      selected:
                                          pos.selectedCategory == 0 &&
                                          pos.searchText.isEmpty,
                                      onTap: () {
                                        _search.clear();
                                        pos.selectCategory(0);
                                      },
                                    ),
                                    for (final c in pos.categories)
                                      _CategoryChip(
                                        label: c.name,
                                        icon: _catIcon(c.name),
                                        selected:
                                            pos.selectedCategory == c.id &&
                                            pos.searchText.isEmpty,
                                        onTap: () {
                                          _search.clear();
                                          pos.selectCategory(c.id);
                                        },
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Expanded(
                          child: pos.loadingProducts && pos.products.isEmpty
                              ? const Center(child: CircularProgressIndicator())
                              : pos.products.isEmpty
                              ? const Center(
                                  child: Text(
                                    'Produk tidak ditemukan',
                                    style: TextStyle(color: AppColors.muted),
                                  ),
                                )
                              : GridView.builder(
                                  clipBehavior: Clip.none,
                                  padding: const EdgeInsets.only(bottom: 8),
                                  gridDelegate:
                                      const SliverGridDelegateWithMaxCrossAxisExtent(
                                        maxCrossAxisExtent: 200,
                                        mainAxisExtent: 262,
                                        crossAxisSpacing: 14,
                                        mainAxisSpacing: 14,
                                      ),
                                  itemCount: pos.products.length,
                                  itemBuilder: (_, i) => _ProductCard(
                                    product: pos.products[i],
                                    onAdd: () => _run(
                                      () => pos.addProduct(pos.products[i]),
                                    ),
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 18),
                  SizedBox(
                    width: 470,
                    child: _CartPanel(
                      disc: _disc,
                      onClear: _clearCart,
                      onPay: _pay,
                      onNote: _editNote,
                      onAction: _run,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  OutlineInputBorder _pill(Color c, [double w = 1.5]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(28),
    borderSide: BorderSide(color: c, width: w),
  );
}

/// Ikon kategori berdasarkan kata kunci nama (fallback: label).
IconData _catIcon(String name) {
  final n = name.toLowerCase();
  if (n.contains('smart') || n.contains('hp') || n.contains('phone'))
    return Icons.smartphone;
  if (n.contains('lcd')) return Icons.phone_android;
  if (n.contains('head') || n.contains('earphone')) return Icons.headset;
  if (n.contains('acc')) return Icons.headphones;
  if (n.contains('charger')) return Icons.bolt;
  if (n.contains('cable') || n.contains('kabel')) return Icons.cable;
  if (n.contains('voucher') || n.contains('pulsa'))
    return Icons.confirmation_number_outlined;
  return Icons.label_outline;
}

class _HeaderCard extends StatelessWidget {
  final Widget child;
  const _HeaderCard({required this.child});

  @override
  Widget build(BuildContext context) => Container(
    height: 58,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Brand.softBorder),
      boxShadow: Brand.softShadow(.10),
    ),
    child: Center(child: child),
  );
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  const _CategoryChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 12, bottom: 4),
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            color: selected ? null : Colors.white,
            gradient: selected ? Brand.buttonGradient : null,
            border: selected
                ? null
                : Border.all(color: const Color(0xFFE3ECFA)),
            boxShadow: Brand.softShadow(selected ? .35 : .08),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 20,
                    color: selected ? Colors.white : const Color(0xFF0B1F4D),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : const Color(0xFF0B1F4D),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback onAdd;
  const _ProductCard({required this.product, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE3ECFA)),
          boxShadow: Brand.softShadow(.10),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onAdd,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: ProductImage(
                    file: product.image,
                    size: 112,
                    radius: 14,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                const Spacer(),
                Text(
                  rupiah(product.price),
                  style: const TextStyle(
                    color: Brand.navy,
                    fontWeight: FontWeight.w800,
                    fontSize: 19,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.circle,
                      size: 9,
                      color: product.stock > 0
                          ? AppColors.success
                          : AppColors.danger,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Stok: ${product.stock}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.text,
                        ),
                      ),
                    ),
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: Brand.blue,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: Brand.softShadow(.35),
                      ),
                      child: const Icon(Icons.add, color: Colors.white),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CartPanel extends StatelessWidget {
  final TextEditingController disc;
  final VoidCallback onClear;
  final VoidCallback onPay;
  final void Function(CartItem) onNote;
  final Future<void> Function(Future<String?> Function()) onAction;
  const _CartPanel({
    required this.disc,
    required this.onClear,
    required this.onPay,
    required this.onNote,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final pos = context.watch<PosController>();
    const navy = Color(0xFF0B1F4D);
    final itemCount = pos.cart.fold<int>(0, (a, i) => a + i.qty);

    Widget modeBtn(String label, bool percent) {
      final sel = pos.discountPercent == percent;
      return GestureDetector(
        onTap: () {
          if (pos.discountPercent != percent) {
            disc.text = '0';
            pos.setDiscountMode(percent);
          }
        },
        child: Container(
          width: 50,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: sel ? Brand.buttonGradient : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: sel ? Colors.white : navy,
              fontSize: 15,
            ),
          ),
        ),
      );
    }

    Widget actionBox(IconData icon, String label, VoidCallback onTap) =>
        Material(
          color: Colors.transparent,
          child: Ink(
            width: 86,
            height: 78,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFD5E2F5)),
              boxShadow: Brand.softShadow(.08),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: onTap,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: Brand.blue, size: 28),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: navy,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Brand.softBorder),
        boxShadow: Brand.softShadow(.10),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            height: 70,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF0A44BE), Color(0xFF1C6FE0)],
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.shopping_cart_outlined,
                  color: Colors.white,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Text(
                  'Transaksi ($itemCount Item)',
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const Spacer(),
                OutlinedButton.icon(
                  onPressed: pos.cart.isEmpty ? null : onClear,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text(
                    'Kosongkan',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    disabledForegroundColor: Colors.white54,
                    side: const BorderSide(color: Colors.white54),
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: pos.cart.isEmpty
                ? const Center(
                    child: Text(
                      'Keranjang kosong',
                      style: TextStyle(color: AppColors.muted),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 4,
                    ),
                    itemCount: pos.cart.length,
                    separatorBuilder: (_, _) =>
                        const Divider(height: 1, color: Color(0xFFE8EEF8)),
                    itemBuilder: (_, i) {
                      final item = pos.cart[i];
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          children: [
                            ProductImage(
                              file: item.image,
                              size: 48,
                              radius: 10,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: InkWell(
                                onTap: () => onNote(item),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                      ),
                                    ),
                                    Text(
                                      rupiah(item.price),
                                      style: const TextStyle(
                                        color: AppColors.muted,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                    if (item.noted.isNotEmpty)
                                      Text(
                                        item.noted,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: AppColors.primary,
                                          fontSize: 11,
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            _Stepper(
                              qty: item.qty,
                              onMinus: () => onAction(() => pos.minus(item)),
                              onPlus: () => onAction(() => pos.plus(item)),
                            ),
                            SizedBox(
                              width: 88,
                              child: Text(
                                rupiah(item.totalPrice),
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete,
                                size: 22,
                                color: AppColors.danger,
                              ),
                              onPressed: () => onAction(() => pos.remove(item)),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          const Divider(height: 1, color: Color(0xFFE8EEF8)),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Subtotal ($itemCount Item)',
                      style: const TextStyle(fontSize: 15),
                    ),
                    Text(
                      rupiah(pos.totals.subtotal),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Text('Diskon', style: TextStyle(fontSize: 15)),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: const Color(0xFFD5E2F5)),
                      ),
                      child: Row(
                        children: [modeBtn('%', true), modeBtn('Rp', false)],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: 56,
                        child: TextField(
                          controller: disc,
                          textAlign: TextAlign.right,
                          keyboardType: TextInputType.number,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                          inputFormatters: [
                            if (pos.discountPercent)
                              _MaxPercentFormatter()
                            else
                              const ThousandsFormatter(),
                          ],
                          decoration: InputDecoration(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: Color(0xFFD5E2F5),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: Color(0xFFD5E2F5),
                              ),
                            ),
                          ),
                          onTap: () {
                            if (disc.text == '0') disc.clear();
                          },
                          onChanged: (v) =>
                              pos.setDiscountInput(parseDigits(v)),
                        ),
                      ),
                    ),
                  ],
                ),
                if (pos.promo > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Potongan diskon',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          '- ${rupiah(pos.promo)}',
                          style: const TextStyle(
                            color: AppColors.danger,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Container(
            color: const Color(0xFFF1F6FF),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total Pembayaran',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
                Text(
                  rupiah(pos.payTotal),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 30,
                    color: Brand.navy,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                actionBox(Icons.refresh, 'Reset', () {
                  disc.text = '0';
                  pos.resetDiscount();
                }),
                const SizedBox(width: 12),
                Expanded(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: Brand.buttonGradient,
                      borderRadius: BorderRadius.circular(40),
                      boxShadow: Brand.softShadow(.4),
                    ),
                    child: FilledButton.icon(
                      onPressed: onPay,
                      icon: const Icon(Icons.credit_card),
                      label: const Text(
                        'Bayar (F10)',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 19,
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        minimumSize: const Size.fromHeight(78),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(40),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Persen diskon: hanya angka, maksimal 100.
class _MaxPercentFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return const TextEditingValue();
    final v = int.parse(digits).clamp(0, 100);
    final text = '$v';
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

class _Stepper extends StatelessWidget {
  final int qty;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  const _Stepper({
    required this.qty,
    required this.onMinus,
    required this.onPlus,
  });

  @override
  Widget build(BuildContext context) {
    Widget btn(IconData i, VoidCallback f) => InkWell(
      onTap: f,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(7),
        child: Icon(i, size: 18, color: AppColors.text),
      ),
    );
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF4F8FF),
        border: Border.all(color: const Color(0xFFD7DEEC)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          btn(Icons.remove, onMinus),
          SizedBox(
            width: 28,
            child: Text(
              '$qty',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          btn(Icons.add, onPlus),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _PaymentDialog extends StatefulWidget {
  const _PaymentDialog();

  @override
  State<_PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<_PaymentDialog> {
  late final TextEditingController _cash;
  String _type = 'Cash';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // Seperti versi web: uang diterima otomatis terisi sebesar total.
    _cash = TextEditingController(
      text: const ThousandsFormatter()
          .formatEditUpdate(
            const TextEditingValue(),
            TextEditingValue(text: '${context.read<PosController>().payTotal}'),
          )
          .text,
    );
  }

  @override
  void dispose() {
    _cash.dispose();
    super.dispose();
  }

  int get _received => parseDigits(_cash.text);

  Future<void> _submit() async {
    final pos = context.read<PosController>();
    if (_received < pos.payTotal) {
      await showError(context, 'Uang Diterima Kurang Dari Total Pembayaran');
      return;
    }
    setState(() => _busy = true);
    final inv = await guarded(context, () => pos.pay(_type));
    if (!mounted) return;
    setState(() => _busy = false);
    if (inv != null) Navigator.of(context).pop(inv);
  }

  @override
  Widget build(BuildContext context) {
    final pos = context.watch<PosController>();
    final total = pos.payTotal;
    final change = (_received - total).clamp(0, 1 << 40);
    const navy = Color(0xFF0B1F4D);

    Widget sectionLabel(IconData icon, String text) => Row(
      children: [
        Icon(icon, size: 22, color: navy),
        const SizedBox(width: 8),
        Text(
          text,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 15,
            color: navy,
          ),
        ),
      ],
    );

    Widget method(String value, IconData icon) {
      final sel = _type == value;
      return Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            color: sel ? null : Colors.white,
            gradient: sel ? Brand.buttonGradient : null,
            border: sel ? null : Border.all(color: const Color(0xFFC9DCF7)),
            boxShadow: Brand.softShadow(sel ? .35 : .08),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(26),
            onTap: () => setState(() => _type = value),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 11),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    sel ? Icons.check : icon,
                    size: 20,
                    color: sel ? Colors.white : navy,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: sel ? Colors.white : navy,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final left = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: const BorderRadius.only(
            bottomRight: Radius.circular(70),
          ),
          child: HeaderBackground(
            child: SizedBox(
              height: 118,
              width: double.infinity,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Row(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .18),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Icon(
                        Icons.shopping_cart_outlined,
                        color: Colors.white,
                        size: 36,
                      ),
                    ),
                    const SizedBox(width: 16),
                    const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pembayaran',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Konfirmasi dan selesaikan transaksi',
                          style: TextStyle(color: Colors.white, fontSize: 14),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 22, 28, 0),
          child: sectionLabel(
            Icons.inventory_2_outlined,
            'Daftar Produk (${pos.cart.length} item)',
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            children: [
              for (final i in pos.cart)
                Container(
                  margin: const EdgeInsets.only(bottom: 4),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F6FF),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      ProductImage(file: i.image, size: 48, radius: 12),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              i.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                            Text(
                              rupiah(i.price),
                              style: const TextStyle(color: AppColors.muted),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${i.qty} × ${rupiah(i.price)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 10, 28, 28),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F0FF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(Icons.shopping_cart_outlined, color: navy),
                const SizedBox(width: 12),
                Text(
                  'Total (${pos.cart.length} item)',
                  style: const TextStyle(fontSize: 15),
                ),
                const Spacer(),
                Text(
                  rupiah(total),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 20,
                    color: Brand.navy,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );

    final right = Padding(
      padding: const EdgeInsets.fromLTRB(28, 18, 28, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Material(
              color: Colors.white,
              shape: const CircleBorder(
                side: BorderSide(color: Color(0xFFD5E2F5)),
              ),
              elevation: 2,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: _busy ? null : () => Navigator.of(context).pop(),
                child: const SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(Icons.close, color: navy),
                ),
              ),
            ),
          ),
          Row(
            children: [
              const IconTile(Icons.account_balance_wallet_outlined, size: 66),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Total Pembayaran',
                    style: TextStyle(fontSize: 16, color: AppColors.text),
                  ),
                  Text(
                    rupiah(total),
                    style: const TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      color: Brand.blue,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 22),
          sectionLabel(
            Icons.account_balance_wallet_outlined,
            'Metode Pembayaran',
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              method('Cash', Icons.payments_outlined),
              const SizedBox(width: 12),
              method('Debit', Icons.credit_card),
            ],
          ),
          const SizedBox(height: 22),
          sectionLabel(Icons.payments_outlined, 'Uang Diterima'),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFB9C6DD), width: 1.2),
            ),
            clipBehavior: Clip.antiAlias,
            child: Row(
              children: [
                Container(
                  width: 70,
                  height: 54,
                  alignment: Alignment.center,
                  color: const Color(0xFFEFF4FD),
                  child: const Text(
                    'Rp',
                    style: TextStyle(fontSize: 17, color: AppColors.text),
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: _cash,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    inputFormatters: const [ThousandsFormatter()],
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.cancel_outlined),
                        onPressed: () => setState(_cash.clear),
                      ),
                    ),
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _submit(),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFDDF7EA),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(
                    color: Color(0xFFBDEFD3),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.currency_exchange,
                    color: Color(0xFF14A455),
                  ),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Kembalian',
                      style: TextStyle(color: Color(0xFF14804A), fontSize: 15),
                    ),
                    Text(
                      rupiah(change),
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0E7A3D),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: _busy ? null : () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(
                  backgroundColor: const Color(0xFFEAF2FF),
                  foregroundColor: Brand.blue,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 30,
                    vertical: 18,
                  ),
                  shape: const StadiumBorder(),
                ),
                child: const Text(
                  'Batal',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 14),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: Brand.buttonGradient,
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: Brand.softShadow(.4),
                ),
                child: FilledButton.icon(
                  onPressed: _busy ? null : _submit,
                  icon: _busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.print),
                  label: const Text(
                    'Bayar & Cetak',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 18,
                    ),
                    shape: const StadiumBorder(),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: 980,
        height: 640,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(flex: 6, child: left),
            const VerticalDivider(width: 1, color: Color(0xFFE8EEF8)),
            Expanded(flex: 5, child: right),
          ],
        ),
      ),
    );
  }
}
