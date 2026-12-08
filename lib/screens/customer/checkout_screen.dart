import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/app_theme.dart';
import '../../models/order.dart';
import '../../providers/cart_provider.dart';
import '../../services/api_exception.dart';
import '../../services/order_service.dart';
import '../../utils/money_formatter.dart';
import '../../widgets/primary_button.dart';
import 'order_detail_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tableController = TextEditingController();
  final _recipientNameController = TextEditingController();
  final _recipientPhoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();

  // Satu kunci dipakai ulang kalau request gagal, supaya retry tidak
  // membuat pesanan ganda di server.
  final String _idempotencyKey = _createIdempotencyKey();

  OrderType _orderType = OrderType.takeaway;
  PaymentMethod _paymentMethod = PaymentMethod.qris;
  bool _isSubmitting = false;
  String? _errorMessage;

  static String _createIdempotencyKey() {
    final random = Random.secure();
    return List.generate(
      32,
      (_) => random.nextInt(16).toRadixString(16),
    ).join();
  }

  @override
  void dispose() {
    _tableController.dispose();
    _recipientNameController.dispose();
    _recipientPhoneController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final cart = context.read<CartProvider>();
    if (cart.isEmpty) {
      setState(() => _errorMessage = 'Keranjang kosong nih.');
      return;
    }

    if (!(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final order = await context.read<OrderService>().createOrder(
        orderType: _orderType,
        tableNumber: _orderType == OrderType.dineIn
            ? _tableController.text
            : null,
        recipientName: _orderType == OrderType.delivery
            ? _recipientNameController.text
            : null,
        recipientPhone: _orderType == OrderType.delivery
            ? _recipientPhoneController.text
            : null,
        deliveryAddress: _orderType == OrderType.delivery
            ? _addressController.text
            : null,
        paymentMethod: _paymentMethod,
        notes: _notesController.text,
        idempotencyKey: _idempotencyKey,
        items: cart.lines
            .map(
              (line) =>
                  OrderInputItem(menuId: line.menu.id, quantity: line.quantity),
            )
            .toList(),
      );

      if (!mounted) return;
      cart.clear();

      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(
            Icons.check_circle_outline_rounded,
            color: AppColors.success,
            size: 42,
          ),
          title: const Text('Pesanan masuk!'),
          content: Text(
            'Order #${order.id} udah masuk. '
            'Lanjut bayar dan tunggu diproses ya.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Lihat pesanan'),
            ),
          ],
        ),
      );

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => OrderDetailScreen(orderId: order.id),
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              if (_errorMessage != null) ...[
                _ErrorBanner(message: _errorMessage!),
                const SizedBox(height: 16),
              ],
              _SectionCard(
                title: 'Mau dine-in apa takeaway?',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final type in OrderType.values)
                          ChoiceChip(
                            avatar: Icon(
                              switch (type) {
                                OrderType.dineIn => Icons.restaurant_outlined,
                                OrderType.takeaway =>
                                  Icons.takeout_dining_outlined,
                                OrderType.delivery =>
                                  Icons.local_shipping_outlined,
                              },
                              size: 18,
                            ),
                            label: Text(type.label),
                            selected: _orderType == type,
                            onSelected: _isSubmitting
                                ? null
                                : (_) => setState(() => _orderType = type),
                          ),
                      ],
                    ),
                    if (_orderType == OrderType.dineIn) ...[
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _tableController,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          labelText: 'Nomor meja',
                          hintText: 'Contoh: A12',
                          prefixIcon: Icon(Icons.table_restaurant_outlined),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Nomor meja wajib diisi';
                          }
                          if (value.trim().length > 20) {
                            return 'Nomor meja maksimal 20 karakter';
                          }
                          return null;
                        },
                      ),
                    ],
                    if (_orderType == OrderType.delivery) ...[
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _recipientNameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Nama penerima',
                          hintText: 'Nama orang yang menerima pesanan',
                          prefixIcon: Icon(Icons.person_outline_rounded),
                        ),
                        validator: (value) {
                          final text = value?.trim() ?? '';
                          if (text.isEmpty) {
                            return 'Nama penerima wajib diisi';
                          }
                          if (text.length > 100) {
                            return 'Nama penerima maksimal 100 karakter';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _recipientPhoneController,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Nomor HP/WA penerima',
                          hintText: 'Contoh: 081234567890',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                        validator: (value) {
                          final text = value?.trim() ?? '';
                          if (text.isEmpty) {
                            return 'Nomor HP penerima wajib diisi';
                          }
                          if (text.length > 30) {
                            return 'Nomor HP maksimal 30 karakter';
                          }
                          if (!RegExp(r'^[0-9+()\-\s]+$').hasMatch(text)) {
                            return 'Nomor HP hanya boleh berisi angka dan simbol +()-';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _addressController,
                        maxLines: 3,
                        maxLength: 500,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          labelText: 'Alamat pengiriman',
                          hintText:
                              'Nama jalan, nomor rumah, RT/RW, kelurahan, kota',
                          alignLabelWithHint: true,
                          prefixIcon: Icon(Icons.home_outlined),
                        ),
                        validator: (value) {
                          final text = value?.trim() ?? '';
                          if (text.isEmpty) {
                            return 'Alamat pengiriman wajib diisi';
                          }
                          if (text.length > 500) {
                            return 'Alamat maksimal 500 karakter';
                          }
                          return null;
                        },
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _SectionCard(
                title: 'Bayar pakai apa?',
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final method in PaymentMethod.values)
                      ChoiceChip(
                        avatar: Icon(_paymentIcon(method), size: 18),
                        label: Text(method.label),
                        selected: _paymentMethod == method,
                        onSelected: _isSubmitting
                            ? null
                            : (_) => setState(() => _paymentMethod = method),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _SectionCard(
                title: 'Catatan khusus?',
                child: TextFormField(
                  controller: _notesController,
                  maxLines: 3,
                  maxLength: 1000,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    hintText: 'Contoh: kurang manis atau tanpa es',
                    alignLabelWithHint: true,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _SectionCard(
                title: 'Ringkasan',
                child: Column(
                  children: [
                    for (final line in cart.lines)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${line.quantity}x',
                              style: const TextStyle(
                                color: AppColors.coffee,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(child: Text(line.menu.name)),
                            Text(formatRupiah(line.subtotal)),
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
                          formatRupiah(cart.subtotal),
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
              ),
              const SizedBox(height: 22),
              PrimaryButton(
                label: 'Pesan sekarang',
                icon: Icons.check_rounded,
                isLoading: _isSubmitting,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _paymentIcon(PaymentMethod method) {
    return switch (method) {
      PaymentMethod.cash => Icons.payments_outlined,
      PaymentMethod.qris => Icons.qr_code_rounded,
      PaymentMethod.transfer => Icons.account_balance_outlined,
    };
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _SectionCard({required this.title, required this.child});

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
          child,
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;

  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.2)),
      ),
      child: Text(
        message,
        style: const TextStyle(color: AppColors.danger, fontSize: 13),
      ),
    );
  }
}
