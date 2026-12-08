import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/app_theme.dart';
import '../../models/table.dart';
import '../../services/api_exception.dart';
import '../../services/table_service.dart';
import '../../widgets/message_state.dart';
import '../../widgets/primary_button.dart';

class AdminTablesScreen extends StatefulWidget {
  const AdminTablesScreen({super.key});

  @override
  State<AdminTablesScreen> createState() => _AdminTablesScreenState();
}

class _AdminTablesScreenState extends State<AdminTablesScreen> {
  late final TableService _tableService;
  List<AppTable> _tables = [];
  bool _isLoading = true;
  String? _errorMessage;
  int? _deletingTableId;

  @override
  void initState() {
    super.initState();
    _tableService = context.read<TableService>();
    _loadTables();
  }

  Future<void> _loadTables() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final tables = await _tableService.fetchTables();
      if (!mounted) return;
      setState(() => _tables = tables);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _openForm(AppTable? table) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => AdminTableFormScreen(table: table),
      ),
    );
    if (changed == true && mounted) {
      await _loadTables();
      if (mounted) {
        _showMessage(table == null ? 'Meja berhasil ditambahkan' : 'Meja berhasil diperbarui');
      }
    }
  }

  Future<void> _confirmDelete(AppTable table) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus meja ini?'),
        content: Text('Meja ${table.number} bakal dihapus permanen. Yakin?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _deletingTableId = table.id);
    try {
      await _tableService.deleteTable(table.id);
      if (!mounted) return;
      setState(() => _tables.removeWhere((item) => item.id == table.id));
      _showMessage('Meja ${table.number} berhasil dihapus');
    } on ApiException catch (error) {
      if (!mounted) return;
      _showMessage(error.message, isError: true);
    } finally {
      if (mounted) setState(() => _deletingTableId = null);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.danger : AppColors.darkBrown,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manajemen Meja')),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.coffee,
        onPressed: () => _openForm(null),
        child: const Icon(Icons.add_rounded, color: AppColors.paper),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.coffee,
          onRefresh: _loadTables,
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _errorMessage != null
              ? MessageState(
                  icon: Icons.wifi_off_rounded,
                  title: 'Meja belum bisa dimuat',
                  message: _errorMessage!,
                  actionLabel: 'Coba lagi',
                  onAction: _loadTables,
                )
              : _tables.isEmpty
              ? MessageState(
                  icon: Icons.table_restaurant_outlined,
                  title: 'Belum ada meja',
                  message: 'Tambah meja dulu agar customer bisa pilih saat dine-in.',
                  actionLabel: 'Tambah',
                  onAction: () => _openForm(null),
                )
              : ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                  itemCount: _tables.length,
                  itemBuilder: (context, index) {
                    final table = _tables[index];
                    return _TableTile(
                      table: table,
                      isDeleting: _deletingTableId == table.id,
                      onEdit: _deletingTableId == null ? () => _openForm(table) : null,
                      onDelete: _deletingTableId == null ? () => _confirmDelete(table) : null,
                    );
                  },
                ),
        ),
      ),
    );
  }
}

class _TableTile extends StatelessWidget {
  final AppTable table;
  final bool isDeleting;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _TableTile({
    required this.table,
    required this.isDeleting,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onEdit,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.line),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppColors.cream,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.table_restaurant_outlined,
                    color: AppColors.coffee,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Meja ${table.number}',
                        style: const TextStyle(
                          color: AppColors.darkBrown,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Kapasitas ${table.capacity} orang',
                        style: const TextStyle(color: AppColors.muted, fontSize: 12),
                      ),
                      const SizedBox(height: 6),
                      _TableStatusBadge(status: table.status),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                Column(
                  children: [
                    IconButton(
                      tooltip: 'Edit meja ${table.number}',
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined, color: AppColors.coffee),
                    ),
                    if (isDeleting)
                      const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.danger,
                        ),
                      )
                    else
                      IconButton(
                        tooltip: 'Hapus meja ${table.number}',
                        onPressed: onDelete,
                        icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TableStatusBadge extends StatelessWidget {
  final String status;

  const _TableStatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      'available' => ('Tersedia', AppColors.success),
      'occupied' => ('Terisi', AppColors.caramel),
      _ => ('Maintenance', AppColors.muted),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class AdminTableFormScreen extends StatefulWidget {
  final AppTable? table;

  const AdminTableFormScreen({super.key, this.table});

  @override
  State<AdminTableFormScreen> createState() => _AdminTableFormScreenState();
}

class _AdminTableFormScreenState extends State<AdminTableFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _numberController = TextEditingController();
  final _capacityController = TextEditingController();

  String _status = 'available';
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final table = widget.table;
    if (table != null) {
      _numberController.text = table.number;
      _capacityController.text = '${table.capacity}';
      _status = table.status;
    }
  }

  @override
  void dispose() {
    _numberController.dispose();
    _capacityController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final service = context.read<TableService>();
    final number = _numberController.text;
    final capacity = int.parse(_capacityController.text);

    try {
      final table = widget.table;
      if (table == null) {
        await service.createTable(number: number, capacity: capacity, status: _status);
      } else {
        await service.updateTable(
          id: table.id,
          number: number,
          capacity: capacity,
          status: _status,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.table != null;

    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? 'Edit Meja' : 'Tambah Meja')),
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
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.danger.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.danger.withValues(alpha: 0.22)),
                          ),
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(color: AppColors.danger, fontSize: 13),
                          ),
                        ),
                        const SizedBox(height: 18),
                      ],
                      TextFormField(
                        controller: _numberController,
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
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _capacityController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Kapasitas (jumlah kursi)',
                          hintText: 'Contoh: 4',
                          prefixIcon: Icon(Icons.group_outlined),
                        ),
                        validator: (value) {
                          final parsed = int.tryParse(value?.trim() ?? '');
                          if (parsed == null || parsed < 1 || parsed > 50) {
                            return 'Kapasitas harus 1-50';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        initialValue: _status,
                        decoration: const InputDecoration(labelText: 'Status meja'),
                        items: const [
                          DropdownMenuItem(
                            value: 'available',
                            child: Text('Tersedia'),
                          ),
                          DropdownMenuItem(
                            value: 'occupied',
                            child: Text('Terisi'),
                          ),
                          DropdownMenuItem(
                            value: 'maintenance',
                            child: Text('Maintenance'),
                          ),
                        ],
                        onChanged: _isSaving ? null : (value) => setState(() => _status = value ?? 'available'),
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
