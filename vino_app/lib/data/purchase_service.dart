import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

/// Manages the one-time "remove ads" purchase and persists the state in
/// Firestore so it survives reinstalls and device changes.
class PurchaseService {
  PurchaseService._();
  static final PurchaseService instance = PurchaseService._();

  // TODO: create this product ID in App Store Connect and Google Play Console
  static const String productId = 'vinoapp_no_ads';

  final ValueNotifier<bool> isAdsFree = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isPurchasing = ValueNotifier<bool>(false);

  ProductDetails? _productDetails;
  ProductDetails? get productDetails => _productDetails;

  StreamSubscription<List<PurchaseDetails>>? _purchaseSub;

  // ── Init ─────────────────────────────────────────────────────────────────

  Future<void> initialize() async {
    if (kIsWeb) return;

    // 1. Check Firestore for existing entitlement
    await _checkFirestore();

    // 2. Listen to the purchase stream
    _purchaseSub = InAppPurchase.instance.purchaseStream.listen(
      _onPurchaseUpdate,
      onError: (_) {},
    );

    // 3. Load product details (price etc.) in the background
    unawaited(_loadProduct());
  }

  Future<void> _checkFirestore() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      isAdsFree.value = doc.data()?['adsFree'] == true;
    } catch (_) {}
  }

  Future<void> _loadProduct() async {
    try {
      final res = await InAppPurchase.instance.queryProductDetails({productId});
      if (res.productDetails.isNotEmpty) {
        _productDetails = res.productDetails.first;
      }
    } catch (_) {}
  }

  // ── Public API ────────────────────────────────────────────────────────────

  Future<String?> buy() async {
    if (kIsWeb) return null;
    if (isAdsFree.value) return null;

    await _loadProduct();
    if (_productDetails == null) {
      return 'Producto no disponible. Comprueba tu conexión.';
    }

    try {
      isPurchasing.value = true;
      await InAppPurchase.instance.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: _productDetails!),
      );
      return null;
    } catch (e) {
      isPurchasing.value = false;
      return e.toString();
    }
  }

  Future<void> restore() async {
    if (kIsWeb) return;
    try {
      isPurchasing.value = true;
      await InAppPurchase.instance.restorePurchases();
    } catch (_) {
      isPurchasing.value = false;
    }
  }

  void dispose() {
    _purchaseSub?.cancel();
    isAdsFree.dispose();
    isPurchasing.dispose();
  }

  // ── Internal ──────────────────────────────────────────────────────────────

  Future<void> _onPurchaseUpdate(List<PurchaseDetails> purchases) async {
    for (final p in purchases) {
      if (p.productID != productId) continue;

      if (p.status == PurchaseStatus.purchased ||
          p.status == PurchaseStatus.restored) {
        await _unlock(p);
      } else if (p.status == PurchaseStatus.error) {
        isPurchasing.value = false;
      }

      if (p.pendingCompletePurchase) {
        await InAppPurchase.instance.completePurchase(p);
      }
    }
  }

  Future<void> _unlock(PurchaseDetails p) async {
    isAdsFree.value = true;
    isPurchasing.value = false;
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .update({'adsFree': true});
      }
    } catch (_) {}
  }
}
