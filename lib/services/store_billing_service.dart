import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Native store billing for the SIRAJ WebView.
///
/// The page asks for a product. This service shows the store sheet, then posts
/// the receipt to Laravel. Premium is not granted in the app.
class StoreBillingService {
  StoreBillingService({InAppPurchase? store})
    : _store = store ?? InAppPurchase.instance;

  static const monthlyId = 'siraj_premium_monthly';
  static const yearlyId = 'siraj_premium_yearly';

  final InAppPurchase _store;
  final Map<String, PurchaseDetails> _open = {};
  StreamSubscription<List<PurchaseDetails>>? _updates;
  WebViewController? _page;

  String get provider => Platform.isIOS ? 'apple_app_store' : 'google_play';

  Future<void> start(WebViewController page) async {
    _page = page;
    _updates ??= _store.purchaseStream.listen(
      _onPurchases,
      onError: (Object error) {
        unawaited(_tell('The store could not complete that purchase.'));
      },
    );
  }

  Future<void> dispose() async {
    await _updates?.cancel();
  }

  Future<void> onMessage(String raw) async {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      final action = decoded['action'];
      if (action == 'purchase') {
        await _buy('${decoded['productId'] ?? ''}');
      } else if (action == 'restore') {
        await _restore();
      } else if (action == 'confirmed') {
        await _finish(decoded);
      }
    } on Object {
      // Ignore malformed messages from the page.
    }
  }

  Future<void> publishPrices(Uri? uri) async {
    if (uri == null || !uri.path.contains('/subscription')) return;
    final available = await _store.isAvailable();
    if (!available) return;
    final response = await _store.queryProductDetails({monthlyId, yearlyId});
    final prices = <String, String>{};
    final amounts = <String, double>{};
    for (final product in response.productDetails) {
      final seen = amounts[product.id];
      if (seen != null && product.rawPrice < seen) continue;
      amounts[product.id] = product.rawPrice;
      prices[product.id] = _regularPrice(product);
    }
    if (prices.isEmpty || _page == null) return;
    final encoded = jsonEncode(prices);
    await _page!.runJavaScript('''
      (function(){
        var prices = $encoded;
        document.querySelectorAll('[data-store-price]').forEach(function(node){
          var price = prices[node.getAttribute('data-store-price')];
          if (price) node.textContent = price;
        });
      })();
    ''');
  }

  Future<void> _buy(String productId) async {
    if (productId != monthlyId && productId != yearlyId) return;
    if (!await _store.isAvailable()) {
      await _tell('The store is not available on this device.');
      return;
    }
    final response = await _store.queryProductDetails({productId});
    if (response.productDetails.isEmpty) {
      await _tell('That plan is not available in the store yet.');
      return;
    }
    final product = response.productDetails.last;
    try {
      final started = await _store.buyNonConsumable(
        purchaseParam: _param(product),
      );
      if (!started) await _tell('The store did not open the purchase.');
    } on PlatformException {
      await _tell('The store did not open the purchase.');
    }
  }

  Future<void> _restore() async {
    if (!await _store.isAvailable()) {
      await _tell('The store is not available on this device.');
      return;
    }
    await _store.restorePurchases();
  }

  PurchaseParam _param(ProductDetails product) {
    if (product is GooglePlayProductDetails) {
      final token = product.offerToken;
      if (token != null && token.isNotEmpty) {
        return GooglePlayPurchaseParam(
          productDetails: product,
          offerToken: token,
        );
      }
    }
    return PurchaseParam(productDetails: product);
  }

  Future<void> _onPurchases(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      if (purchase.productID != monthlyId && purchase.productID != yearlyId) {
        if (purchase.pendingCompletePurchase) {
          await _store.completePurchase(purchase);
        }
        continue;
      }
      switch (purchase.status) {
        case PurchaseStatus.pending:
          await _tell('The store is still processing this purchase.');
          break;
        case PurchaseStatus.canceled:
          await _tell('The purchase was cancelled.');
          if (purchase.pendingCompletePurchase) {
            await _store.completePurchase(purchase);
          }
          break;
        case PurchaseStatus.error:
          await _tell(
            purchase.error?.message ?? 'The purchase did not complete.',
          );
          if (purchase.pendingCompletePurchase) {
            await _store.completePurchase(purchase);
          }
          break;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          _open[purchase.productID] = purchase;
          await _submit(purchase);
          break;
      }
    }
  }

  Future<void> _submit(PurchaseDetails purchase) async {
    final page = _page;
    if (page == null) return;
    final token = Platform.isIOS
        ? (purchase.purchaseID ?? '')
        : purchase.verificationData.serverVerificationData;
    if (token.isEmpty) {
      await _tell('The store did not return a receipt.');
      return;
    }
    final body = jsonEncode({
      'provider': provider,
      'product_id': purchase.productID,
      'purchase_token': token,
    });
    await page.runJavaScript('''
      (function(){
        var csrf = document.querySelector('meta[name="csrf-token"]');
        if (!csrf || !window.SirajBilling) return;
        fetch('/app/store/purchases', {
          method: 'POST',
          credentials: 'same-origin',
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'X-CSRF-TOKEN': csrf.content
          },
          body: ${jsonEncode(body)}
        }).then(function(response){
          return response.json().then(function(data){
            data = data || {};
            if (window.SirajBillingResult) window.SirajBillingResult(data);
            window.SirajBilling.postMessage(JSON.stringify({
              action: 'confirmed',
              productId: ${jsonEncode(purchase.productID)},
              outcome: data.outcome || '',
              premium: !!data.premium
            }));
          });
        }).catch(function(){
          if (window.SirajBillingResult) window.SirajBillingResult({premium:false,message:'The purchase could not be confirmed. Open the app again to retry.'});
        });
      })();
    ''');
  }

  Future<void> _finish(Map<dynamic, dynamic> message) async {
    final productId = '${message['productId'] ?? ''}';
    final purchase = _open[productId];
    if (purchase == null || !purchase.pendingCompletePurchase) return;
    final outcome = '${message['outcome'] ?? ''}';
    final premium = message['premium'] == true;
    if (premium ||
        outcome == 'active' ||
        outcome == 'conflict' ||
        outcome == 'grace') {
      await _store.completePurchase(purchase);
      _open.remove(productId);
    }
  }

  String _regularPrice(ProductDetails product) {
    if (product is GooglePlayProductDetails) {
      final index = product.subscriptionIndex;
      final offers = product.productDetails.subscriptionOfferDetails;
      if (index != null &&
          offers != null &&
          index < offers.length &&
          offers[index].pricingPhases.isNotEmpty) {
        return offers[index].pricingPhases.last.formattedPrice;
      }
    }
    return product.price;
  }

  Future<void> _tell(String message) async {
    final page = _page;
    if (page == null) return;
    final payload = jsonEncode({'premium': false, 'message': message});
    await page.runJavaScript(
      'if (window.SirajBillingResult) window.SirajBillingResult($payload);',
    );
  }
}
