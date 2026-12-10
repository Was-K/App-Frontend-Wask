import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wask_app/features/shared/models/app_models.dart';
import 'package:wask_app/features/shared/providers/app_state_provider.dart';
import 'package:wask_app/features/shop/providers/cart_provider.dart';
import 'package:wask_app/main.dart';

Product _product(String id, String businessId, double price) =>
    Product(id: id, name: 'Producto $id', price: price, businessId: businessId, shopName: 'Tienda $businessId');

void main() {
  testWidgets('sin sesión muestra el login', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final appState = await AppStateProvider.create();

    await tester.pumpWidget(WaskApp(appState: appState));
    await tester.pumpAndSettle();

    expect(find.text('WAS-K'), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsOneWidget);
  });

  group('CartProvider', () {
    test('calcula delivery y lo vuelve gratis desde S/ 80', () {
      final cart = CartProvider()..add(_product('a', 'shop1', 30));
      expect(cart.deliveryFee, 7);
      expect(cart.total, 37);
      expect(cart.missingForFreeDelivery, 50);

      cart.add(_product('a', 'shop1', 30), quantity: 2);
      expect(cart.totalItems, 3);
      expect(cart.subtotal, 90);
      expect(cart.deliveryFee, 0);
    });

    test('un carrito es de una sola tienda', () {
      final cart = CartProvider()..add(_product('a', 'shop1', 10));
      final other = _product('b', 'shop2', 10);
      expect(cart.conflictsWith(other), isTrue);

      cart.add(other);
      expect(cart.items.length, 1);
      expect(cart.businessId, 'shop2');
    });

    test('decrementar a cero elimina el producto y libera la tienda', () {
      final cart = CartProvider()..add(_product('a', 'shop1', 10));
      cart.decrement('a');
      expect(cart.isEmpty, isTrue);
      expect(cart.businessId, isNull);
    });
  });

  test('Order.fromJson lee montos Decimal como string', () {
    final order = Order.fromJson({
      'id': 'o1',
      'orderNumber': 'WK-1',
      'status': 'SHIPPED',
      'createdAt': '2026-10-17T15:00:00.000Z',
      'subtotal': '45.50',
      'deliveryFee': '7',
      'grandTotal': '52.50',
      'paymentMethod': 'YAPE',
      'business': {'id': 'b1', 'companyName': 'Licorería Demo'},
      'deliveryUser': {'firstName': 'Ana', 'lastName': 'Rider', 'phone': '999888777'},
      'items': [
        {'quantity': 2, 'unitPrice': '22.75', 'total': '45.50', 'product': {'name': 'Pisco'}},
      ],
      'events': [
        {'status': 'PENDING', 'createdAt': '2026-10-17T15:00:00.000Z'},
        {'status': 'SHIPPED', 'createdAt': '2026-10-17T15:20:00.000Z'},
      ],
    });
    expect(order.total, 52.5);
    expect(order.shop.name, 'Licorería Demo');
    expect(order.deliveryUser?.name, 'Ana Rider');
    expect(order.itemCount, 2);
    expect(order.reachedAt('SHIPPED'), isNotNull);
    expect(PaymentMethod.label(order.paymentMethod), 'Yape');
  });
}
