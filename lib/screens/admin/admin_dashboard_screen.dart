import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../config/app_theme.dart';
import '../../models/menu.dart';
import '../../models/order.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_exception.dart';
import '../../services/menu_service.dart';
import '../../services/order_service.dart';
import '../../services/payment_service.dart';
import '../../utils/money_formatter.dart';
import '../../widgets/message_state.dart';
import '../../widgets/status_badge.dart';
import 'admin_order_detail_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  final VoidCallback onOpenMenus;
  final VoidCallback onOpenOrders;
  final VoidCallback onOpenPayments;

  const AdminDashboardScreen({
    super.key,
    required this.onOpenMenus,
    required this.onOpenOrders,
    required this.onOpenPayments,
  });

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  late final MenuService _menuService;
  late final OrderService _orderService;
  late final PaymentService _paymentService;

  List<MenuItem> _menus = [];
  List<Order> _orders = [];
  List<PendingPayment> _payments = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _menuService = context.read<MenuService>();
    _orderService = context.read<OrderService>();
    _paymentService = context.read<PaymentService>();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait<Object>([
        _menuService.fetchMenus(),
        _orderService.fetchOrders(),
        _paymentService.fetchPendingPayments(),
      ]);
      if (!mounted) return;

      setState(() {
        _menus = results[0] as List<MenuItem>;
        _orders = results[1] as List<Order>;
        _payments = results[2] as List<PendingPayment>;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final activeOrders = _orders
        .where(
          (order) =>
              order.orderStatus == OrderStatus.waiting ||
              order.orderStatus == OrderStatus.processing ||
              order.orderStatus == OrderStatus.packed ||
              order.orderStatus == OrderStatus.ready ||
              order.orderStatus == OrderStatus.delivering,
        )
        .toList();
    final paidOrders = _orders.where(
      (order) => order.paymentStatus == PaymentStatus.paid,
    );
    final revenue = paidOrders.fold<double>(
      0,
      (total, order) => total + order.totalPrice,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Ringkasan')),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.coffee,
          onRefresh: _loadDashboard,
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _errorMessage != null
              ? MessageState(
                  icon: Icons.wifi_off_rounded,
                  title: 'Ringkasan belum bisa dimuat',
                  message: _errorMessage!,
                  actionLabel: 'Coba lagi',
                  onAction: _loadDashboard,
                )
              : ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: AppColors.darkBrown,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Halo, ${auth.user?.firstName ?? 'Admin'}.',
                            style: TextStyle(
                              color: AppColors.cream.withValues(alpha: 0.72),
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 7),
                          const Text(
                            'Selamat menyeduh\nhari ini.',
                            style: TextStyle(
                              color: AppColors.paper,
                              fontSize: 27,
                              height: 1.12,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.7,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            DateFormat(
                              'EEEE, dd MMMM yyyy',
                              'id_ID',
                            ).format(DateTime.now()),
                            style: TextStyle(
                              color: AppColors.cream.withValues(alpha: 0.65),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _StatCard(
                            label: 'Pesanan aktif',
                            value: '${activeOrders.length}',
                            icon: Icons.local_shipping_outlined,
                            onTap: widget.onOpenOrders,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _StatCard(
                            label: 'Perlu verifikasi',
                            value: '${_payments.length}',
                            icon: Icons.fact_check_outlined,
                            onTap: widget.onOpenPayments,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _StatCard(
                            label: 'Menu tersedia',
                            value:
                                '${_menus.where((menu) => menu.isAvailable).length}/${_menus.length}',
                            icon: Icons.local_cafe_outlined,
                            onTap: widget.onOpenMenus,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _StatCard(
                            label: 'Total lunas',
                            value: formatRupiah(revenue),
                            icon: Icons.payments_outlined,
                            onTap: widget.onOpenPayments,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 26),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Pesanan berjalan',
                            style: TextStyle(
                              color: AppColors.darkBrown,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: widget.onOpenOrders,
                          child: const Text('Lihat semua'),
                        ),
                      ],
                    ),
                    if (activeOrders.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.paper,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.line),
                        ),
                        child: const Text(
                          'Belum ada pesanan aktif. Pesanan baru akan muncul di sini.',
                          style: TextStyle(color: AppColors.muted),
                        ),
                      )
                    else
                      for (final order in activeOrders.take(5))
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: _DashboardOrderTile(
                            order: order,
                            onTap: () {
                              Navigator.of(context).push<void>(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      AdminOrderDetailScreen(orderId: order.id),
                                ),
                              );
                            },
                          ),
                        ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.paper,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: AppColors.caramel, size: 22),
              const SizedBox(height: 13),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  style: const TextStyle(
                    color: AppColors.darkBrown,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                style: const TextStyle(color: AppColors.muted, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardOrderTile extends StatelessWidget {
  final Order order;
  final VoidCallback onTap;

  const _DashboardOrderTile({required this.order, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.paper,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pesanan #${order.id}',
                      style: const TextStyle(
                        color: AppColors.darkBrown,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${order.orderType.label}, ${formatRupiah(order.totalPrice)}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              StatusBadge.order(order.orderStatus),
            ],
          ),
        ),
      ),
    );
  }
}
