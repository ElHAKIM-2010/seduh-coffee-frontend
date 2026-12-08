import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../config/app_theme.dart';
import '../../models/order.dart';
import '../../services/api_exception.dart';
import '../../services/order_service.dart';
import '../../services/payment_service.dart';
import '../../utils/money_formatter.dart';
import '../../widgets/message_state.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/status_badge.dart';

class OrderDetailScreen extends StatefulWidget {
  final int orderId;

  const OrderDetailScreen({super.key, required this.orderId});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  late final OrderService _orderService;
  late final PaymentService _paymentService;

  Order? _order;
  bool _isLoading = true;
  bool _isSubmittingProof = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _orderService = context.read<OrderService>();
    _paymentService = context.read<PaymentService>();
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

  Future<void> _submitProof() async {
    var enteredUrl = '';
    final formKey = GlobalKey<FormState>();

    final proofUrl = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Kirim bukti pembayaran'),
        content: Form(
          key: formKey,
          child: TextFormField(
            onChanged: (value) => enteredUrl = value,
            keyboardType: TextInputType.url,
            autocorrect: false,
            decoration: const InputDecoration(
              labelText: 'URL bukti transfer/QRIS',
              hintText: 'https://...',
            ),
            validator: (value) {
              final text = value?.trim() ?? '';
              final uri = Uri.tryParse(text);
              if (uri == null ||
                  !uri.hasAuthority ||
                  (uri.scheme != 'http' && uri.scheme != 'https')) {
                return 'Masukkan URL lengkap yang valid';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.of(dialogContext).pop(enteredUrl.trim());
              }
            },
            child: const Text('Kirim'),
          ),
        ],
      ),
    );

    if (proofUrl == null || !mounted) return;

    setState(() => _isSubmittingProof = true);
    try {
      await _paymentService.submitProof(
        orderId: widget.orderId,
        proofUrl: proofUrl,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bukti pembayaran berhasil dikirim')),
      );
      await _loadOrder();
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmittingProof = false);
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
                title: 'Pesanan belum bisa dimuat',
                message: _errorMessage!,
                actionLabel: 'Coba lagi',
                onAction: _loadOrder,
              )
            : order == null
            ? const MessageState(
                icon: Icons.receipt_long_outlined,
                title: 'Pesanan tidak ditemukan',
                message: 'Pesanan ini mungkin sudah dihapus.',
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
                        const SizedBox(height: 18),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            StatusBadge.order(order.orderStatus),
                            StatusBadge.payment(order.paymentStatus),
                          ],
                        ),
                        if (order.tableNumber != null) ...[
                          const SizedBox(height: 16),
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
                    _DetailSection(
                      title: 'Pengiriman',
                      children: [
                        _InfoRow(
                          label: 'Penerima',
                          value: order.recipientName ?? '-',
                        ),
                        _InfoRow(
                          label: 'No. HP',
                          value: order.recipientPhone ?? '-',
                        ),
                        _InfoRow(
                          label: 'Alamat',
                          value: order.deliveryAddress ?? '-',
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 18),
                  _DetailSection(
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
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item.menuName),
                                    Text(
                                      formatRupiah(item.price),
                                      style: const TextStyle(
                                        color: AppColors.muted,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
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
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _DetailSection(
                    title: 'Pembayaran',
                    children: [
                      _InfoRow(
                        label: 'Metode',
                        value: order.paymentMethod.label,
                      ),
                      _InfoRow(
                        label: 'Status',
                        value: order.paymentStatus.label,
                      ),
                      if (order.paymentProofUrl != null) ...[
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: () => _showProof(order.paymentProofUrl!),
                          icon: const Icon(Icons.image_outlined),
                          label: const Text('Lihat bukti pembayaran'),
                        ),
                      ],
                      if (order.paymentMethod != PaymentMethod.cash &&
                          (order.paymentStatus == PaymentStatus.unpaid ||
                              order.paymentStatus ==
                                  PaymentStatus.rejected)) ...[
                        const SizedBox(height: 14),
                        PrimaryButton(
                          label: 'Kirim bukti pembayaran',
                          icon: Icons.upload_file_outlined,
                          isLoading: _isSubmittingProof,
                          onPressed: _submitProof,
                        ),
                      ],
                      if (order.paymentStatus == PaymentStatus.pending) ...[
                        const SizedBox(height: 12),
                        const Text(
                          'Bukti sudah dikirim dan sedang diperiksa admin.',
                          style: TextStyle(
                            color: AppColors.mocha,
                            fontSize: 13,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (order.notes != null && order.notes!.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    _DetailSection(
                      title: 'Catatan',
                      children: [Text(order.notes!)],
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

class _DetailSection extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _DetailSection({required this.title, required this.children});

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

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(color: AppColors.muted)),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
