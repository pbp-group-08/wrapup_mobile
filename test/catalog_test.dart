
import 'package:flutter_test/flutter_test.dart';
import 'package:wrapup_mobile/models/product.dart';

void main() {
  group('Product Model Tests', () {
    final sampleProductJson = {
      'id': 1,
      'supplier': 10,
      'supplier_name': 'Supplier A',
      'name': 'Paper Bowl',
      'material_id': 3,
      'material_name': 'Kertas Kraft Daur Ulang',
      'price': 2500,
      'min_order': 100,
      'description': 'Kemasan ramah lingkungan',
    };

    test('Product.fromJson parses product correctly', () {
      final product = Product.fromJson(sampleProductJson);

      expect(product.id, 1);
      expect(product.supplier, 10);
      expect(product.supplierName, 'Supplier A');
      expect(product.name, 'Paper Bowl');
      expect(product.materialId, 3);
      expect(product.materialName, 'Kertas Kraft Daur Ulang');
      expect(product.price, 2500.0);
      expect(product.minOrder, 100);
      expect(product.description, 'Kemasan ramah lingkungan');
    });

    test('Product.fromJson handles string numeric values', () {
      final product = Product.fromJson({
        'id': 1,
        'supplier': 10,
        'price': '12500.50',
        'min_order': '50',
      });

      expect(product.price, 12500.50);
      expect(product.minOrder, 50);
    });

    test('Product.fromJson uses default values for missing fields', () {
      final product = Product.fromJson({});

      expect(product.id, 0);
      expect(product.supplier, 0);
      expect(product.supplierName, 'Supplier');
      expect(product.name, '');
      expect(product.materialId, 0);
      expect(product.materialName, '');
      expect(product.price, 0.0);
      expect(product.minOrder, 1);
      expect(product.description, '');
    });

    test('Product.toJson converts product correctly', () {
      final product = Product.fromJson(sampleProductJson);
      final json = product.toJson();

      expect(json['id'], 1);
      expect(json['supplier'], 10);
      expect(json['name'], 'Paper Bowl');
      expect(json['price'], 2500.0);
      expect(json['min_order'], 100);
    });

    test('Product.formattedPrice formats price using Indonesian separator', () {
      final product = Product.fromJson({
        'price': 2500000,
      });

      expect(product.formattedPrice, 'Rp2.500.000');
    });

    test('Product.formattedPrice handles zero', () {
      final product = Product.fromJson({
        'price': 0,
      });

      expect(product.formattedPrice, 'Rp0');
    });
  });

  group('MaterialOption Tests', () {
    test('MaterialOption defaults contains 10 materials', () {
      expect(MaterialOption.defaults.length, 10);
    });

    test('MaterialOption defaults starts with Besek Bambu', () {
      expect(MaterialOption.defaults.first.id, 1);
      expect(MaterialOption.defaults.first.name, 'Besek Bambu');
    });

    test('MaterialOption IDs are unique', () {
      final ids = MaterialOption.defaults.map((e) => e.id).toSet();

      expect(ids.length, MaterialOption.defaults.length);
    });

    test('MaterialOption names are not empty', () {
      for (final material in MaterialOption.defaults) {
        expect(material.name.isNotEmpty, isTrue);
      }
    });
  });
}
