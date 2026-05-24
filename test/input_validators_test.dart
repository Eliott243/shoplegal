import 'package:flutter_test/flutter_test.dart';
import 'package:shopify_freelancer_os/core/validation/input_validators.dart';

void main() {
  test('email validator rejects invalid', () {
    expect(InputValidators.email('bad'), isNotNull);
    expect(InputValidators.email('a@b.com'), isNull);
  });

  test('shopify url normalizes', () {
    expect(
      InputValidators.normalizeShopifyUrl('store.myshopify.com'),
      'https://store.myshopify.com',
    );
  });
}
