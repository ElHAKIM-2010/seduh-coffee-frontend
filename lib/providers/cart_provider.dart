import 'package:flutter/foundation.dart';

import '../models/menu.dart';

class CartLine {
  final MenuItem menu;
  final int quantity;

  const CartLine({required this.menu, required this.quantity});

  double get subtotal => menu.price * quantity;
}

class CartProvider extends ChangeNotifier {
  final Map<int, CartLine> _lines = {};

  List<CartLine> get lines => _lines.values.toList(growable: false);
  bool get isEmpty => _lines.isEmpty;
  int get itemCount =>
      _lines.values.fold(0, (total, line) => total + line.quantity);
  double get subtotal =>
      _lines.values.fold(0, (total, line) => total + line.subtotal);

  int quantityOf(int menuId) => _lines[menuId]?.quantity ?? 0;

  void add(MenuItem menu) {
    if (!menu.isAvailable) return;
    final current = _lines[menu.id]?.quantity ?? 0;
    if (current >= 99) return;

    _lines[menu.id] = CartLine(menu: menu, quantity: current + 1);
    notifyListeners();
  }

  void increment(int menuId) {
    final line = _lines[menuId];
    if (line == null || line.quantity >= 99) return;

    _lines[menuId] = CartLine(menu: line.menu, quantity: line.quantity + 1);
    notifyListeners();
  }

  void decrement(int menuId) {
    final line = _lines[menuId];
    if (line == null) return;

    if (line.quantity <= 1) {
      _lines.remove(menuId);
    } else {
      _lines[menuId] = CartLine(menu: line.menu, quantity: line.quantity - 1);
    }
    notifyListeners();
  }

  void remove(int menuId) {
    if (_lines.remove(menuId) != null) {
      notifyListeners();
    }
  }

  void clear() {
    if (_lines.isEmpty) return;
    _lines.clear();
    notifyListeners();
  }
}
