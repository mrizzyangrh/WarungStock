import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:warung_stock/models/item_model.dart';
import 'package:warung_stock/providers/item_provider.dart';
import 'package:warung_stock/screens/item_detail_screen.dart';
import 'package:warung_stock/services/firestore_service.dart';

class _FakeFirestoreService implements FirestoreService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestItemProvider extends ItemProvider {
  final List<ItemModel> _mockItems;

  _TestItemProvider(List<ItemModel> initial)
      : _mockItems = List.of(initial),
        super(firestoreService: _FakeFirestoreService());

  @override
  List<ItemModel> get items => List.unmodifiable(_mockItems);

  @override
  ItemViewState get state =>
      _mockItems.isEmpty ? ItemViewState.empty : ItemViewState.loaded;

  @override
  Future<bool> updateItem({
    required String itemId,
    required String name,
    required int stock,
    required double price,
    String? category,
    String? unit,
    int? lowStockThreshold,
    String? photoBase64,
    bool clearPhoto = false,
  }) async {
    final idx = _mockItems.indexWhere((e) => e.id == itemId);
    if (idx == -1) return false;
    _mockItems[idx] = _mockItems[idx].copyWith(
      name: name,
      stock: stock,
      price: price,
      category: category,
      unit: unit,
      lowStockThreshold: lowStockThreshold,
    );
    notifyListeners();
    return true;
  }
}

void main() {
  testWidgets(
    'ItemDetailScreen menampilkan Hero, AnimatedContainer & AnimatedCrossFade saat stok berubah',
    (WidgetTester tester) async {
      const sampleItem = ItemModel(
        id: 'item_teh_botol',
        name: 'Teh Botol Sosro',
        stock: 6,
        price: 8000,
        category: 'Minuman',
        unit: 'pcs',
        lowStockThreshold: 5,
      );

      final provider = _TestItemProvider([sampleItem]);

      await tester.pumpWidget(
        ChangeNotifierProvider<ItemProvider>.value(
          value: provider,
          child: const MaterialApp(
            home: ItemDetailScreen(
              initialItem: sampleItem,
              heroTag: 'item_hero_test_teh_botol',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Hero), findsOneWidget);
      expect(find.byType(AnimatedContainer), findsOneWidget);
      expect(find.byType(AnimatedCrossFade), findsOneWidget);
      expect(find.text('Teh Botol Sosro'), findsOneWidget);
      expect(find.text('6 pcs'), findsOneWidget);

      final crossFadeBefore = tester.widget<AnimatedCrossFade>(
        find.byType(AnimatedCrossFade),
      );
      expect(crossFadeBefore.crossFadeState, CrossFadeState.showFirst);

      // Kurangi stok dari 6 menjadi 5 (<= batas stok rendah 5)
      final minusBtn = find.byKey(const Key('detail_decrease_stock'));
      await tester.ensureVisible(minusBtn);
      await tester.tap(minusBtn);
      await tester.pumpAndSettle();

      expect(find.text('5 pcs'), findsOneWidget);
      final crossFadeLow = tester.widget<AnimatedCrossFade>(
        find.byType(AnimatedCrossFade),
      );
      expect(crossFadeLow.crossFadeState, CrossFadeState.showSecond);

      // Tambah stok kembali menjadi 6 (> batas stok rendah 5)
      final plusBtn = find.byKey(const Key('detail_increase_stock'));
      await tester.tap(plusBtn);
      await tester.pumpAndSettle();

      expect(find.text('6 pcs'), findsOneWidget);
      final crossFadeSafe = tester.widget<AnimatedCrossFade>(
        find.byType(AnimatedCrossFade),
      );
      expect(crossFadeSafe.crossFadeState, CrossFadeState.showFirst);
    },
  );
}
