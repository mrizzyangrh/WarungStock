import 'package:dio/dio.dart';
import '../models/product_model.dart';

/// Layanan komunikasi REST API ke DummyJSON menggunakan Dio.
/// Base URL: `https://dummyjson.com`
class ApiService {
  final Dio _dio;

  /// Pemetaan nama produk pokok dari bahasa Inggris ke bahasa Indonesia.
  static const Map<String, String> _englishStapleNames = {
    'water': 'Air Mineral',
    'cooking oil': 'Minyak Goreng',
    'eggs': 'Telur',
    'rice': 'Beras',
    'nescafe coffee': 'Kopi Nescafe',
    'milk': 'Susu',
    'honey jar': 'Madu',
    'potatoes': 'Kentang',
    'red onions': 'Bawang Merah',
    'tomato': 'Tomat',
    'green chili pepper': 'Cabai Hijau',
  };

  static final RegExp _localizedStaplePattern = RegExp(
    r'\b(air|gula|telur|beras|mie|mi|kopi|minyak|susu|bawang|madu|kentang|tomat|cabai|biskuit)\b',
    caseSensitive: false,
  );

  static final List<ProductModel> _sampleStaples = _createSampleStaples();

  static const String defaultBaseUrl = 'https://dummyjson.com';
  // perubahan waktu time out lebih panjang agar pada saat internet gagal atau lambat, request tidak langsung gagal.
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

  /// Mengambil produk pada kategori groceries dari DummyJSON.
  /// Endpoint: `GET /products/category/groceries`
  /// perubahan waktu time out lebih panjang agar pada saat internet gagal atau lambat, request tidak langsung gagal.
  Future<List<ProductModel>> getProducts({int limit = 30, int skip = 0}) async {
    try {
      //base URL yangmencakup host/domain saja dan jalur path yang berfungsi menyaring
      //katalog khusus untuk produk groceries warung
      final response = await _dio.get(
        '/products/category/groceries',
        queryParameters: {'limit': limit, 'skip': skip},
      );

      final data = response.data;
      if (data is Map<String, dynamic> && data['products'] is List) {
        final List<dynamic> productsJson = data['products'] as List<dynamic>;
        // base URL yang mencakup host/domain saja jalur path ini berfungsi dan
        //menyaring katalog khusus untuk produk groceries warung
        final apiStaples = productsJson
            .whereType<Map<String, dynamic>>()
            .map((item) => ProductModel.fromJson(item))
            .map(_localizeStaple)
            .whereType<ProductModel>()
            .toList();
        if (apiStaples.isEmpty) {
          return apiStaples;
        }
        return [...apiStaples, ..._sampleStaples];
      }

      throw Exception('Format respons katalog produk tidak valid.');
    } on DioException catch (e) {
      throw Exception(_mapDioException(e));
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Terjadi kesalahan tidak terduga: $e');
    }
  }

  /// Mengambil detail satu produk berdasarkan ID.
  /// Endpoint: `GET /products/{id}`
  Future<ProductModel> getProductById(int id) async {
    try {
      for (final product in _sampleStaples) {
        if (product.id == id) {
          return product;
        }
      }

      final response = await _dio.get('/products/$id');

      final data = response.data;
      if (data is Map<String, dynamic>) {
        final product = _localizeStaple(ProductModel.fromJson(data));
        if (product != null) {
          return product;
        }
        return ProductModel.fromJson(data);
      }

      throw Exception('Format data detail produk tidak valid.');
    } on DioException catch (e) {
      throw Exception(_mapDioException(e));
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Terjadi kesalahan tidak terduga saat memuat detail: $e');
    }
  }

  ProductModel? _localizeStaple(ProductModel product) {
    final normalizedTitle = product.title.trim().toLowerCase();
    final translatedTitle = _englishStapleNames[normalizedTitle];

    if (translatedTitle != null) {
      return product.copyWith(title: translatedTitle);
    }

    if (_localizedStaplePattern.hasMatch(product.title)) {
      return product;
    }

    return null;
  }

