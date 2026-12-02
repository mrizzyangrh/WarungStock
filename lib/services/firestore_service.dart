import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/item_model.dart';

/// Layanan untuk operasi CRUD inventaris warung pada Cloud Firestore.
/// Semua operasi terisolasi di path: `users/{uid}/items/{itemId}`
class FirestoreService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FirestoreService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  String get _currentUserId {
    final user = _auth.currentUser;
    if (user == null || user.uid.isEmpty) {
      throw FirebaseAuthException(
        code: 'unauthenticated',
        message:
            'Pengguna belum terautentikasi. Silakan masuk terlebih dahulu.',
      );
    }
    return user.uid;
  }

  CollectionReference _itemsCollection([String? customUid]) {
    final uid = customUid ?? _currentUserId;
    return _firestore.collection('users').doc(uid).collection('items');
  }

  /// Menambahkan barang baru ke inventaris pengguna aktif.
  Future<String> addItem({
    required String name,
    required int stock,
    required double price,
    String category = 'Sembako',
    String unit = 'unit',
    int lowStockThreshold = 5,
    String? photoBase64,
    String? uid,
  }) async {
    try {
      final collection = _itemsCollection(uid);
      final now = FieldValue.serverTimestamp();
      final docRef = await collection.add({
        'name': name.trim(),
        'stock': stock,
        'price': price,
        'category': category.trim().isEmpty ? 'Sembako' : category.trim(),
        'unit': unit.trim().isEmpty ? 'unit' : unit.trim(),
        'lowStockThreshold': lowStockThreshold,
        if (photoBase64 != null && photoBase64.isNotEmpty)
          'photoBase64': photoBase64,
        'createdAt': now,
        'updatedAt': now,
      });
      return docRef.id;
    } on FirebaseException catch (e) {
      throw Exception('Gagal menambahkan barang: ${e.message ?? e.code}');
    } catch (e) {
      throw Exception(
        'Terjadi kesalahan tidak terduga saat menambah barang: $e',
      );
    }
  }

  /// Mendengarkan perubahan data inventaris secara real-time melalui Stream.
  /// Sorting dilakukan di sisi client (Dart) tanpa `.orderBy()`.
  Stream<List<ItemModel>> getItemsStream([String? customUid]) {
    try {
      final collection = _itemsCollection(customUid);
      return collection.snapshots().map((snapshot) {
        final items = snapshot.docs.map((doc) {
          final raw = doc.data();
          final data = raw is Map<String, dynamic> ? raw : <String, dynamic>{};
          return ItemModel.fromMap(data, doc.id);
        }).toList();

        items.sort((a, b) {
          final timeA =
              a.updatedAt ??
              a.createdAt ??
              DateTime.fromMillisecondsSinceEpoch(0);
          final timeB =
              b.updatedAt ??
              b.createdAt ??
              DateTime.fromMillisecondsSinceEpoch(0);
          return timeB.compareTo(timeA);
        });

        return items;
      });
    } on FirebaseException catch (e) {
      throw Exception('Gagal memuat stream inventaris: ${e.message ?? e.code}');
    } catch (e) {
      throw Exception(
        'Terjadi kesalahan saat mendengarkan data inventaris: $e',
      );
    }
  }

  /// Mengambil data barang spesifik berdasarkan itemId.
  Future<ItemModel?> getItemById(String itemId, [String? customUid]) async {
    try {
      final doc = await _itemsCollection(customUid).doc(itemId).get();
      final raw = doc.data();
      if (!doc.exists || raw is! Map<String, dynamic>) {
        return null;
      }
      return ItemModel.fromMap(raw, doc.id);
    } on FirebaseException catch (e) {
      throw Exception('Gagal mengambil data barang: ${e.message ?? e.code}');
    } catch (e) {
      throw Exception('Terjadi kesalahan saat mencari barang: $e');
    }
  }

  /// Memperbarui informasi barang yang sudah ada.
  Future<void> updateItem({
    required String itemId,
    required String name,
    required int stock,
    required double price,
    String? category,
    String? unit,
    int? lowStockThreshold,
    String? photoBase64,
    bool clearPhoto = false,
    String? uid,
  }) async {
    try {
      final collection = _itemsCollection(uid);
      final updates = <String, dynamic>{
        'name': name.trim(),
        'stock': stock,
        'price': price,
        if (category != null && category.trim().isNotEmpty)
          'category': category.trim(),
        if (unit != null && unit.trim().isNotEmpty) 'unit': unit.trim(),
        if (lowStockThreshold != null) 'lowStockThreshold': lowStockThreshold,
        if (clearPhoto)
          'photoBase64': FieldValue.delete()
        else if (photoBase64 != null && photoBase64.isNotEmpty)
          'photoBase64': photoBase64,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      await collection.doc(itemId).update(updates);
    } on FirebaseException catch (e) {
      throw Exception('Gagal memperbarui barang: ${e.message ?? e.code}');
    } catch (e) {
      throw Exception('Terjadi kesalahan saat memperbarui barang: $e');
    }
  }

  /// Menghapus barang dari inventaris pengguna aktif.
  Future<void> deleteItem(String itemId, [String? uid]) async {
    try {
      final collection = _itemsCollection(uid);
      await collection.doc(itemId).delete();
    } on FirebaseException catch (e) {
      throw Exception('Gagal menghapus barang: ${e.message ?? e.code}');
    } catch (e) {
      throw Exception('Terjadi kesalahan saat menghapus barang: $e');
    }
  }
}
