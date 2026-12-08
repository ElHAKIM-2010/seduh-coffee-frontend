import 'package:flutter_test/flutter_test.dart';
import 'package:frontendseduhcoffe/models/menu.dart';
import 'package:frontendseduhcoffe/providers/cart_provider.dart';

MenuItem _menu({
  required int id,
  required String name,
  required double price,
  bool isAvailable = true,
}) {
  return MenuItem(
    id: id,
    name: name,
    description: null,
    price: price,
    imageUrl: null,
    category: 'Coffee',
    isAvailable: isAvailable,
    createdAt: null,
  );
}

void main() {
  test('adds available menus and calculates quantities and subtotal', () {
    final cart = CartProvider();
    final americano = _menu(id: 1, name: 'Americano', price: 16000);
    final matcha = _menu(id: 2, name: 'Matcha Latte', price: 23000);

    cart.add(americano);
    cart.add(americano);
    cart.add(matcha);

    expect(cart.itemCount, 3);
    expect(cart.quantityOf(1), 2);
    expect(cart.subtotal, 55000);
    expect(cart.lines, hasLength(2));
  });

  test('ignores unavailable menus and caps quantity at 99', () {
    final cart = CartProvider();
    final unavailable = _menu(
      id: 1,
      name: 'Kopi Habis',
      price: 10000,
      isAvailable: false,
    );
    final available = _menu(id: 2, name: 'Kopi Aktif', price: 10000);

    cart.add(unavailable);
    expect(cart.isEmpty, isTrue);

    for (var index = 0; index < 105; index++) {
      cart.add(available);
    }
    expect(cart.quantityOf(2), 99);
    expect(cart.itemCount, 99);
  });

  test('decrements to removal and clears all lines', () {
    final cart = CartProvider();
    final menu = _menu(id: 1, name: 'Americano', price: 16000);

    cart.add(menu);
    cart.add(menu);
    cart.decrement(menu.id);
    expect(cart.quantityOf(menu.id), 1);

    cart.decrement(menu.id);
    expect(cart.isEmpty, isTrue);
    expect(cart.subtotal, 0);

    cart.add(menu);
    cart.clear();
    expect(cart.lines, isEmpty);
  });
}
