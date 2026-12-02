import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/item_model.dart';
import '../providers/item_provider.dart';
import '../services/native_service.dart';

/// Halaman Detail Barang Inventaris dengan:
/// - Hero Animation pada foto/ikon barang
/// - Implicit Animation (AnimatedContainer & AnimatedCrossFade) pada status stok
/// - Explicit Animation (AnimationController + FadeTransition + SlideTransition)
/// - Penyesuaian stok langsung (- / +) terhubung ke NativeService.vibrate()
class ItemDetailScreen extends StatefulWidget {
  final ItemModel initialItem;
  final String heroTag;
  final void Function(ItemModel currentItem)? onEdit;
  final Future<void> Function(ItemModel currentItem, int delta)? onAdjustStock;

  const ItemDetailScreen({
    super.key,
    required this.initialItem,
    required this.heroTag,
    this.onEdit,
    this.onAdjustStock,
  });

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen>
    with SingleTickerProviderStateMixin {
  static const Color _bgCanvas = Color(0xFFF6F7F6);
  static const Color _inkPrimary = Color(0xFF14171A);
  static const Color _inkSecondary = Color(0xFF5B636A);
  static const Color _borderSubtle = Color(0xFFE5E7EB);

  late final AnimationController _entryController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _entryController,
      curve: Curves.easeOutCubic,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.05),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _entryController, curve: Curves.easeOutCubic),
    );
    _entryController.forward();
  }

  @override
  void dispose() {
    _entryController.dispose();
    super.dispose();
  }

  String _formatRupiah(double value) {
    final intValue = value.round();
    final str = intValue.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      final reverseIndex = str.length - i;
      buffer.write(str[i]);
      if (reverseIndex > 1 && reverseIndex % 3 == 1) {
        buffer.write('.');
      }
    }
    return 'Rp ${buffer.toString()}';
  }

  Uint8List? _decodePhoto(String? base64Str) {
    if (base64Str == null || base64Str.isEmpty) return null;
    try {
      return base64Decode(base64Str);
    } catch (_) {
      return null;
    }
  }

  Future<void> _handleAdjustStock(
    BuildContext context,
    ItemProvider itemProvider,
    ItemModel currentItem,
    int delta,
  ) async {
    if (widget.onAdjustStock != null) {
      await widget.onAdjustStock!(currentItem, delta);
      return;
    }

    final nextStock = currentItem.stock + delta;
    if (nextStock < 0) return;

    final success = await itemProvider.updateItem(
      itemId: currentItem.id,
      name: currentItem.name,
      stock: nextStock,
      price: currentItem.price,
      category: currentItem.category,
      unit: currentItem.unit,
      lowStockThreshold: currentItem.lowStockThreshold,
    );

    if (!success) {
      if (context.mounted && itemProvider.errorMessage != null) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(itemProvider.errorMessage!),
              backgroundColor: const Color(0xFFDC2626),
            ),
          );
      }
      return;
    }

    if (nextStock <= currentItem.lowStockThreshold) {
      await NativeService.vibrate();
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    ItemProvider itemProvider,
    ItemModel currentItem,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Hapus Barang?',
          style: TextStyle(fontWeight: FontWeight.w700, color: _inkPrimary),
        ),
        content: Text(
          'Barang "${currentItem.name}" akan dihapus permanen dari inventaris.',
          style: const TextStyle(color: _inkSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal', style: TextStyle(color: _inkSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      final success = await itemProvider.deleteItem(currentItem.id);
      if (success && context.mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final itemProvider = context.watch<ItemProvider>();
    final currentItem = itemProvider.items.firstWhere(
      (it) => it.id == widget.initialItem.id,
      orElse: () => widget.initialItem,
    );

    final isLowStock = currentItem.stock <= currentItem.lowStockThreshold;
    final totalAssetValue = currentItem.stock * currentItem.price;
    final photoBytes = _decodePhoto(currentItem.photoBase64);

    return Scaffold(
      backgroundColor: _bgCanvas,
      appBar: AppBar(
        backgroundColor: _bgCanvas,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          key: const Key('detail_back_button'),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          color: _inkPrimary,
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Detail Barang',
          style: TextStyle(
            color: _inkPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          if (widget.onEdit != null)
            IconButton(
              key: const Key('detail_edit_button'),
              icon: const Icon(Icons.edit_outlined, size: 21),
              color: _inkPrimary,
              tooltip: 'Edit Barang',
              onPressed: () => widget.onEdit!(currentItem),
            ),
          IconButton(
            key: const Key('detail_delete_button'),
            icon: const Icon(Icons.delete_outline_rounded, size: 21),
            color: const Color(0xFFDC2626),
            tooltip: 'Hapus Barang',
            onPressed: () => _confirmDelete(context, itemProvider, currentItem),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. HERO ANIMATION: Foto / Ikon Barang Melayang dari Daftar ke Kartu Besar
              Hero(
                tag: widget.heroTag,
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    height: 220,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: _borderSubtle),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0A000000),
                          blurRadius: 16,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: photoBytes != null
                        ? Image.memory(
                            photoBytes,
                            fit: BoxFit.cover,
                            width: double.infinity,
                          )
                        : Center(
                            child: Container(
                              width: 84,
                              height: 84,
                              decoration: const BoxDecoration(
                                color: Color(0xFFF1F3F5),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.inventory_2_outlined,
                                size: 40,
                                color: _inkPrimary,
                              ),
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // 2. EXPLICIT ANIMATION: FadeTransition + SlideTransition pada Kartu Detail
              FadeTransition(
                opacity: _fadeAnimation,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: _borderSubtle),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F3F5),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                currentItem.category.toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.6,
                                  color: _inkSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              currentItem.name,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: _inkPrimary,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 14),
                            const Divider(height: 1, color: _borderSubtle),
                            const SizedBox(height: 14),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Harga Satuan',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: _inkSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${_formatRupiah(currentItem.price)} / ${currentItem.unit}',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: _inkPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    const Text(
                                      'Total Nilai Stok',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: _inkSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _formatRupiah(totalAssetValue),
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: _inkPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // 3. IMPLICIT ANIMATION: AnimatedContainer & AnimatedCrossFade Status Stok
                      AnimatedContainer(
                        key: const Key('detail_stock_status_card'),
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeInOut,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: isLowStock
                              ? const Color(0xFFFEF2F2)
                              : const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isLowStock
                                ? const Color(0xFFFCA5A5)
                                : const Color(0xFF6EE7B7),
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AnimatedCrossFade(
                              duration: const Duration(milliseconds: 300),
                              crossFadeState: isLowStock
                                  ? CrossFadeState.showSecond
                                  : CrossFadeState.showFirst,
                              firstChild: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFD1FAE5),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.check_circle_outline_rounded,
                                      color: Color(0xFF047857),
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Stok Aman',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF065F46),
                                          ),
                                        ),
                                        Text(
                                          'Di atas batas minimum (${currentItem.lowStockThreshold} ${currentItem.unit})',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Color(0xFF047857),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              secondChild: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFFEE2E2),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.warning_amber_rounded,
                                      color: Color(0xFFB91C1C),
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Stok Menipis',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF991B1B),
                                          ),
                                        ),
                                        Text(
                                          'Segera restock (batas minimum ${currentItem.lowStockThreshold} ${currentItem.unit})',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Color(0xFFB91C1C),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Jumlah Stok Saat Ini',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: _inkSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${currentItem.stock} ${currentItem.unit}',
                                        key: const Key('detail_stock_value'),
                                        style: TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.w800,
                                          color: isLowStock
                                              ? const Color(0xFFDC2626)
                                              : _inkPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    children: [
                                      _CircleActionButton(
                                        key: const Key('detail_decrease_stock'),
                                        icon: Icons.remove_rounded,
                                        onTap: currentItem.stock > 0
                                            ? () => _handleAdjustStock(
                                                  context,
                                                  itemProvider,
                                                  currentItem,
                                                  -1,
                                                )
                                            : null,
                                      ),
                                      const SizedBox(width: 12),
                                      _CircleActionButton(
                                        key: const Key('detail_increase_stock'),
                                        icon: Icons.add_rounded,
                                        isPrimary: true,
                                        onTap: () => _handleAdjustStock(
                                          context,
                                          itemProvider,
                                          currentItem,
                                          1,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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

class _CircleActionButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final bool isPrimary;

  const _CircleActionButton({
    super.key,
    required this.icon,
    this.onTap,
    this.isPrimary = false,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: !enabled
              ? const Color(0xFFF3F4F6)
              : isPrimary
                  ? const Color(0xFF14171A)
                  : const Color(0xFFF1F3F5),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          icon,
          size: 20,
          color: !enabled
              ? const Color(0xFF9CA3AF)
              : isPrimary
                  ? Colors.white
                  : const Color(0xFF14171A),
        ),
      ),
    );
  }
}