  // Foto ilustrasi memakai CDN DummyJSON; item dan informasinya tetap data demo lokal.
  static List<ProductModel> _createSampleStaples() {
    const sampleData = <(String, String, double, int, String)>[
      (
        'Beras Premium 5 kg',
        'Data contoh lokal; harga bukan harga pemasok.',
        78000,
        25,
        'rice',
      ),
      (
        'Beras Medium 5 kg',
        'Data contoh lokal; harga bukan harga pemasok.',
        68000,
        30,
        'rice',
      ),
      (
        'Gula Pasir 1 kg',
        'Data contoh lokal; harga bukan harga pemasok.',
        18000,
        40,
        'honey-jar',
      ),
      (
        'Gula Merah 500 g',
        'Data contoh lokal; harga bukan harga pemasok.',
        16000,
        20,
        'honey-jar',
      ),
      (
        'Mi Instan Goreng',
        'Data contoh lokal; harga bukan harga pemasok.',
        3500,
        60,
        'rice',
      ),
      (
        'Mi Instan Rasa Ayam',
        'Data contoh lokal; harga bukan harga pemasok.',
        3200,
        55,
        'rice',
      ),
      (
        'Mi Instan Rasa Soto',
        'Data contoh lokal; harga bukan harga pemasok.',
        3300,
        50,
        'rice',
      ),
      (
        'Air Mineral 600 ml',
        'Data contoh lokal; harga bukan harga pemasok.',
        3500,
        48,
        'water',
      ),
      (
        'Air Mineral 1.5 L',
        'Data contoh lokal; harga bukan harga pemasok.',
        6000,
        36,
        'water',
      ),
      (
        'Telur Ayam 1 kg',
        'Data contoh lokal; harga bukan harga pemasok.',
        30000,
        18,
        'eggs',
      ),
      (
        'Minyak Goreng 1 L',
        'Data contoh lokal; harga bukan harga pemasok.',
        19000,
        27,
        'cooking-oil',
      ),
      (
        'Tepung Terigu 1 kg',
        'Data contoh lokal; harga bukan harga pemasok.',
        14000,
        22,
        'rice',
      ),
      (
        'Garam Dapur 500 g',
        'Data contoh lokal; harga bukan harga pemasok.',
        5000,
        32,
        'rice',
      ),
      (
        'Kopi Bubuk 200 g',
        'Data contoh lokal; harga bukan harga pemasok.',
        18000,
        15,
        'nescafe-coffee',
      ),
      (
        'Teh Celup 25 kantong',
        'Data contoh lokal; harga bukan harga pemasok.',
        12000,
        20,
        'juice',
      ),
      (
        'Susu UHT 1 L',
        'Data contoh lokal; harga bukan harga pemasok.',
        19000,
        16,
        'milk',
      ),
      (
        'Kecap Manis 600 ml',
        'Data contoh lokal; harga bukan harga pemasok.',
        17000,
        19,
        'honey-jar',
      ),
      (
        'Saus Sambal 340 ml',
        'Data contoh lokal; harga bukan harga pemasok.',
        13000,
        21,
        'juice',
      ),
      (
        'Bawang Putih 250 g',
        'Data contoh lokal; harga bukan harga pemasok.',
        11000,
        12,
        'red-onions',
      ),
      (
        'Bawang Merah 500 g',
        'Data contoh lokal; harga bukan harga pemasok.',
        18000,
        14,
        'red-onions',
      ),
      (
        'Cabai Rawit 250 g',
        'Data contoh lokal; harga bukan harga pemasok.',
        15000,
        10,
        'green-chili-pepper',
      ),
      (
        'Kentang 1 kg',
        'Data contoh lokal; harga bukan harga pemasok.',
        16000,
        17,
        'potatoes',
      ),
      (
        'Tomat 500 g',
        'Data contoh lokal; harga bukan harga pemasok.',
        9000,
        13,
        'apple',
      ),
      (
        'Roti Tawar',
        'Data contoh lokal; harga bukan harga pemasok.',
        16000,
        11,
        'rice',
      ),
      (
        'Margarin 200 g',
        'Data contoh lokal; harga bukan harga pemasok.',
        9000,
        18,
        'ice-cream',
      ),
      (
        'Sarden Kaleng',
        'Data contoh lokal; harga bukan harga pemasok.',
        21000,
        9,
        'fish-steak',
      ),
      (
        'Kornet Sapi',
        'Data contoh lokal; harga bukan harga pemasok.',
        23000,
        8,
        'beef-steak',
      ),
      (
        'Tepung Tapioka 500 g',
        'Data contoh lokal; harga bukan harga pemasok.',
        8000,
        16,
        'rice',
      ),
      (
        'Makaroni 500 g',
        'Data contoh lokal; harga bukan harga pemasok.',
        12000,
        14,
        'rice',
      ),
      (
        'Biskuit Kaleng',
        'Data contoh lokal; harga bukan harga pemasok.',
        25000,
        7,
        'strawberry',
      ),
      (
        'Oatmeal 500 g',
        'Data contoh lokal; harga bukan harga pemasok.',
        28000,
        6,
        'rice',
      ),
    ];

    return [
      for (var index = 0; index < sampleData.length; index++)
        ProductModel(
          id: -1001 - index,
          title: sampleData[index].$1,
          description: '${sampleData[index].$2} Gambar hanya ilustrasi.',
          category: 'groceries',
          price: sampleData[index].$3,
          discountPercentage: 0,
          rating: 4.5,
          stock: sampleData[index].$4,
          brand: 'Data Contoh Lokal',
          thumbnail:
              'https://cdn.dummyjson.com/product-images/groceries/${sampleData[index].$5}/thumbnail.webp',
          images: [
            'https://cdn.dummyjson.com/product-images/groceries/${sampleData[index].$5}/1.webp',
          ],
        ),
    ];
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
