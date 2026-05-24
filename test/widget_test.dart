import 'package:flutter_test/flutter_test.dart';

import 'package:shopify_freelancer_os/core/validation/input_validators.dart';

void main() {
  test('password requires 8 chars', () {
    expect(InputValidators.password('short'), isNotNull);
    expect(InputValidators.password('longenough'), isNull);
  });
}
