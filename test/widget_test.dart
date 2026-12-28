import 'package:flutter_test/flutter_test.dart';
import 'package:card_yar/main.dart';
import 'package:card_yar/card_model.dart';

void main() {
  test('Persian digits conversion', () {
    expect(persianDigits('1234567890'), '۱۲۳۴۵۶۷۸۹۰');
  });

  test('Persian and Arabic digits normalize to Latin digits', () {
    expect(latinDigits('۱۲۳٤٥۶'), '123456');
  });

  test('Iranian Sheba checksum is validated', () {
    expect(validIranSheba('IR700120000000000000000000'), isTrue);
    expect(validIranSheba('IR700120000000000000000001'), isFalse);
  });

  test('old backup card records remain readable without Sheba', () {
    final card = BankCard.fromJson({
      'id': '1', 'bankId': 'mellat', 'owner': 'Test',
      'number': '6104330000000000',
    });
    expect(card.iban, isNull);
  });
}
