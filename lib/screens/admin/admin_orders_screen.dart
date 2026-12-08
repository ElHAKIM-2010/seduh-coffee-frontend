import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../config/app_theme.dart';
import '../../models/order.dart';
import '../../services/api_exception.dart';
import '../../services/order_service.dart';
import '../../utils/money_formatter.dart';
import '../../widgets/message_state.dart';
import '../../widgets/status_badge.dart';
import 'admin_order_detail_screen.dart';

class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  static const _pageSize = 20;

  late final OrderService _orderService;

  List<Order> _orders = [];
  OrderStatus? _filter;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = false;
  int _page = 1;
  int _requestId = 0;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _orderService = context.read<OrderService>();
    _loadOrders();
  }

  Future<void> _loadOrders({bool reset = true}) async {
    final requestId = ++_requestId;
    final targetPage = reset ? 1 : _page + 1;

    setState(() {
      if (reset) {
        _isLoading = true;
      } else {
        _isLoadingMore = true;
      }
      _errorMessage = null;
    });

    try {
      final result = await _orderService.fetchOrdersPage(
        page: targetPage,
        limit: _pageSize,
        orderStatus: _filter,
      );
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _orders = reset ? result.orders : [..._orders, ...result.orders];
        _page = result.page;
        _hasMore = result.hasMore;
      });
    } on ApiException catch (error) {
      if (!mounted || requestId != _requestId) return;
      if (reset) {
        setState(() => _errorMessage = error.message);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.message),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } finally {
      if (mounted && requestId == _requestId) {
        setState(() {
          _isLoading = false;
          _isLoadingMore = false;
        });
      }
    }
  }

  void _changeFilter(OrderStatus? status) {
    if (_filter == status) return;
    setState(() => _filter = status);
    _loadOrders();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('List Pesanan')),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.coffee,
          onRefresh: _loadOrders,
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _errorMessage != null
              ? MessageState(
                  icon: Icons.wifi_off_rounded,
                  title: 'Pesanan belum bisa dimuat',
                  message: _errorMessage!,
                  actionLabel: 'Coba lagi',
                  onAction: _loadOrders,
                )
              : ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          FilterChip(
                            label: const Text('Semua'),
                            selected: _filter == null,
                            onSelected: (_) => _changeFilter(null),
                          ),
                          for (final status in OrderStatus.values)
                            Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: FilterChip(
                                label: Text(status.label),
                                selected: _filter == status,
                                onSelected: (_) => _changeFilter(status),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (_orders.isEmpty)
                      MessageState(
                        icon: _filter == null
                            ? Icons.receipt_long_outlined
                            : Icons.filter_alt_off_outlined,
                        title: _filter == null
                            ? 'Belum ada pesanan'
                            : 'Gak ada yang cocok',
                        message: _filter == null
                            ? 'Pesanan customer bakal muncul di sini.'
                            : 'Coba filter lain deh.',
                      )
                    else
                      for (final order in _orders)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _AdminOrderTile(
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
                    if (_hasMore)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: OutlinedButton.icon(
                          onPressed: _isLoadingMore
                              ? null
                              : () => _loadOrders(reset: false),
                          icon: _isLoadingMore
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.expand_more_rounded),
                          label: Text(
                            _isLoadingMore
                                ? 'Memuat...'
                                : 'Muat lebih banyak',
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _AdminOrderTile extends StatelessWidget {
  final Order order;
  final VoidCallback onTap;

  const _AdminOrderTile({required this.order, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.paper,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Pesanan #${order.id}',
                      style: const TextStyle(
                        color: AppColors.darkBrown,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    formatRupiah(order.totalPrice),
                    style: const TextStyle(
                      color: AppColors.coffee,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${order.customerLabel}, ${order.orderType.label}',
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
              const SizedBox(height: 4),
              Text(
                DateFormat(
                  'dd MMM yyyy, HH:mm',
                  'id_ID',
                ).format(order.createdAt),
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
              const SizedBox(height: 13),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  StatusBadge.order(order.orderStatus),
                  StatusBadge.payment(order.paymentStatus),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
