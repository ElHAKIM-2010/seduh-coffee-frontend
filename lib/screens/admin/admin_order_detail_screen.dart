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

class AdminOrderDetailScreen extends StatefulWidget {
  final int orderId;

  const AdminOrderDetailScreen({super.key, required this.orderId});

  @override
  State<AdminOrderDetailScreen> createState() => _AdminOrderDetailScreenState();
}

class _AdminOrderDetailScreenState extends State<AdminOrderDetailScreen> {
  late final OrderService _orderService;

  Order? _order;
  bool _isLoading = true;
  bool _isUpdating = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _orderService = context.read<OrderService>();
    _loadOrder();
  }

  Future<void> _loadOrder() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final order = await _orderService.fetchOrder(widget.orderId);
      if (!mounted) return;
      setState(() => _order = order);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<bool> _confirm(String title, String message) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Ya, lanjut'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _changeStatus(OrderStatus status) async {
    final order = _order;
    if (order == null || order.orderStatus == status) return;

    final confirmed = await _confirm(
      'Ubah status pesanan?',
      'Status #${order.id} akan diubah menjadi ${status.label}.',
    );
    if (!confirmed || !mounted) return;

    setState(() => _isUpdating = true);
    try {
      await _orderService.updateOrderStatus(order.id, status);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Status diubah menjadi ${status.label}')),
      );
      await _loadOrder();
    } on ApiException catch (error) {
      if (!mounted) return;
      _showError(error.message);
    } finally {
      if (mounted) {
        setState(() => _isUpdating = false);
      }
    }
  }

  Future<void> _verifyPayment(PaymentStatus status) async {
    final order = _order;
    if (order == null) return;

    final confirmed = await _confirm(
      status == PaymentStatus.paid
          ? 'Setujui pembayaran?'
          : 'Tolak pembayaran?',
      status == PaymentStatus.paid
          ? 'Pesanan #${order.id} akan ditandai lunas.'
          : 'Customer perlu mengirim ulang bukti pembayaran.',
    );
    if (!confirmed || !mounted) return;

    setState(() => _isUpdating = true);
    try {
      await _orderService.updatePaymentStatus(order.id, status);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == PaymentStatus.paid
                ? 'Pembayaran disetujui'
                : 'Pembayaran ditolak',
          ),
        ),
      );
      await _loadOrder();
    } on ApiException catch (error) {
      if (!mounted) return;
      _showError(error.message);
    } finally {
      if (mounted) {
        setState(() => _isUpdating = false);
      }
    }
  }

  void _showProof(String url) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Bukti pembayaran'),
        content: SizedBox(
          width: 320,
          child: Image.network(
            url,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.broken_image_outlined,
                  color: AppColors.muted,
                  size: 42,
                ),
                const SizedBox(height: 12),
                SelectableText(url),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.danger),
    );
  }

  @override
  Widget build(BuildContext context) {
    final order = _order;

    return Scaffold(
      appBar: AppBar(title: Text('Pesanan #${widget.orderId}')),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _errorMessage != null
            ? MessageState(
                icon: Icons.wifi_off_rounded,
                title: 'Detail pesanan gagal dimuat',
                message: _errorMessage!,
                actionLabel: 'Coba lagi',
                onAction: _loadOrder,
              )
            : order == null
            ? const MessageState(
                icon: Icons.receipt_long_outlined,
                title: 'Pesanan tidak ditemukan',
                message: 'Data pesanan tidak tersedia.',
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.darkBrown,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pesanan #${order.id}',
                          style: const TextStyle(
                            color: AppColors.paper,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${order.customerLabel}, ${order.orderType.label}',
                          style: TextStyle(
                            color: AppColors.cream.withValues(alpha: 0.7),
                          ),
                        ),
                        if (order.customerEmail?.trim().isNotEmpty ?? false) ...[
                          const SizedBox(height: 4),
                          Text(
                            order.customerEmail!.trim(),
                            style: TextStyle(
                              color: AppColors.cream.withValues(alpha: 0.6),
                              fontSize: 12,
                            ),
                          ),
                        ],
                        const SizedBox(height: 6),
                        Text(
                          DateFormat(
                            'dd MMM yyyy, HH:mm',
                            'id_ID',
                          ).format(order.createdAt),
                          style: TextStyle(
                            color: AppColors.cream.withValues(alpha: 0.7),
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            StatusBadge.order(order.orderStatus),
                            StatusBadge.payment(order.paymentStatus),
                          ],
                        ),
                        if (order.tableNumber != null) ...[
                          const SizedBox(height: 14),
                          Text(
                            'Meja ${order.tableNumber}',
                            style: const TextStyle(
                              color: AppColors.cream,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (order.orderType == OrderType.delivery) ...[
                    const SizedBox(height: 14),
                    _AdminSection(
                      title: 'Pengiriman',
                      children: [
                        _DeliveryInfoRow(
                          label: 'Penerima',
                          value: order.recipientName ?? '-',
                        ),
                        _DeliveryInfoRow(
                          label: 'No. HP',
                          value: order.recipientPhone ?? '-',
                        ),
                        _DeliveryInfoRow(
                          label: 'Alamat',
                          value: order.deliveryAddress ?? '-',
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),
                  _AdminSection(
                    title: 'Status pesanan',
                    children: [
                      InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Ubah status',
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<OrderStatus>(
                            value: order.orderStatus,
                            isExpanded: true,
                            isDense: true,
                            items: [
                              for (final status in <OrderStatus>[
                                order.orderStatus,
                                ...allowedOrderStatusTransitions(
                                  order.orderStatus,
                                  order.orderType,
                                ).where(
                                  (status) =>
                                      status != OrderStatus.completed ||
                                      order.paymentStatus ==
                                          PaymentStatus.paid,
                                ),
                              ])
                                DropdownMenuItem(
                                  value: status,
                                  child: Text(
                                    status == order.orderStatus
                                        ? '${status.label} (sekarang)'
                                        : status.label,
                                  ),
                                ),
                            ],
                            onChanged: _isUpdating
                                ? null
                                : (status) {
                                    if (status != null) _changeStatus(status);
                                  },
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _AdminSection(
                    title: 'Rincian pesanan',
                    children: [
                      for (final item in order.items)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${item.quantity}x',
                                style: const TextStyle(
                                  color: AppColors.coffee,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(child: Text(item.menuName)),
                              Text(formatRupiah(item.subtotal)),
                            ],
                          ),
                        ),
                      const Divider(),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Total',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                          Text(
                            formatRupiah(order.totalPrice),
                            style: const TextStyle(
                              color: AppColors.coffee,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _AdminSection(
                    title: 'Pembayaran',
                    children: [
                      Text('Metode: ${order.paymentMethod.label}'),
                      const SizedBox(height: 6),
                      Text('Status: ${order.paymentStatus.label}'),
                      if (order.paymentProofUrl != null) ...[
                        const SizedBox(height: 14),
                        OutlinedButton.icon(
                          onPressed: () => _showProof(order.paymentProofUrl!),
                          icon: const Icon(Icons.image_outlined),
                          label: const Text('Lihat bukti'),
                        ),
                      ],
                      if (order.paymentMethod == PaymentMethod.cash &&
                          order.paymentStatus == PaymentStatus.unpaid) ...[
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          onPressed: _isUpdating
                              ? null
                              : () => _verifyPayment(PaymentStatus.paid),
                          icon: const Icon(Icons.check_rounded),
                          label: const Text('Tandai lunas'),
                        ),
                      ],
                      if (order.paymentMethod != PaymentMethod.cash &&
                          order.paymentProofUrl != null &&
                          (order.paymentStatus == PaymentStatus.pending ||
                              order.paymentStatus == PaymentStatus.unpaid ||
                              order.paymentStatus ==
                                  PaymentStatus.rejected)) ...[
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.danger,
                                  side: const BorderSide(
                                    color: AppColors.danger,
                                  ),
                                ),
                                onPressed: _isUpdating
                                    ? null
                                    : () => _verifyPayment(
                                        PaymentStatus.rejected,
                                      ),
                                icon: const Icon(Icons.close_rounded),
                                label: const Text('Tolak'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.success,
                                ),
                                onPressed: _isUpdating
                                    ? null
                                    : () => _verifyPayment(PaymentStatus.paid),
                                icon: const Icon(Icons.check_rounded),
                                label: const Text('Setujui'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                  if (order.notes != null && order.notes!.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    _AdminSection(
                      title: 'Catatan customer',
                      children: [Text(order.notes!)],
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

class _DeliveryInfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _DeliveryInfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 78,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.muted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminSection extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _AdminSection({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.darkBrown,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}
