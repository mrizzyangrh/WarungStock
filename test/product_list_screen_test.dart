import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:warung_stock/models/product_model.dart';
import 'package:warung_stock/providers/api_provider.dart';
import 'package:warung_stock/screens/products/product_list_screen.dart';
import 'package:warung_stock/services/api_service.dart';
import 'package:warung_stock/widgets/product_card.dart';

Dio _createMockDio({
  Map<String, dynamic>? responseData,
  DioException? errorToThrow,
}) {
  final dio = Dio();
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        if (errorToThrow != null) {
          return handler.reject(errorToThrow);
        }
        return handler.resolve(
          Response(
            requestOptions: options,
            statusCode: 200,
            data: responseData ?? {'products': []},
          ),
        );
      },
    ),
  );
  return dio;
}

Widget _wrapWithProvider(
  ApiProvider provider, {
  ValueChanged<ProductModel>? onProductTap,
}) {
  return MaterialApp(
    home: ChangeNotifierProvider<ApiProvider>.value(
      value: provider,
      child: ProductListScreen(onProductTap: onProductTap),
    ),
  );
}

void main() {
  group('ProductListScreen Widget Tests', () {
    testWidgets('Menampilkan AppBar dengan judul Katalog Bahan Sembako', (
      WidgetTester tester,
    ) async {
      final dio = _createMockDio(responseData: {'products': []});
      final provider = ApiProvider(apiService: ApiService(dio: dio));

      await tester.pumpWidget(_wrapWithProvider(provider));
      await tester.pumpAndSettle();

      expect(find.text('Katalog Bahan Sembako'), findsOneWidget);
      expect(find.byKey(const Key('refresh_catalog_button')), findsOneWidget);
    });

    testWidgets('Menampilkan empty state jika API mengembalikan list kosong', (
      WidgetTester tester,
    ) async {
      final dio = _createMockDio(responseData: {'products': []});
      final provider = ApiProvider(apiService: ApiService(dio: dio));

      await tester.pumpWidget(_wrapWithProvider(provider));
      await tester.pumpAndSettle();

      expect(find.text('Katalog Bahan Sembako Kosong'), findsOneWidget);
      expect(
        find.byKey(const Key('catalog_empty_refresh_button')),
        findsOneWidget,
      );
    });

    testWidgets(
      'Menampilkan minimal 10 daftar produk langsung dari DummyJSON groceries tanpa data lokal',
      (WidgetTester tester) async {
        final mockProducts = List.generate(
          10,
          (index) => {
            'id': index + 1,
            'title': index == 0
                ? 'Beras Super 5kg'
                : (index == 1 ? 'Gula Pasir 1kg' : 'Bahan Sembako ${index + 1}'),
            'category': 'groceries',
            'price': index == 0 ? 68000.0 : (15000.0 + index * 1000),
            'discountPercentage': 5.0,
            'rating': 4.8,
            'stock': 30 + index,
            'thumbnail': '',
          },
        );

        final dio = _createMockDio(responseData: {'products': mockProducts});
        final provider = ApiProvider(apiService: ApiService(dio: dio));

        await tester.pumpWidget(_wrapWithProvider(provider));
        await tester.pumpAndSettle();

        expect(find.text('Daftar Bahan Sembako (10 barang)'), findsOneWidget);
        expect(find.text('Beras Super 5kg'), findsOneWidget);
        expect(find.text('Gula Pasir 1kg'), findsOneWidget);
        expect(find.text('\$ 68000.00'), findsAtLeastNWidgets(1));
        expect(find.byType(ProductCard), findsAtLeastNWidgets(2));
      },
    );

    testWidgets(
      'Menampilkan error card dan tombol Coba Lagi saat request gagal',
      (WidgetTester tester) async {
        final dio = _createMockDio(
          errorToThrow: DioException(
            requestOptions: RequestOptions(path: '/products/category/groceries'),
            type: DioExceptionType.connectionError,
            message: 'Koneksi internet bermasalah',
          ),
        );
        final provider = ApiProvider(apiService: ApiService(dio: dio));

        await tester.pumpWidget(_wrapWithProvider(provider));
        await tester.pumpAndSettle();

        expect(find.text('Gagal Memuat Katalog Produk'), findsOneWidget);
        expect(find.byKey(const Key('catalog_retry_button')), findsOneWidget);
      },
    );

    testWidgets('Menjalankan callback onProductTap saat kartu produk diklik', (
      WidgetTester tester,
    ) async {
      ProductModel? tappedProduct;

      final dio = _createMockDio(
        responseData: {
          'products': [
            {
              'id': 7,
              'title': 'Kopi Arabika 250g',
              'category': 'groceries',
              'price': 35000.0,
              'discountPercentage': 10.0,
              'rating': 4.7,
              'stock': 12,
              'thumbnail': '',
            },
          ],
        },
      );
      final provider = ApiProvider(apiService: ApiService(dio: dio));

      await tester.pumpWidget(
        _wrapWithProvider(
          provider,
          onProductTap: (product) {
            tappedProduct = product;
          },
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('product_card_7')));
      await tester.pump();

      expect(tappedProduct, isNotNull);
      expect(tappedProduct?.id, 7);
      expect(tappedProduct?.title, 'Kopi Arabika 250g');
    });
  });
}
