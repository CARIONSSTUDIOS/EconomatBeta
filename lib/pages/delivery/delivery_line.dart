import 'package:economat/api/models/dashboard_models.dart';
import 'package:economat/api/models/settings_models.dart';
import 'package:flutter/widgets.dart';

/// One line of the delivery being typed: what will become one lot.
class DraftLine {
  DraftLine(this.number, {this.categoryId});

  /// "Lot 01": the line's place in this form.
  final int number;
  final product = TextEditingController();
  final quantity = TextEditingController();
  final price = TextEditingController();
  final threshold = TextEditingController();
  final lotCode = TextEditingController();
  int? categoryId;

  /// Where a new product is stored.
  int? locationId;
  DateTime? expiry;

  /// The user chose the date: the category's rule no longer replaces it.
  bool expiryTyped = false;

  /// The server's code was asked for.
  bool codeAsked = false;

  /// The last price paid to the chosen supplier, never filled in by itself.
  String? priceHint;
  String? hintKey;

  String get name => product.text.trim();
  int get quantityValue => int.tryParse(quantity.text) ?? 0;

  /// Something to receive: a product and a quantity.
  bool get complete => name.isNotEmpty && quantityValue > 0;

  /// The product of that name, if it exists (the server ignores case too).
  Article? existing(List<Article> articles) {
    final wanted = name.toLowerCase();
    if (wanted.isEmpty) return null;
    return articles.where((a) => a.name.toLowerCase() == wanted).firstOrNull;
  }

  /// The category that rules this line: the product's if it exists.
  CategoryRules? category(List<Article> articles, List<CategoryRules> categories) {
    final id = existing(articles)?.categoryId ?? categoryId;
    return categories.where((c) => c.id == id).firstOrNull;
  }

  double? get unitPrice => double.tryParse(price.text.trim().replaceAll(',', '.').replaceAll(' ', ''));

  void dispose() {
    for (final controller in [product, quantity, price, threshold, lotCode]) {
      controller.dispose();
    }
  }
}