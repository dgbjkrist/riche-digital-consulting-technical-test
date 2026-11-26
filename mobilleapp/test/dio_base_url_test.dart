import 'package:flutter_test/flutter_test.dart';
import 'package:mobilleapp/core/network/dio_client.dart';

void main() {
  test('normalizeApiBaseUrl adds trailing slash', () {
    expect(
      normalizeApiBaseUrl('http://localhost:3000/api/v1'),
      'http://localhost:3000/api/v1/',
    );
    expect(
      normalizeApiBaseUrl('http://localhost:3000/api/v1/'),
      'http://localhost:3000/api/v1/',
    );
  });

  test('relative path keeps /api/v1 prefix (Dio URI resolve)', () {
    final base = Uri.parse(normalizeApiBaseUrl('http://localhost:3000/api/v1'));
    final absoluteWrong = base.resolve('/auth/otp/request');
    final relativeOk = base.resolve('auth/otp/request');

    expect(absoluteWrong.path, '/auth/otp/request');
    expect(relativeOk.path, '/api/v1/auth/otp/request');
  });
}
