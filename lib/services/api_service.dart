import 'package:dio/dio.dart';
import '../models/product_model.dart';

/// Layanan komunikasi REST API ke DummyJSON menggunakan Dio.
/// Base URL: `https://dummyjson.com`
/// Hanya menggunakan endpoint resmi DummyJSON kategori `groceries` tanpa data lokal.
class ApiService {
  final Dio _dio;

  /// Pemetaan nama produk groceries DummyJSON dari bahasa Inggris ke bahasa Indonesia.
  static const Map<String, String> _englishGroceryNames = {
    'apple': 'Apel Segar',
    'beef steak': 'Daging Sapi',
    'cat food': 'Makanan Kucing',
    'chicken meat': 'Daging Ayam',
    'cooking oil': 'Minyak Goreng',
    'cucumber': 'Timun Segar',
    'dog food': 'Makanan Anjing',
    'eggs': 'Telur',
    'fish steak': 'Ikan Segar',
    'green bell pepper': 'Paprika Hijau',
    'green chili pepper': 'Cabai Hijau',
    'honey jar': 'Madu Murni',
    'ice cream': 'Es Krim',
    'juice': 'Jus Buah',
    'kiwi': 'Buah Kiwi',
    'lemon': 'Jeruk Lemon',
    'milk': 'Susu Segar',
    'mulberry': 'Buah Murbei',
    'nescafe coffee': 'Kopi Nescafe',
    'potatoes': 'Kentang',
    'protein powder': 'Susu Protein',
    'red onions': 'Bawang Merah',
    'rice': 'Beras',
    'soft drinks': 'Minuman Ringan',
    'strawberry': 'Stroberi',
    'tissue paper box': 'Tisu Kotak',
    'water': 'Air Mineral',
  };

  static const String defaultBaseUrl = 'https://dummyjson.com';
  static const Duration defaultConnectTimeout = Duration(seconds: 20);
  static const Duration defaultReceiveTimeout = Duration(seconds: 30);

  ApiService({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: defaultBaseUrl,
              connectTimeout: defaultConnectTimeout,
              receiveTimeout: defaultReceiveTimeout,
              headers: {
                'Accept': 'application/json',
                'Content-Type': 'application/json',
              },
            ),
          );

  /// Mengambil daftar produk langsung dari kategori `groceries` DummyJSON REST API.
  /// Endpoint: `GET /products/category/groceries?limit=30&skip=0`
  /// Mengembalikan seluruh item dari kategori groceries (minimal 10+ produk dari API).
  Future<List<ProductModel>> getProducts({int limit = 30, int skip = 0}) async {
    try {
      final response = await _dio.get(
        '/products/category/groceries',
        queryParameters: {'limit': limit, 'skip': skip},
      );

      final data = response.data;
      if (data is Map<String, dynamic> && data['products'] is List) {
        final List<dynamic> productsJson = data['products'] as List<dynamic>;
        final List<ProductModel> products = [];
        for (final item in productsJson) {
          if (item is Map<String, dynamic>) {
            products.add(_localizeProduct(ProductModel.fromJson(item)));
          }
        }
        return products;
      }

      throw Exception('Format respons katalog produk tidak valid.');
    } on DioException catch (e) {
      throw Exception(_mapDioException(e));
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Terjadi kesalahan tidak terduga: $e');
    }
  }

  /// Mengambil detail satu produk berdasarkan ID langsung dari DummyJSON REST API.
  /// Endpoint: `GET /products/{id}`
  Future<ProductModel> getProductById(int id) async {
    try {
      final response = await _dio.get('/products/$id');

      final data = response.data;
      if (data is Map<String, dynamic>) {
        return _localizeProduct(ProductModel.fromJson(data));
      }

      throw Exception('Format data detail produk tidak valid.');
    } on DioException catch (e) {
      throw Exception(_mapDioException(e));
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Terjadi kesalahan tidak terduga saat memuat detail: $e');
    }
  }

  ProductModel _localizeProduct(ProductModel product) {
    final normalizedTitle = product.title.trim().toLowerCase();
    final translatedTitle = _englishGroceryNames[normalizedTitle];
    if (translatedTitle != null) {
      return product.copyWith(title: translatedTitle);
    }
    return product;
  }

  /// Memetakan DioException menjadi pesan kesalahan yang ramah pengguna.
  String _mapDioException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
        return 'Waktu koneksi ke server habis. Periksa koneksi internet Anda.';
      case DioExceptionType.sendTimeout:
        return 'Waktu pengiriman data ke server habis.';
      case DioExceptionType.receiveTimeout:
        return 'Waktu respons dari server habis. Server lambat merespons.';
      case DioExceptionType.transformTimeout:
        return 'Waktu pemrosesan data respons server habis.';
      case DioExceptionType.badResponse:
        final statusCode = e.response?.statusCode;
        if (statusCode == 404) {
          return 'Produk tidak ditemukan di server (404).';
        } else if (statusCode == 400) {
          return 'Permintaan data tidak valid (400).';
        } else if (statusCode != null && statusCode >= 500) {
          return 'Server sedang mengalami gangguan ($statusCode). Silakan coba lagi nanti.';
        }
        return 'Terjadi kesalahan respons dari server (${statusCode ?? "unknown"}).';
      case DioExceptionType.cancel:
        return 'Permintaan ke server dibatalkan.';
      case DioExceptionType.connectionError:
        return 'Gagal terhubung ke server. Periksa koneksi internet Anda.';
      case DioExceptionType.badCertificate:
        return 'Sertifikat keamanan server tidak valid.';
      case DioExceptionType.unknown:
        return 'Terjadi kesalahan jaringan atau koneksi tidak stabil.';
    }
  }
}
