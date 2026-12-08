import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/app_theme.dart';
import '../../models/menu.dart';
import '../../services/api_exception.dart';
import '../../services/menu_service.dart';
import '../../widgets/primary_button.dart';

class AdminMenuFormScreen extends StatefulWidget {
  final MenuItem? menu;
  final List<String> categories;

  const AdminMenuFormScreen({super.key, this.menu, this.categories = const []});

  @override
  State<AdminMenuFormScreen> createState() => _AdminMenuFormScreenState();
}

class _AdminMenuFormScreenState extends State<AdminMenuFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _imageUrlController = TextEditingController();
  final _categoryController = TextEditingController();

  bool _isAvailable = true;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final menu = widget.menu;
    if (menu != null) {
      _nameController.text = menu.name;
      _descriptionController.text = menu.description ?? '';
      _priceController.text = menu.price == menu.price.roundToDouble()
          ? menu.price.toStringAsFixed(0)
          : menu.price.toString();
      _imageUrlController.text = menu.imageUrl ?? '';
      _categoryController.text = menu.category;
      _isAvailable = menu.isAvailable;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _imageUrlController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  double? _parsePrice(String value) {
    return double.tryParse(value.trim().replaceAll(',', '.'));
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final price = _parsePrice(_priceController.text);
    if (price == null || !price.isFinite || price < 0) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final menuService = context.read<MenuService>();
    final name = _nameController.text;
    final description = _descriptionController.text;
    final imageUrl = _imageUrlController.text;
    final category = _categoryController.text;

    try {
      final menu = widget.menu;
      if (menu == null) {
        await menuService.createMenu(
          name: name,
          description: description,
          price: price,
          imageUrl: imageUrl,
          category: category,
          isAvailable: _isAvailable,
        );
      } else {
        await menuService.updateMenu(
          menu.id,
          name: name,
          description: description,
          price: price,
          imageUrl: imageUrl,
          category: category,
          isAvailable: _isAvailable,
        );
      }

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.menu != null;
    final suggestions = <String>{
      'Coffee',
      'Non Coffee',
      'Makanan',
      'Lainnya',
      ...widget.categories,
    }.toList();

    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? 'Edit Menu' : 'Tambah Menu')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              children: [
                Form(
                  key: _formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_errorMessage != null) ...[
                        _ErrorBanner(message: _errorMessage!),
                        const SizedBox(height: 18),
                      ],
                      TextFormField(
                        controller: _nameController,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Nama menu',
                          hintText: 'Contoh: Es Kopi Seduh',
                          prefixIcon: Icon(Icons.local_cafe_outlined),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Nama menu wajib diisi';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _categoryController,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Kategori',
                          hintText: 'Coffee, Non Coffee, atau Makanan',
                          prefixIcon: Icon(Icons.category_outlined),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Kategori wajib diisi';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final category in suggestions)
                            ActionChip(
                              label: Text(category),
                              onPressed: _isSaving
                                  ? null
                                  : () => _categoryController.text = category,
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _priceController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Harga',
                          hintText: 'Contoh: 15000',
                          prefixText: 'Rp ',
                          prefixIcon: Icon(Icons.payments_outlined),
                        ),
                        validator: (value) {
                          final price = _parsePrice(value ?? '');
                          if (price == null || !price.isFinite || price < 0) {
                            return 'Harga harus berupa angka tidak negatif';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _descriptionController,
                        maxLines: 3,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          labelText: 'Deskripsi',
                          hintText: 'Jelaskan rasa atau isi menu',
                          alignLabelWithHint: true,
                          prefixIcon: Icon(Icons.notes_rounded),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _imageUrlController,
                        keyboardType: TextInputType.url,
                        textInputAction: TextInputAction.done,
                        autocorrect: false,
                        decoration: const InputDecoration(
                          labelText: 'URL gambar',
                          hintText: 'https://...',
                          helperText: 'Tempel tautan file gambar, bukan halaman artikel',
                          helperMaxLines: 2,
                          prefixIcon: Icon(Icons.image_outlined),
                        ),
                        validator: (value) {
                          final imageUrl = value?.trim() ?? '';
                          if (imageUrl.isEmpty) return null;

                          final uri = Uri.tryParse(imageUrl);
                          if (uri == null ||
                              !uri.hasAuthority ||
                              (uri.scheme != 'http' && uri.scheme != 'https')) {
                            return 'Gunakan URL lengkap dengan http:// atau https://';
                          }
                          return null;
                        },
                      ),
                      ValueListenableBuilder<TextEditingValue>(
                        valueListenable: _imageUrlController,
                        builder: (context, value, child) {
                          final imageUrl = value.text.trim();
                          if (imageUrl.isEmpty) return const SizedBox.shrink();

                          final uri = Uri.tryParse(imageUrl);
                          final isValidUrl =
                              uri != null &&
                              uri.hasAuthority &&
                              (uri.scheme == 'http' || uri.scheme == 'https');

                          return Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                height: 176,
                                color: AppColors.cream,
                                child: isValidUrl
                                    ? Image.network(
                                        imageUrl,
                                        fit: BoxFit.cover,
                                        width: double.infinity,
                                        height: double.infinity,
                                        loadingBuilder:
                                            (context, child, progress) =>
                                                progress == null
                                                ? child
                                                : const _PreviewMessage(
                                                    icon: Icons
                                                        .hourglass_top_rounded,
                                                    title: 'Memuat foto',
                                                    message: 'Foto sedang diambil dari tautan',
                                                  ),
                                        errorBuilder: (_, _, _) =>
                                            const _PreviewMessage(
                                              icon: Icons.link_off_rounded,
                                              title: 'Foto belum bisa dimuat',
                                              message: 'Gunakan tautan file gambar, bukan halaman artikel\nKlik kanan foto lalu salin alamat gambar',
                                            ),
                                      )
                                    : const _PreviewMessage(
                                        icon: Icons.link_rounded,
                                        title: 'Lengkapi URL gambar',
                                        message: 'Gunakan alamat lengkap dengan http:// atau https://',
                                      ),
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 18),
                      Material(
                        color: AppColors.paper,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: const BorderSide(color: AppColors.line),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: SwitchListTile(
                          value: _isAvailable,
                          onChanged: _isSaving
                              ? null
                              : (value) => setState(() => _isAvailable = value),
                          title: const Text(
                            'Tersedia untuk dipesan',
                            style: TextStyle(
                              color: AppColors.darkBrown,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: const Text(
                            'Matikan jika menu sedang habis.',
                            style: TextStyle(color: AppColors.muted),
                          ),
                          activeThumbColor: AppColors.success,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      PrimaryButton(
                        label: isEditing ? 'Simpan' : 'Tambah',
                        icon: Icons.save_outlined,
                        isLoading: _isSaving,
                        onPressed: _submit,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PreviewMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _PreviewMessage({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.coffee, size: 30),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.darkBrown,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 12,
                height: 1.45,
              ),
            ),
          ],
        ),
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.22)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.danger,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.danger,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
