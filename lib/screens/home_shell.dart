import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../widgets/decor.dart';
import '../state/auth_state.dart';
import 'changepass_screen.dart';
import 'settings_screen.dart';
import 'dashboard_screen.dart';
import 'opname_screens.dart';
import 'pos_screen.dart';
import 'print_report_screen.dart';
import 'purchase_screens.dart';
import 'report_screen.dart';
import 'transaction_list_screen.dart';

class _NavItem {
  final String label;
  final IconData icon;
  final bool adminOnly;
  final Widget Function() builder;
  const _NavItem(this.label, this.icon, this.builder, {this.adminOnly = false});
}

/// Kerangka utama: sidebar sama dengan views/header_pos.php.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  // Halaman dibuat ulang tiap kali dipilih supaya data selalu segar,
  // seperti navigasi halaman di versi web.
  int _generation = 0;

  static final List<_NavItem> _items = [
    _NavItem('POS', Icons.shopping_cart, () => const PosScreen()),
    _NavItem(
      'Dashboard',
      Icons.dashboard_outlined,
      () => const DashboardScreen(),
      adminOnly: true,
    ),
    _NavItem(
      'Transaction List',
      Icons.receipt_long,
      () => const TransactionListScreen(),
    ),
    _NavItem('Laporan', Icons.description_outlined, () => const ReportScreen()),
    _NavItem(
      'Cetak Laporan',
      Icons.print_outlined,
      () => const PrintReportScreen(),
    ),
    _NavItem(
      'Purchase',
      Icons.request_quote_outlined,
      () => const PurchaseListScreen(),
      adminOnly: true,
    ),
    _NavItem(
      'Opname',
      Icons.fact_check_outlined,
      () => const OpnameListScreen(),
      adminOnly: true,
    ),
    _NavItem(
      'Ubah Password',
      Icons.key_outlined,
      () => const ChangePasswordScreen(),
    ),
    _NavItem('Setting', Icons.settings_outlined, () => const SettingsScreen()),
  ];

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthState>().user!;
    final items = _items.where((i) => !i.adminOnly || user.isAdmin).toList();
    if (_index >= items.length) _index = 0;
    final current = items[_index];

    return Scaffold(
      backgroundColor: Brand.sky,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 264,
            child: ClipRRect(
              borderRadius: const BorderRadius.only(
                bottomRight: Radius.circular(28),
              ),
              child: SidebarBackground(
                child: Column(
                  children: [
                    const SizedBox(
                      height: 100,
                      child: Padding(
                        padding: EdgeInsets.only(left: 26, top: 6),
                        child: Row(
                          children: [
                            Icon(
                              Icons.shopping_cart_outlined,
                              color: Colors.white,
                              size: 38,
                            ),
                            SizedBox(width: 12),
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'ROXY CELL',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  'Retail & Accessories',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(14, 22, 14, 10),
                        children: [
                          for (var i = 0; i < items.length; i++)
                            _SideTile(
                              icon: items[i].icon,
                              label: items[i].label,
                              selected: i == _index,
                              onTap: () => setState(() {
                                _index = i;
                                _generation++;
                              }),
                            ),
                          _SideTile(
                            icon: Icons.logout,
                            label: 'Logout',
                            selected: false,
                            onTap: () => context.read<AuthState>().logout(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: AppBackdrop(
              child: KeyedSubtree(
                key: ValueKey('${current.label}-$_generation'),
                // Navigator bersarang: halaman yang di-push (master data, detail) tetap
                // tampil di dalam area konten, sidebar tidak hilang.
                child: Navigator(
                  onGenerateRoute: (_) => MaterialPageRoute(
                    builder: (_) => Material(
                      type: MaterialType.transparency,
                      child: current.builder(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SideTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _SideTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: selected
                ? const LinearGradient(
                    colors: [Color(0xFF1E7BFF), Color(0xFF0A55E0)],
                  )
                : null,
            boxShadow: selected ? Brand.softShadow(.4) : null,
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
              child: Row(
                children: [
                  Icon(icon, size: 22, color: Colors.white),
                  const SizedBox(width: 16),
                  Text(
                    label,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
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
