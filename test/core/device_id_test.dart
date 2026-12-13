import 'package:flutter_test/flutter_test.dart';
import 'package:rs_sta_admin_app/core/storage/session_storage.dart';

void main() {
  test('accepts 1-128 characters of letters, digits and . _ : -', () {
    expect(isValidDeviceId('rsadmin-1234:ab_c.d'), isTrue);
    expect(isValidDeviceId('a' * 128), isTrue);
  });

  test('rejects empty, too long and other characters', () {
    expect(isValidDeviceId(''), isFalse);
    expect(isValidDeviceId('a' * 129), isFalse);
    expect(isValidDeviceId('has space'), isFalse);
    expect(isValidDeviceId('slash/'), isFalse);
  });
}
