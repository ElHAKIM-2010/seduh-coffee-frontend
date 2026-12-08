import 'package:flutter_test/flutter_test.dart';
import 'package:frontendseduhcoffe/models/menu.dart';

void main() {
  test('parses menu fields returned by MySQL API', () {
    final menu = MenuItem.fromJson({
      'id': 3,
      'name': 'Americano',
      'description': 'Kopi hitam klasik',
      'price': '15000.00',
      'image_url': '',
      'category': 'Coffee',
      'is_available': 1,
      'created_at': '2026-11-21T04:14:11.000Z',
    });

    expect(menu.id, 3);
    expect(menu.name, 'Americano');
    expect(menu.price, 15000);
    expect(menu.category, 'Coffee');
    expect(menu.isAvailable, isTrue);
    expect(menu.imageUrl, isNull);
    expect(menu.createdAt?.year, 2026);
  });

  test('parses unavailable menu with empty description', () {
    final menu = MenuItem.fromJson({
      'id': 9,
      'name': 'Es Teh',
      'description': null,
      'price': 10000,
      'image_url': null,
      'category': 'Non Coffee',
      'is_available': 0,
      'created_at': null,
    });

    expect(menu.isAvailable, isFalse);
    expect(menu.description, isNull);
    expect(menu.imageUrl, isNull);
    expect(menu.createdAt, isNull);
  });
}
