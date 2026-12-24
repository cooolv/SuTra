import 'package:flutter_test/flutter_test.dart';
import 'package:modest_market/features/products/products.dart';

void main() {
  test('Arabic search', () {
    expect(keywords('العبايات السوداء'), contains(words('عباي').first));
    expect(normalize('إسدال'), 'اسدال');
    expect(splitList('S، M, L'), ['S', 'M', 'L']);
  });
}
