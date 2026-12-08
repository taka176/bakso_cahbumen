// file: lib/screens/my_orders_screen.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../models/order_model.dart';
import '../services/api_service.dart';
import '../widgets/app_widgets.dart';

class MyOrdersScreen extends StatefulWidget {
  const MyOrdersScreen({
    super.key,
    this.refreshTick,
    this.onlyHistory = false,
  });

  /// Beri notifikasi dari HomeScreen setelah pesanan baru dibuat.
  final ValueNotifier<int>? refreshTick;

  /// When true, show only completed/cancelled orders (History tab).
  final bool onlyHistory;

  @override
  State<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends State<MyOrdersScreen> {
  List<OrderModel> _orders = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadOrders();
    widget.refreshTick?.addListener(_onRefreshTick);
  }

  @override
  void dispose() {
    widget.refreshTick?.removeListener(_onRefreshTick);
    super.dispose();
  }

  void _onRefreshTick() => _loadOrders();

  Future<void> _loadOrders() async {
    if (mounted) setState(() => _loading = true);
    try {
      final orders = await ApiService.getMyOrders();
      if (mounted) {
        setState(() {
          _orders = orders;
          _error = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _formatDate(String? raw) {
    if (raw == null || raw.isEmpty) return '-';
    try {
      return DateFormat('d MMM yyyy, HH:mm')
          .format(DateTime.parse(raw).toLocal());
    } catch (_) {
      return raw;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const LoadingView(message: 'Loading orders...');
    if (_error != null) {
      return ErrorView(message: _error!, onRetry: _loadOrders);
    }

    final orders = widget.onlyHistory
        ? _orders
            .where(
              (order) => ['selesai', 'dibatalkan']
                  .contains(order.status.toLowerCase()),
            )
            .toList()
        : _orders
            .where(
              (order) => !['selesai', 'dibatalkan']
                  .contains(order.status.toLowerCase()),
            )
            .toList();

    if (orders.isEmpty) {
      return EmptyView(
        icon: widget.onlyHistory ? Icons.history : Icons.receipt_long_outlined,
        title: widget.onlyHistory ? 'No history yet' : 'No orders yet',
        subtitle: widget.onlyHistory
            ? 'Completed orders will appear here.'
            : 'Choose your favorite menu and place your first order.',
      );
    }

    return RefreshIndicator(
      color: kPrimary,
      onRefresh: _loadOrders,
      child: ListView.separated(
        padding: const EdgeInsets.all(kPad),
        itemCount: orders.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final order = orders[index];
          return Card(
            elevation: 1.5,
            shadowColor: Colors.black.withAlpha(15),
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            child: Padding(
              padding: const EdgeInsets.all(kPad),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          order.kodePesanan,
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      StatusBadge(status: order.statusLabel),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatDate(order.createdAt),
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const Divider(height: 20),
                  ...order.items.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${item.namaMenu ?? 'Menu #${item.menuId}'}  × ${item.jumlah}',
                              style: GoogleFonts.poppins(fontSize: 13),
                            ),
                          ),
                          Text(
                            formatRupiah(item.subtotal),
                            style: GoogleFonts.poppins(fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (order.catatan != null && order.catatan!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Note: ${order.catatan}',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Text(
                        'Total',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        formatRupiah(order.totalHarga),
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: kPrimary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
