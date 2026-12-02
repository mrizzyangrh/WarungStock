import 'item_detail_screen.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../models/item_model.dart';
import '../providers/auth_provider.dart';
import '../providers/item_provider.dart';
import '../services/native_service.dart';
import 'products/product_list_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  int? _batteryLevel;
  int _selectedNavIndex = 0;

  final TextEditingController _ringkasanSearchController =
      TextEditingController();
  final TextEditingController _inventarisSearchController =
      TextEditingController();
  final TextEditingController _katalogSearchController =
      TextEditingController();

  String _ringkasanQuery = '';
  String _inventarisQuery = '';
  String _katalogQuery = '';

  String _inventarisCategory = 'Semua';
  String _katalogCategory = 'Semua';

  Timer? _batteryTimer;
  late final AnimationController _entranceController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  static const List<String> _categoryFilters = [
    'Semua',
    'Sembako',
    'Makanan',
    'Minuman',
  ];

  static const List<String> _itemCategories = [
    'Sembako',
    'Makanan',
    'Minuman',
  ];

  static const List<String> _commonUnits = [
    'pcs',
    'kg',
    'botol',
    'bungkus',
    'liter',
    'dus',
  ];

  static const Color _inkPrimary = Color(0xFF09090B);
  static const Color _inkButton = Color(0xFF18181B);
  static const Color _inkSecondary = Color(0xFF52525B);
  static const Color _canvasBg = Color(0xFFF4F4F5);
  static const Color _borderColor = Color(0xFFE4E4E7);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadBatteryLevel();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOut,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.02),
      end: Offset.zero,
    ).animate(_fadeAnimation);
    _entranceController.forward();

    final isTestBinding = WidgetsBinding.instance.runtimeType
        .toString()
        .contains('Test');
    if (!isTestBinding) {
      _batteryTimer = Timer.periodic(
        const Duration(seconds: 5),
        (_) => _loadBatteryLevel(),
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadBatteryLevel();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _batteryTimer?.cancel();
    _entranceController.dispose();
    _ringkasanSearchController.dispose();
    _inventarisSearchController.dispose();
    _katalogSearchController.dispose();
    super.dispose();
  }

  Future<void> _loadBatteryLevel() async {
    final level = await NativeService.getBatteryLevel();
    if (mounted && level != _batteryLevel) {
      setState(() {
        _batteryLevel = level;
      });
    }
  }

  void _openItemDetail(
    BuildContext context,
    ItemModel item,
    String heroTag,
  ) {
    final itemProvider = context.read<ItemProvider>();
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 320),
        reverseTransitionDuration: const Duration(milliseconds: 260),
        pageBuilder: (_, __, ___) => ItemDetailScreen(
          initialItem: item,
          heroTag: heroTag,
          onEdit: (currentItem) => _showItemDialog(context, item: currentItem),
          onAdjustStock: (currentItem, delta) =>
              _adjustStock(context, itemProvider, currentItem, delta),
        ),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            ),
            child: child,
          );
        },
      ),
    );
  }

  Future<void> _adjustStock(
    BuildContext context,
    ItemProvider itemProvider,
    ItemModel item,
    int delta,
  ) async {
    final newStock = item.stock + delta;
    if (newStock < 0) return;

    final success = await itemProvider.updateItem(
      itemId: item.id,
      name: item.name,
      stock: newStock,
      price: item.price,
      category: item.category,
      unit: item.unit,
      lowStockThreshold: item.lowStockThreshold,
      photoBase64: item.photoBase64,
    );

    if (success && newStock <= item.lowStockThreshold) {
      await NativeService.vibrate();
    }
  }

  String _formatCurrency(double amount) {
    final intValue = amount.round();
    final digits = intValue.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      final reverseIndex = digits.length - i;
      if (i > 0 && reverseIndex % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  Future<String?> _pickItemPhoto(BuildContext context) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: _borderColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Text(
                'Pilih Sumber Foto Barang',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: _inkPrimary,
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: _inkPrimary,
                ),
                title: const Text('Pilih dari Galeri'),
                onTap: () => Navigator.pop(sheetCtx, ImageSource.gallery),
              ),
              ListTile(
                leading: const Icon(
                  Icons.camera_alt_outlined,
                  color: _inkPrimary,
                ),
                title: const Text('Ambil Foto dari Kamera'),
                onTap: () => Navigator.pop(sheetCtx, ImageSource.camera),
              ),
            ],
          ),
        ),
      ),
    );

    if (source == null) return null;

    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: source,
        maxWidth: 360,
        maxHeight: 360,
        imageQuality: 70,
      );
      if (pickedFile == null) return null;
      final bytes = await pickedFile.readAsBytes();
      return base64Encode(bytes);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tidak dapat mengakses gambar pada perangkat ini.'),
            backgroundColor: _inkButton,
          ),
        );
      }
      return null;
    }
  }

  void _showItemDialog(BuildContext context, {ItemModel? item}) {
    final isEditing = item != null;
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: item?.name ?? '');
    final unitController = TextEditingController(text: item?.unit ?? 'pcs');
    final stockController = TextEditingController(
      text: item != null ? item.stock.toString() : '',
    );
    final thresholdController = TextEditingController(
      text: item != null ? item.lowStockThreshold.toString() : '5',
    );
    final priceController = TextEditingController(
      text: item != null ? item.price.toStringAsFixed(0) : '',
    );

    String selectedCategory = _itemCategories.contains(item?.category)
        ? item!.category
        : 'Sembako';
    String? currentPhotoBase64 = item?.photoBase64;
    bool clearExistingPhoto = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return Consumer<ItemProvider>(
              builder: (context, itemProvider, _) {
                final isLoading = itemProvider.isActionLoading;
                Uint8List? previewBytes;
                if (currentPhotoBase64 != null &&
                    currentPhotoBase64!.isNotEmpty) {
                  try {
                    previewBytes = base64Decode(currentPhotoBase64!);
                  } catch (_) {
                    previewBytes = null;
                  }
                }

                return AlertDialog(
                  backgroundColor: Colors.white,
                  surfaceTintColor: Colors.transparent,
                  insetPadding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 24,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                    side: const BorderSide(color: _borderColor),
                  ),
                  titlePadding: const EdgeInsets.fromLTRB(20, 14, 12, 0),
                  contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  title: Column(
                    children: [
                      Align(
                        alignment: Alignment.topRight,
                        child: IconButton(
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 21,
                            color: _inkSecondary,
                          ),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 32,
                            minHeight: 32,
                          ),
                          onPressed: isLoading
                              ? null
                              : () {
                                  itemProvider.clearError();
                                  Navigator.pop(ctx);
                                },
                        ),
                      ),
                      Text(
                        isEditing ? 'Edit Barang' : 'Tambah Barang Baru',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 20,
                          color: _inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Masukkan detail barang agar stok warung tetap tercatat.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                          color: _inkSecondary,
                        ),
                      ),
                    ],
                  ),
                  content: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Form(
                      key: formKey,
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (itemProvider.errorMessage != null) ...[
                              Container(
                                padding: const EdgeInsets.all(10),
                                margin: const EdgeInsets.only(bottom: 12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF2F2),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: const Color(0xFFFECACA),
                                  ),
                                ),
                                child: Text(
                                  itemProvider.errorMessage!,
                                  style: const TextStyle(
                                    color: Color(0xFF991B1B),
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            ],

                            // Foto Barang (Opsional)
                            const Text(
                              'Foto barang (opsional)',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: _inkPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            InkWell(
                              key: const Key('item_photo_picker_button'),
                              borderRadius: BorderRadius.circular(12),
                              onTap: isLoading
                                  ? null
                                  : () async {
                                      final encoded = await _pickItemPhoto(
                                        context,
                                      );
                                      if (encoded != null) {
                                        setDialogState(() {
                                          currentPhotoBase64 = encoded;
                                          clearExistingPhoto = false;
                                        });
                                      }
                                    },
                              child: CustomPaint(
                                painter: _DashedBorderPainter(
                                  color: const Color(0xFFD4D4D8),
                                  radius: 12,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 14,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _canvasBg.withValues(alpha: 0.45),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: previewBytes != null
                                      ? Row(
                                          children: [
                                            ClipOval(
                                              child: Image.memory(
                                                previewBytes,
                                                width: 46,
                                                height: 46,
                                                fit: BoxFit.cover,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            const Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    'Foto barang dipilih',
                                                    style: TextStyle(
                                                      fontSize: 13.5,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: _inkPrimary,
                                                    ),
                                                  ),
                                                  Text(
                                                    'Ketuk untuk mengganti foto',
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color: _inkSecondary,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            IconButton(
                                              icon: const Icon(
                                                Icons.delete_outline_rounded,
                                                size: 20,
                                                color: Color(0xFFDC2626),
                                              ),
                                              tooltip: 'Hapus foto',
                                              onPressed: () {
                                                setDialogState(() {
                                                  currentPhotoBase64 = null;
                                                  clearExistingPhoto = true;
                                                });
                                              },
                                            ),
                                          ],
                                        )
                                      : const Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              Icons.image_outlined,
                                              size: 20,
                                              color: _inkSecondary,
                                            ),
                                            SizedBox(width: 8),
                                            Text(
                                              'Tambah foto barang',
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                                color: _inkSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Nama Barang
                            const Text(
                              'Nama barang',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: _inkPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextFormField(
                              key: const Key('item_name_field'),
                              controller: nameController,
                              enabled: !isLoading,
                              decoration: _fieldDecoration(
                                hintText: 'Contoh: Minyak goreng',
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Nama barang tidak boleh kosong';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),

                            // Kategori & Satuan (2 Kolom)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Kategori',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: _inkPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      DropdownButtonFormField<String>(
                                        key: const Key('item_category_field'),
                                        initialValue: selectedCategory,
                                        isExpanded: true,
                                        decoration: _fieldDecoration(),
                                        items: _itemCategories
                                            .map(
                                              (cat) => DropdownMenuItem(
                                                value: cat,
                                                child: Text(
                                                  cat,
                                                  style: const TextStyle(
                                                    fontSize: 14,
                                                  ),
                                                ),
                                              ),
                                            )
                                            .toList(),
                                        onChanged: isLoading
                                            ? null
                                            : (val) {
                                                if (val != null) {
                                                  setDialogState(() {
                                                    selectedCategory = val;
                                                  });
                                                }
                                              },
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Satuan',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: _inkPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      TextFormField(
                                        key: const Key('item_unit_field'),
                                        controller: unitController,
                                        enabled: !isLoading,
                                        decoration: _fieldDecoration(
                                          hintText: 'pcs',
                                          suffixIcon: PopupMenuButton<String>(
                                            icon: const Icon(
                                              Icons.unfold_more_rounded,
                                              size: 18,
                                              color: _inkSecondary,
                                            ),
                                            onSelected: (unitVal) {
                                              unitController.text = unitVal;
                                            },
                                            itemBuilder: (_) => _commonUnits
                                                .map(
                                                  (u) => PopupMenuItem(
                                                    value: u,
                                                    child: Text(u),
                                                  ),
                                                )
                                                .toList(),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),

                            // Jumlah Stok & Batas Stok Rendah (2 Kolom)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Jumlah stok',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: _inkPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      TextFormField(
                                        key: const Key('item_stock_field'),
                                        controller: stockController,
                                        enabled: !isLoading,
                                        keyboardType: TextInputType.number,
                                        decoration: _fieldDecoration(
                                          hintText: '0',
                                        ),
                                        validator: (value) {
                                          if (value == null ||
                                              value.trim().isEmpty) {
                                            return 'Stok tidak boleh kosong';
                                          }
                                          final stock = int.tryParse(
                                            value.trim(),
                                          );
                                          if (stock == null || stock < 0) {
                                            return 'Min. 0';
                                          }
                                          return null;
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Batas stok rendah',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: _inkPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      TextFormField(
                                        key: const Key('item_threshold_field'),
                                        controller: thresholdController,
                                        enabled: !isLoading,
                                        keyboardType: TextInputType.number,
                                        decoration: _fieldDecoration(
                                          hintText: '5',
                                        ),
                                        validator: (value) {
                                          if (value == null ||
                                              value.trim().isEmpty) {
                                            return 'Wajib diisi';
                                          }
                                          final val = int.tryParse(
                                            value.trim(),
                                          );
                                          if (val == null || val < 0) {
                                            return 'Min. 0';
                                          }
                                          return null;
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),

                            // Harga Jual
                            const Text(
                              'Harga jual',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: _inkPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextFormField(
                              key: const Key('item_price_field'),
                              controller: priceController,
                              enabled: !isLoading,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: _fieldDecoration(hintText: '0'),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Harga tidak boleh kosong';
                                }
                                final price = double.tryParse(
                                  value.trim().replaceAll(',', '.'),
                                );
                                if (price == null || price <= 0) {
                                  return 'Harga harus lebih besar dari 0';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 20),

                            // Tombol Simpan Barang
                            SizedBox(
                              height: 48,
                              child: FilledButton(
                                key: const Key('item_save_button'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: _inkButton,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: isLoading
                                    ? null
                                    : () async {
                                        if (!formKey.currentState!.validate()) {
                                          return;
                                        }

                                        final name = nameController.text.trim();
                                        final unit =
                                            unitController.text.trim().isEmpty
                                            ? 'unit'
                                            : unitController.text.trim();
                                        final stock = int.parse(
                                          stockController.text.trim(),
                                        );
                                        final threshold =
                                            int.tryParse(
                                              thresholdController.text.trim(),
                                            ) ??
                                            5;
                                        final price = double.parse(
                                          priceController.text
                                              .trim()
                                              .replaceAll(',', '.'),
                                        );

                                        bool success;
                                        if (isEditing) {
                                          success = await itemProvider
                                              .updateItem(
                                                itemId: item.id,
                                                name: name,
                                                stock: stock,
                                                price: price,
                                                category: selectedCategory,
                                                unit: unit,
                                                lowStockThreshold: threshold,
                                                photoBase64:
                                                    currentPhotoBase64,
                                                clearPhoto: clearExistingPhoto,
                                              );
                                        } else {
                                          success = await itemProvider.addItem(
                                            name: name,
                                            stock: stock,
                                            price: price,
                                            category: selectedCategory,
                                            unit: unit,
                                            lowStockThreshold: threshold,
                                            photoBase64: currentPhotoBase64,
                                          );
                                        }

                                        if (success && stock <= threshold) {
                                          await NativeService.vibrate();
                                        }

                                        if (success && ctx.mounted) {
                                          Navigator.pop(ctx);
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                isEditing
                                                    ? 'Barang "$name" berhasil diperbarui!'
                                                    : 'Barang "$name" berhasil ditambahkan ke inventaris!',
                                              ),
                                              backgroundColor: _inkButton,
                                            ),
                                          );
                                        }
                                      },
                                child: isLoading
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Text(
                                        isEditing
                                            ? 'Simpan perubahan'
                                            : 'Simpan barang',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  InputDecoration _fieldDecoration({String? hintText, Widget? suffixIcon}) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(color: Color(0xFFA1A1AA), fontSize: 14),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _inkPrimary, width: 1.6),
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context, ItemModel item) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: _borderColor),
          ),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Color(0xFFDC2626)),
              SizedBox(width: 8),
              Text(
                'Hapus Barang',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: _inkPrimary,
                ),
              ),
            ],
          ),
          content: Text(
            'Apakah Anda yakin ingin menghapus "${item.name}" dari inventaris warung?',
            style: const TextStyle(color: _inkSecondary),
          ),
          actions: [
            TextButton(
              style: TextButton.styleFrom(foregroundColor: _inkSecondary),
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton(
              key: const Key('item_confirm_delete_button'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () async {
                Navigator.pop(ctx);
                final itemProvider = context.read<ItemProvider>();
                final success = await itemProvider.deleteItem(item.id);
                if (success && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Barang "${item.name}" berhasil dihapus!'),
                      backgroundColor: _inkButton,
                    ),
                  );
                }
              },
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _handleLogout(
    BuildContext context,
    AuthProvider authProvider,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: _borderColor),
        ),
        title: const Text(
          'Konfirmasi Keluar',
          style: TextStyle(fontWeight: FontWeight.w800, color: _inkPrimary),
        ),
        content: const Text(
          'Apakah Anda yakin ingin keluar dari akun WarungStock?',
          style: TextStyle(color: _inkSecondary),
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(foregroundColor: _inkSecondary),
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _inkButton,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      await context.read<AuthProvider>().logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final itemProvider = context.watch<ItemProvider>();
    final userEmail = authProvider.user?.email ?? 'Pengguna';
    final avatarInitial = userEmail.trim().isNotEmpty
        ? userEmail.trim()[0].toUpperCase()
        : 'W';

    return Scaffold(
      backgroundColor: _canvasBg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 16,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: _borderColor),
        ),
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: _inkButton,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.storefront_rounded,
                size: 20,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 10),
            const Flexible(
              child: Text(
                'WarungStock',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 19,
                  letterSpacing: -0.3,
                  color: _inkPrimary,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('appbar_catalog_button'),
            icon: const Icon(
              Icons.shopping_bag_outlined,
              size: 21,
              color: _inkPrimary,
            ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            tooltip: 'Katalog Bahan Sembako',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProductListScreen()),
              );
            },
          ),
          const SizedBox(width: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: _canvasBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _borderColor),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 11,
                  backgroundColor: _inkButton,
                  child: Text(
                    avatarInitial,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 78),
                  child: Text(
                    userEmail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: _inkPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            key: const Key('home_logout_button'),
            icon: const Icon(
              Icons.logout_rounded,
              size: 20,
              color: _inkPrimary,
            ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            tooltip: 'Keluar',
            onPressed: authProvider.isLoading
                ? null
                : () => _handleLogout(context, authProvider),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: SlideTransition(
          position: _slideAnimation,
          child: IndexedStack(
            index: _selectedNavIndex,
            children: [
              _buildRingkasanTab(context, itemProvider),
              _buildInventarisTab(context, itemProvider),
              _buildKatalogHargaTab(context, itemProvider),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: _borderColor, width: 1)),
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedNavIndex,
          onTap: (index) {
            setState(() {
              _selectedNavIndex = index;
            });
          },
          backgroundColor: Colors.white,
          elevation: 0,
          type: BottomNavigationBarType.fixed,
          selectedItemColor: _inkPrimary,
          unselectedItemColor: const Color(0xFF71717A),
          selectedLabelStyle: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
          unselectedLabelStyle: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.grid_view_outlined),
              activeIcon: Icon(Icons.grid_view_rounded),
              label: 'Ringkasan',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.inventory_2_outlined),
              activeIcon: Icon(Icons.inventory_2_rounded),
              label: 'Inventaris',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.menu_book_outlined),
              activeIcon: Icon(Icons.menu_book_rounded),
              label: 'Katalog harga',
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // TAB 1: RINGKASAN
  // =========================================================================
  Widget _buildRingkasanTab(BuildContext context, ItemProvider itemProvider) {
    final totalTypes = itemProvider.items.length;
    final totalUnits = itemProvider.items.fold<int>(
      0,
      (sum, item) => sum + item.stock,
    );
    final lowStockItems = itemProvider.items
        .where((item) => item.stock <= item.lowStockThreshold)
        .toList();
    final lowStockCount = lowStockItems.length;
    final totalInventoryValue = itemProvider.items.fold<double>(
      0,
      (sum, item) => sum + (item.stock * item.price),
    );

    final query = _ringkasanQuery.trim().toLowerCase();
    final filteredItems = query.isEmpty
        ? itemProvider.items
        : itemProvider.items
              .where(
                (item) =>
                    item.name.toLowerCase().contains(query) ||
                    item.category.toLowerCase().contains(query),
              )
              .toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. UNIFIED HERO CARD (Sapaan + Statistik 2x2 + Baterai Real-Time)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _borderColor),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Warung Sejahtera',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w500,
                                  color: _inkSecondary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Selamat datang kembali',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.4,
                                  color: _inkPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Ini ringkasan stok warung Anda hari ini.',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: _inkSecondary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Container(
                                    width: 7,
                                    height: 7,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF16A34A),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Flexible(
                                    child: Text(
                                      'Inventaris Warung Aktif',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF3F3F46),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          key: const Key('refresh_items_button'),
                          icon: const Icon(
                            Icons.refresh_rounded,
                            size: 20,
                            color: _inkPrimary,
                          ),
                          tooltip: 'Segarkan',
                          onPressed: () {
                            itemProvider.subscribeToItems();
                            _loadBatteryLevel();
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Grid Statistik 2x2
                    Row(
                      children: [
                        Expanded(
                          child: _buildStatCard(
                            label: 'Jenis barang',
                            value: '$totalTypes',
                            icon: Icons.inventory_2_outlined,
                            iconColor: _inkPrimary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildStatCard(
                            label: 'Total stok',
                            value: '$totalUnits unit',
                            icon: Icons.widgets_outlined,
                            iconColor: _inkPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _buildStatCard(
                            label: 'Stok menipis',
                            value: '$lowStockCount',
                            icon: Icons.warning_amber_rounded,
                            iconColor: const Color(0xFFD97706),
                            valueColor: lowStockCount > 0
                                ? const Color(0xFFDC2626)
                                : _inkPrimary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildStatCard(
                            label: 'Nilai persediaan',
                            value: 'Rp${_formatCurrency(totalInventoryValue)}',
                            icon: Icons.account_balance_wallet_outlined,
                            iconColor: _inkPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Badge Baterai Real-Time (Simulator & HP Fisik)
                    Tooltip(
                      message:
                          'Status Baterai Perangkat Real-Time (Ketuk untuk perbarui)',
                      child: InkWell(
                        key: const Key('native_battery_badge'),
                        borderRadius: BorderRadius.circular(10),
                        onTap: () async {
                          await _loadBatteryLevel();
                          await NativeService.vibrate();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: _canvasBg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: _borderColor),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _batteryLevel != null
                                    ? Icons.battery_charging_full_rounded
                                    : Icons.battery_std_rounded,
                                size: 16,
                                color: _inkPrimary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _batteryLevel != null
                                    ? 'Baterai: $_batteryLevel%'
                                    : 'Baterai: Mode Simulator',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: _inkPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 2. CARD KATALOG BAHAN SEMBAKO (DummyJSON REST API Groceries)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _borderColor),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: _canvasBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: _borderColor),
                          ),
                          child: const Icon(
                            Icons.storefront_outlined,
                            size: 20,
                            color: _inkPrimary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Katalog Bahan Sembako',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: _inkPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Telusuri referensi harga dan stok produk kategori groceries langsung dari DummyJSON REST API.',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: _inkSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton.icon(
                      key: const Key('home_catalog_button'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _inkButton,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        minimumSize: const Size.fromHeight(46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                      label: const Text(
                        'Buka Katalog Produk',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                        ),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ProductListScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 3. TOMBOL TAMBAH BARANG
              Align(
                alignment: Alignment.centerLeft,
                child: ElevatedButton.icon(
                  key: const Key('add_item_fab'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _inkButton,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 13,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: const Text(
                    'Tambah barang',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                  onPressed: () => _showItemDialog(context),
                ),
              ),
              const SizedBox(height: 14),

              // 4. KOLOM PENCARIAN BARANG
              _buildSearchField(
                controller: _ringkasanSearchController,
                query: _ringkasanQuery,
                onChanged: (value) => setState(() => _ringkasanQuery = value),
              ),
              const SizedBox(height: 22),

              // 5. DAFTAR BARANG & PERLU DITAMBAH
              _buildStockListSection(
                context,
                itemProvider: itemProvider,
                filteredItems: filteredItems,
                lowStockItems: lowStockItems,
                showSeeAll: true,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================================
  // TAB 2: INVENTARIS
  // =========================================================================
  Widget _buildInventarisTab(BuildContext context, ItemProvider itemProvider) {
    final query = _inventarisQuery.trim().toLowerCase();
    final filteredItems = itemProvider.items.where((item) {
      final matchesCategory =
          _inventarisCategory == 'Semua' ||
          item.category.toLowerCase() == _inventarisCategory.toLowerCase();
      final matchesQuery =
          query.isEmpty ||
          item.name.toLowerCase().contains(query) ||
          item.category.toLowerCase().contains(query);
      return matchesCategory && matchesQuery;
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Warung Sejahtera',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: _inkSecondary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Inventaris',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: _inkPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Atur jumlah dan harga barang dengan cepat.',
                style: TextStyle(fontSize: 13.5, color: _inkSecondary),
              ),
              const SizedBox(height: 16),

              Align(
                alignment: Alignment.centerLeft,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _inkButton,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 13,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: const Text(
                    'Tambah barang',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                  onPressed: () => _showItemDialog(context),
                ),
              ),
              const SizedBox(height: 14),

              _buildSearchField(
                controller: _inventarisSearchController,
                query: _inventarisQuery,
                onChanged: (value) => setState(() => _inventarisQuery = value),
              ),
              const SizedBox(height: 12),

              _buildCategoryFilterRow(
                selectedCategory: _inventarisCategory,
                onSelected: (cat) => setState(() => _inventarisCategory = cat),
              ),
              const SizedBox(height: 16),

              _buildStockListSection(
                context,
                itemProvider: itemProvider,
                filteredItems: filteredItems,
                lowStockItems: const [],
                showSeeAll: false,
                showSectionTitle: false,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================================
  // TAB 3: KATALOG HARGA
  // =========================================================================
  Widget _buildKatalogHargaTab(
    BuildContext context,
    ItemProvider itemProvider,
  ) {
    final query = _katalogQuery.trim().toLowerCase();
    final filteredItems = itemProvider.items.where((item) {
      final matchesCategory =
          _katalogCategory == 'Semua' ||
          item.category.toLowerCase() == _katalogCategory.toLowerCase();
      final matchesQuery =
          query.isEmpty ||
          item.name.toLowerCase().contains(query) ||
          item.category.toLowerCase().contains(query);
      return matchesCategory && matchesQuery;
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Warung Sejahtera',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: _inkSecondary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Katalog harga',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: _inkPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Lihat barang dan harga yang tersimpan di warung Anda.',
                style: TextStyle(fontSize: 13.5, color: _inkSecondary),
              ),
              const SizedBox(height: 16),

              Align(
                alignment: Alignment.centerLeft,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _inkButton,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 13,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: const Text(
                    'Tambah barang',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                  onPressed: () => _showItemDialog(context),
                ),
              ),
              const SizedBox(height: 14),

              _buildSearchField(
                controller: _katalogSearchController,
                query: _katalogQuery,
                onChanged: (value) => setState(() => _katalogQuery = value),
              ),
              const SizedBox(height: 12),

              _buildCategoryFilterRow(
                selectedCategory: _katalogCategory,
                onSelected: (cat) => setState(() => _katalogCategory = cat),
              ),
              const SizedBox(height: 16),

              if (itemProvider.isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(
                    child: CircularProgressIndicator(color: _inkPrimary),
                  ),
                )
              else if (itemProvider.isEmpty || itemProvider.items.isEmpty)
                _buildEmptyInventoryCard(context)
              else if (filteredItems.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _borderColor),
                  ),
                  child: const Text(
                    'Tidak ada barang yang cocok dengan kategori/pencarian ini.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _inkSecondary, fontSize: 14),
                  ),
                )
              else
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: _borderColor),
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: filteredItems.length,
                    separatorBuilder: (_, __) => const Divider(
                      height: 1,
                      thickness: 1,
                      color: _borderColor,
                    ),
                    itemBuilder: (context, index) {
                      final item = filteredItems[index];
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            _buildItemPhotoAvatar(item, size: 46),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.name,
                                    style: const TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w700,
                                      color: _inkPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${item.category} · Stok ${item.stock} ${item.unit}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: _inkSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    'Rp${_formatCurrency(item.price)}',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: _inkPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.add_rounded,
                                    size: 20,
                                    color: _inkPrimary,
                                  ),
                                  constraints: const BoxConstraints(
                                    minWidth: 34,
                                    minHeight: 34,
                                  ),
                                  padding: EdgeInsets.zero,
                                  tooltip: 'Tambah 1 ${item.unit}',
                                  onPressed: () => _adjustStock(
                                    context,
                                    itemProvider,
                                    item,
                                    1,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 18,
                                    color: _inkSecondary,
                                  ),
                                  constraints: const BoxConstraints(
                                    minWidth: 34,
                                    minHeight: 34,
                                  ),
                                  padding: EdgeInsets.zero,
                                  tooltip: 'Edit Harga & Detail',
                                  onPressed: () =>
                                      _showItemDialog(context, item: item),
                                ),
                              ],
                            ),
                          ],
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

  // =========================================================================
  // REUSABLE UI WIDGETS
  // =========================================================================
  Widget _buildSearchField({
    required TextEditingController controller,
    required String query,
    required ValueChanged<String> onChanged,
  }) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      style: const TextStyle(fontSize: 14.5, color: _inkPrimary),
      decoration: InputDecoration(
        hintText: 'Cari barang...',
        hintStyle: const TextStyle(color: Color(0xFF71717A), fontSize: 14.5),
        prefixIcon: const Icon(
          Icons.search_rounded,
          size: 21,
          color: Color(0xFF71717A),
        ),
        suffixIcon: query.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.close_rounded, size: 18),
                color: _inkSecondary,
                onPressed: () {
                  controller.clear();
                  onChanged('');
                },
              )
            : null,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _inkPrimary, width: 1.5),
        ),
      ),
    );
  }

  Widget _buildCategoryFilterRow({
    required String selectedCategory,
    required ValueChanged<String> onSelected,
  }) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _categoryFilters.map((cat) {
          final isSelected = selectedCategory == cat;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => onSelected(cat),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? _inkButton : Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isSelected ? _inkButton : _borderColor,
                  ),
                ),
                child: Text(
                  cat,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? Colors.white : _inkSecondary,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildItemPhotoAvatar(ItemModel item, {double size = 44}) {
    Uint8List? imageBytes;
    if (item.photoBase64 != null && item.photoBase64!.isNotEmpty) {
      try {
        imageBytes = base64Decode(item.photoBase64!);
      } catch (_) {
        imageBytes = null;
      }
    }

    if (imageBytes != null) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: _borderColor),
        ),
        child: ClipOval(
          child: Image.memory(
            imageBytes,
            width: size,
            height: size,
            fit: BoxFit.cover,
          ),
        ),
      );
    }

    IconData fallbackIcon;
    switch (item.category.toLowerCase()) {
      case 'makanan':
        fallbackIcon = Icons.ramen_dining_outlined;
        break;
      case 'minuman':
        fallbackIcon = Icons.local_cafe_outlined;
        break;
      default:
        fallbackIcon = Icons.inventory_2_outlined;
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _canvasBg,
        shape: BoxShape.circle,
        border: Border.all(color: _borderColor),
      ),
      child: Icon(fallbackIcon, size: size * 0.48, color: _inkPrimary),
    );
  }

  Widget _buildStatCard({
    required String label,
    required String value,
    required IconData icon,
    required Color iconColor,
    Color valueColor = _inkPrimary,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: _inkSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Icon(icon, size: 19, color: iconColor),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyInventoryCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.inventory_2_outlined,
            size: 44,
            color: _inkSecondary,
          ),
          const SizedBox(height: 12),
          const Text(
            'Inventaris Warung Masih Kosong',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: _inkPrimary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Tambahkan barang dagangan pertama Anda untuk mulai memantau stok.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13.5, color: _inkSecondary),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            key: const Key('empty_add_item_button'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _inkButton,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text(
              'Tambah Barang Pertama',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            onPressed: () => _showItemDialog(context),
          ),
        ],
      ),
    );
  }

  Widget _buildStockListSection(
    BuildContext context, {
    required ItemProvider itemProvider,
    required List<ItemModel> filteredItems,
    required List<ItemModel> lowStockItems,
    required bool showSeeAll,
    bool showSectionTitle = true,
  }) {
    if (itemProvider.isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48.0),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: _inkPrimary),
              SizedBox(height: 14),
              Text(
                'Memuat inventaris warung...',
                style: TextStyle(color: _inkSecondary),
              ),
            ],
          ),
        ),
      );
    }

    if (itemProvider.state == ItemViewState.error) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF2F2),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFFECACA)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 44,
              color: Color(0xFFDC2626),
            ),
            const SizedBox(height: 12),
            const Text(
              'Gagal Memuat Data Inventaris',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: Color(0xFF991B1B),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              itemProvider.errorMessage ??
                  'Terjadi kesalahan pada koneksi Firestore.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF991B1B), fontSize: 13.5),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: _inkButton,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
              onPressed: () => itemProvider.subscribeToItems(),
            ),
          ],
        ),
      );
    }

    if (itemProvider.isEmpty || itemProvider.items.isEmpty) {
      return _buildEmptyInventoryCard(context);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showSectionTitle) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Daftar Barang (${filteredItems.length})',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: _inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Stok dan harga jual saat ini',
                      style: TextStyle(fontSize: 13, color: _inkSecondary),
                    ),
                  ],
                ),
              ),
              if (showSeeAll)
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: _inkPrimary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                  ),
                  onPressed: () {
                    setState(() {
                      _selectedNavIndex = 1;
                    });
                  },
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Lihat semua',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(width: 2),
                      Icon(Icons.chevron_right_rounded, size: 18),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],

        if (filteredItems.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _borderColor),
            ),
            child: const Text(
              'Tidak ada barang yang cocok dengan pencarian Anda.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _inkSecondary, fontSize: 14),
            ),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _borderColor),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filteredItems.length,
              separatorBuilder: (_, __) =>
                  const Divider(height: 1, thickness: 1, color: _borderColor),
              itemBuilder: (context, index) {
                final item = filteredItems[index];
                final isLowStock = item.stock <= item.lowStockThreshold;

                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 13,
                  ),
                  child: Row(
                    children: [
Hero(tag: 'item_hero_tab0_${item.id}', child: Material(color: Colors.transparent, child: _buildItemPhotoAvatar(item, size: 42))),
const SizedBox(width: 12),
Expanded(child: InkWell(key: Key('open_item_detail_${item.id}'), borderRadius: BorderRadius.circular(12), onTap: () => _openItemDetail(context, item, 'item_hero_tab0_${item.id}'), child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: _inkPrimary,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 5,
                              runSpacing: 2,
                              children: [
                                Text(
                                  item.category,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: _inkSecondary,
                                  ),
                                ),
                                const Text(
                                  '·',
                                  style: TextStyle(color: _inkSecondary),
                                ),
                                Text(
                                  'Stok: ${item.stock} ${item.unit}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: _inkSecondary,
                                  ),
                                ),
                                const Text(
                                  '·',
                                  style: TextStyle(color: _inkSecondary),
                                ),
                                Text(
                                  'Rp ${item.price.toStringAsFixed(0)}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF3F3F46),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),)),
const SizedBox(width: 6),
Text(
                        '${item.stock}',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: isLowStock
                              ? const Color(0xFFDC2626)
                              : _inkPrimary,
                        ),
                      ),
const SizedBox(width: 4),
IconButton(
                        key: Key('decrease_stock_${item.id}'),
                        icon: const Icon(Icons.remove_rounded, size: 18),
                        color: item.stock > 0
                            ? _inkPrimary
                            : const Color(0xFFA1A1AA),
                        constraints: const BoxConstraints(
                          minWidth: 30,
                          minHeight: 30,
                        ),
                        padding: EdgeInsets.zero,
                        tooltip: 'Kurangi Stok',
                        onPressed: item.stock > 0
                            ? () =>
                                  _adjustStock(context, itemProvider, item, -1)
                            : null,
                      ),
IconButton(
                        key: Key('increase_stock_${item.id}'),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        color: _inkPrimary,
                        constraints: const BoxConstraints(
                          minWidth: 30,
                          minHeight: 30,
                        ),
                        padding: EdgeInsets.zero,
                        tooltip: 'Tambah Stok',
                        onPressed: () =>
                            _adjustStock(context, itemProvider, item, 1),
                      ),
PopupMenuButton<String>(
                        key: Key('item_menu_${item.id}'),
                        icon: const Icon(
                          Icons.more_vert_rounded,
                          size: 18,
                          color: _inkSecondary,
                        ),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 26,
                          minHeight: 30,
                        ),
                        color: Colors.white,
                        onSelected: (action) {
                          if (action == 'edit') {
                            _showItemDialog(context, item: item);
                          } else if (action == 'delete') {
                            _showDeleteConfirmation(context, item);
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: 'edit',
                            child: Row(
                              children: [
                                Icon(Icons.edit_outlined, size: 18),
                                SizedBox(width: 8),
                                Text('Edit Barang'),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.delete_outline,
                                  size: 18,
                                  color: Color(0xFFDC2626),
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Hapus Barang',
                                  style: TextStyle(color: Color(0xFFDC2626)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
],
                  ),
                );
              },
            ),
          ),

        // Seksi Perlu Ditambah
        if (lowStockItems.isNotEmpty) ...[
          const SizedBox(height: 24),
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Perlu ditambah',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: _inkPrimary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Barang mendekati batas stok',
                      style: TextStyle(fontSize: 13, color: _inkSecondary),
                    ),
                  ],
                ),
              ),
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: _borderColor),
                ),
                child: Text(
                  '${lowStockItems.length}',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: _inkPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _borderColor),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: lowStockItems.length,
              separatorBuilder: (_, __) =>
                  const Divider(height: 1, thickness: 1, color: _borderColor),
              itemBuilder: (context, index) {
                final item = lowStockItems[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 13,
                  ),
                  child: Row(
                    children: [
                      _buildItemPhotoAvatar(item, size: 42),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: _inkPrimary,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${item.category} · Sisa ${item.stock} ${item.unit}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: _inkSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _inkPrimary,
                          side: const BorderSide(color: _borderColor),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: const Icon(Icons.add_rounded, size: 17),
                        label: Text(
                          '1 ${item.unit}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onPressed: () =>
                            _adjustStock(context, itemProvider, item, 1),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;

  const _DashedBorderPainter({required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, size.width, size.height),
          Radius.circular(radius),
        ),
      );

    const dashWidth = 6.0;
    const dashSpace = 4.0;
    for (final metric in path.computeMetrics()) {
      double distance = 0.0;
      while (distance < metric.length) {
        final next = distance + dashWidth;
        canvas.drawPath(
          metric.extractPath(
            distance,
            next > metric.length ? metric.length : next,
          ),
          paint,
        );
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}
