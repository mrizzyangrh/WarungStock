import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:warung_stock/providers/api_provider.dart';
import 'package:warung_stock/services/api_service.dart';

void main() {
  group('ApiService & ApiProvider DummyJSON Groceries Tests', () {
    test(
      'getProducts mengambil kategori groceries dari DummyJSON tanpa data lokal dan mendukung >= 10 produk',
      () async {
        final mockGroceries = List.generate(
          12,
          (i) => {
            'id': i + 1,
            'title': i == 0 ? 'Rice' : 'Grocery Item ${i + 1}',
            'category': 'groceries',
            'price': 10.0 + i,
            'stock': 20 + i,
          },
        );

        final dio = Dio();
        dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              expect(options.path, '/products/category/groceries');
              return handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {'products': mockGroceries},
                ),
              );
            },
          ),
        );

        final apiService = ApiService(dio: dio);
        final products = await apiService.getProducts();

        // Memastikan tidak ada data lokal tambahan; jumlah item sesuai respons API (>= 10)
        expect(products.length, 12);
        expect(products.length >= 10, isTrue);
        expect(products.first.title, 'Beras');
      },
    );

    test(
      'ApiProvider fetchProductDetail menjaga daftar produk tetap utuh saat detail gagal',
      () async {
        final dio = Dio();
        dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              if (options.path == '/products/category/groceries') {
                return handler.resolve(
                  Response(
                    requestOptions: options,
                    statusCode: 200,
                    data: {
                      'products': List.generate(
                        10,
                        (i) => {
                          'id': 10 + i,
                          'title': i == 0 ? 'Rice' : 'Produk Groceries ${i + 1}',
                          'price': 5.99 + i,
                        },
                      ),
                    },
                  ),
                );
              } else if (options.path == '/products/10') {
                return handler.resolve(
                  Response(
                    requestOptions: options,
                    statusCode: 200,
                    data: {
                      'id': 10,
                      'title': 'Rice',
                      'price': 5.99,
                      'description': 'Long-grain rice',
                    },
                  ),
                );
              } else {
                return handler.reject(
                  DioException(
                    requestOptions: options,
                    type: DioExceptionType.badResponse,
                    response: Response(
                      requestOptions: options,
                      statusCode: 404,
                    ),
                  ),
                );
              }
            },
          ),
        );

        final apiService = ApiService(dio: dio);
        final provider = ApiProvider(apiService: apiService);

        await provider.fetchProducts();
        expect(provider.products.length, 10);

        final detail = await provider.fetchProductDetail(10);
        expect(detail, isNotNull);
        expect(provider.selectedProduct?.description, 'Long-grain rice');
        expect(provider.detailState, ApiViewState.loaded);

        final failedDetail = await provider.fetchProductDetail(999);
        expect(failedDetail, isNull);
        expect(provider.detailState, ApiViewState.error);
        expect(provider.detailErrorMessage, isNotNull);

        expect(provider.products.length, 10);
        expect(provider.products.first.title, 'Beras');
      },
    );
  });
}
