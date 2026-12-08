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
import '../../widgets/status_badge.dart';

enum _PaymentsView { pending, history }

class AdminPaymentsScreen extends StatefulWidget {
  const AdminPaymentsScreen({super.key});

  @override
  State<AdminPaymentsScreen> createState() => _AdminPaymentsScreenState();
}

class _AdminPaymentsScreenState extends State<AdminPaymentsScreen> {
  late final PaymentService _paymentService;
  late final OrderService _orderService;

  List<PendingPayment> _payments = [];
  List<PaymentHistoryEntry> _history = [];

  _PaymentsView _view = _PaymentsView.pending;
  bool _isLoading = true;
  bool _isLoadingHistory = false;
  bool _historyLoaded = false;
  int? _updatingOrderId;
  String? _errorMessage;
  String? _historyError;

  @override
  void initState() {
    super.initState();
    _paymentService = context.read<PaymentService>();
    _orderService = context.read<OrderService>();
    _loadPayments();
  }

  Future<void> _loadPayments() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final payments = await _paymentService.fetchPendingPayments();
      if (!mounted) return;
      setState(() => _payments = payments);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loadHistory() async {
    setState(() {
      _isLoadingHistory = true;
      _historyError = null;
    });

    try {
      final history = await _paymentService.fetchPaymentHistory();
      if (!mounted) return;
      setState(() {
        _history = history;
        _historyLoaded = true;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _historyError = error.message);
    } finally {
      if (mounted) {
        setState(() => _isLoadingHistory = false);
      }
    }
  }

  void _changeView(_PaymentsView view) {
    if (_view == view) return;
    setState(() => _view = view);

    if (view == _PaymentsView.history && !_historyLoaded) {
      _loadHistory();
    }
  }

  Future<void> _refresh() {
    return _view == _PaymentsView.pending ? _loadPayments() : _loadHistory();
  }

  Future<void> _verify(PendingPayment payment, PaymentStatus status) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          status == PaymentStatus.paid
              ? 'Setujui pembayaran?'
              : 'Tolak pembayaran?',
        ),
        content: Text(
          status == PaymentStatus.paid
              ? 'Pesanan #${payment.orderId} akan ditandai lunas.'
              : 'Customer perlu mengirim ulang bukti untuk pesanan #${payment.orderId}.',
        ),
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
    if (confirmed != true || !mounted) return;

    setState(() => _updatingOrderId = payment.orderId);
    try {
      await _orderService.updatePaymentStatus(payment.orderId, status);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == PaymentStatus.paid
                ? 'Pembayaran #${payment.orderId} disetujui'
                : 'Pembayaran #${payment.orderId} ditolak',
          ),
        ),
      );
      _historyLoaded = false;
      await _loadPayments();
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
        setState(() => _updatingOrderId = null);
      }
    }
  }

  void _showProof(String url, String title) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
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
    return Scaffold(
      appBar: AppBar(title: const Text('Verifikasi Pembayaran')),
      body: SafeArea(
        child: Column(
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text('Pending'),
                    selected: _view == _PaymentsView.pending,
                    onSelected: (_) => _changeView(_PaymentsView.pending),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('History'),
                    selected: _view == _PaymentsView.history,
                    onSelected: (_) => _changeView(_PaymentsView.history),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.coffee,
                onRefresh: _refresh,
                child: _view == _PaymentsView.pending
                    ? _buildPending()
                    : _buildHistory(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPending() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return MessageState(
        icon: Icons.wifi_off_rounded,
        title: 'Pembayaran belum bisa dimuat',
        message: _errorMessage!,
        actionLabel: 'Coba lagi',
        onAction: _loadPayments,
      );
    }

    if (_payments.isEmpty) {
      return const MessageState(
        icon: Icons.fact_check_outlined,
        title: 'Gak ada pembayaran pending',
        message: 'Bukti bayar customer bakal muncul di sini.',
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      itemCount: _payments.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final payment = _payments[index];
        final isUpdating = _updatingOrderId == payment.orderId;

        return Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            color: AppColors.paper,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Pesanan #${payment.orderId}',
                      style: const TextStyle(
                        color: AppColors.darkBrown,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    formatRupiah(payment.totalPrice),
                    style: const TextStyle(
                      color: AppColors.coffee,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                payment.customerName,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(
                payment.customerEmail,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '${payment.paymentMethod.label}, ${DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(payment.createdAt)}',
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () => _showProof(
                  payment.proofUrl,
                  'Bukti #${payment.orderId}',
                ),
                icon: const Icon(Icons.image_outlined),
                label: const Text('Lihat bukti'),
              ),
              const SizedBox(height: 10),
              if (isUpdating)
                const Center(child: CircularProgressIndicator())
              else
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
                        onPressed: () => _verify(
                          payment,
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
                        onPressed: () =>
                            _verify(payment, PaymentStatus.paid),
                        icon: const Icon(Icons.check_rounded),
                        label: const Text('Setujui'),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHistory() {
    if (_isLoadingHistory) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_historyError != null) {
      return MessageState(
        icon: Icons.wifi_off_rounded,
        title: 'Riwayat belum bisa dimuat',
        message: _historyError!,
        actionLabel: 'Coba lagi',
        onAction: _loadHistory,
      );
    }

    if (_history.isEmpty) {
      return const MessageState(
        icon: Icons.history_rounded,
        title: 'Belum ada history',
        message: 'Pembayaran yang udah verified/ditolak bakal muncul di sini.',
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      itemCount: _history.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final entry = _history[index];
        final proofUrl = entry.proofUrl?.trim() ?? '';

        return Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            color: AppColors.paper,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Pesanan #${entry.orderId}',
                      style: const TextStyle(
                        color: AppColors.darkBrown,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    formatRupiah(entry.totalPrice),
                    style: const TextStyle(
                      color: AppColors.coffee,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                entry.customerName,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(
                entry.customerEmail,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '${entry.paymentMethod.label}, ${DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(entry.createdAt)}',
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  StatusBadge.payment(entry.paymentStatus),
                  StatusBadge.order(entry.orderStatus),
                ],
              ),
              if (entry.verifiedAt != null) ...[
                const SizedBox(height: 10),
                Text(
                  'Diverifikasi ${DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(entry.verifiedAt!.toLocal())}'
                  '${entry.verifiedBy == null || entry.verifiedBy!.isEmpty ? '' : ' oleh ${entry.verifiedBy}'}',
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                  ),
                ),
              ],
              if (proofUrl.isNotEmpty) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => _showProof(
                    proofUrl,
                    'Bukti #${entry.orderId}',
                  ),
                  icon: const Icon(Icons.image_outlined),
                  label: const Text('Lihat bukti'),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
