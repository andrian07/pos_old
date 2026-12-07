import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/receipt_printer.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../models/models.dart';
import '../services/pos_service.dart';
import '../state/auth_state.dart';
import '../widgets/common.dart';

/// Pos/transaction_list: transaksi kemarin & hari ini (sama dengan query web).
class TransactionListScreen extends StatefulWidget {
  const TransactionListScreen({super.key});

  @override
  State<TransactionListScreen> createState() => _TransactionListScreenState();
}

class _TransactionListScreenState extends State<TransactionListScreen> {
  final _svc = PosService();
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final rows = await guarded(context, _svc.transactions);
    if (!mounted) return;
    setState(() {
      _rows = rows ?? _rows;
      _loading = false;
    });
  }

  Future<void> _print(Map<String, dynamic> row) async {
    final rows = await guarded(
      context,
      () => _svc.receiptRepeat(asInt(row['transaction_id'])),
    );
    if (rows == null || !mounted) return;
    await guarded(
      context,
      () => ReceiptPrinter.printInvoice(rows, reprint: true),
    );
  }

  Future<void> _cancel(Map<String, dynamic> row) async {
    final ok = await confirmDialog(
      context,
      text: "Apakah Anda Yakin Menghapus '${asStr(row['transaction_inv'])}' ?",
      confirmLabel: 'Hapus',
    );
    if (!ok || !mounted) return;
    final err = await guarded(
      context,
      () => _svc.cancelTransaction(asInt(row['transaction_id'])),
    );
    if (!mounted) return;
    if (err != null) {
      await showError(context, err);
    } else {
      showToast(context, 'Saved!');
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthState>().user!;

    return PageFrame(
      title: 'List Transaction',
      actions: [
        FilledButton.icon(
          onPressed: _load,
          icon: const Icon(Icons.sync),
          label: const Text('Reload'),
        ),
      ],
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : DataTableCard(
              columns: const [
                DataColumnSpec('No'),
                DataColumnSpec('Transaction Invoice'),
                DataColumnSpec('Meja'),
                DataColumnSpec('Tanggal'),
                DataColumnSpec('Pembayaran'),
                DataColumnSpec('Sub Total', numeric: true),
                DataColumnSpec('Tax', numeric: true),
                DataColumnSpec('Total', numeric: true),
                DataColumnSpec('Status'),
                DataColumnSpec('Action'),
              ],
              searchText: [
                for (final r in _rows)
                  '${r['transaction_id']} ${r['transaction_inv']} ${r['transaction_table']} ${r['transaction_payment_type']}',
              ],
              rows: [
                for (final r in _rows)
                  [
                    Text(asStr(r['transaction_id'])),
                    Text(asStr(r['transaction_inv'])),
                    Text(asStr(r['transaction_table'])),
                    Text(dateDMY(r['transaction_date'])),
                    Text(asStr(r['transaction_payment_type'])),
                    Text(rpPhp(r['transaction_sub_total'])),
                    Text(rpPhp(r['transaction_tax'])),
                    Text(rpPhp(r['transaction_total'])),
                    asStr(r['is_cancelled']) == 'Y'
                        ? const StatusBadge('Dibatalkan', AppColors.danger)
                        : const StatusBadge('Aktif', AppColors.success),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconAction(
                          icon: Icons.print,
                          tooltip: 'Cetak ulang',
                          onPressed: () => _print(r),
                        ),
                        // Aturan sama dengan transaction_list_view.php.
                        if (asStr(r['is_cancelled']) != 'Y' &&
                            _canCancel(user, r))
                          IconAction(
                            icon: Icons.delete_outline,
                            tooltip: 'Batalkan',
                            color: AppColors.danger,
                            onPressed: () => _cancel(r),
                          ),
                      ],
                    ),
                  ],
              ],
            ),
    );
  }

  bool _canCancel(SessionUser user, Map<String, dynamic> row) =>
      user.role == 'Owner' || asInt(row['transaction_user_id']) == user.id;
}
