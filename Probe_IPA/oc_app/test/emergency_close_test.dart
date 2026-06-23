import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Emergency CLOSE - shows the JSON body sent via PATCH', () {
    final body = {
      'emergencyClosed': {
        'closed': true,
        'until': '18:00',
        'description': {'en': 'Emergency maintenance', 'de': 'Notfall-Wartung'},
      },
    };

    final json = jsonEncode(body);
    // ignore: avoid_print
    print('PATCH /api/v1/users/<userId>/config');
    // ignore: avoid_print
    print('Content-Type: application/json');
    // ignore: avoid_print
    print('Body:\n$json');

    final decoded = jsonDecode(json) as Map<String, dynamic>;
    final ec = decoded['emergencyClosed'] as Map<String, dynamic>;

    expect(ec['closed'], true);
    expect(ec['until'], '18:00');
    expect((ec['description'] as Map)['en'], 'Emergency maintenance');
    expect((ec['description'] as Map)['de'], 'Notfall-Wartung');
  });

  test('Emergency OPEN - shows the JSON body sent via PATCH', () {
    final body = {
      'emergencyClosed': {'closed': false},
    };

    final json = jsonEncode(body);
    // ignore: avoid_print
    print('PATCH /api/v1/users/<userId>/config');
    // ignore: avoid_print
    print('Content-Type: application/json');
    // ignore: avoid_print
    print('Body:\n$json');

    final decoded = jsonDecode(json) as Map<String, dynamic>;
    final ec = decoded['emergencyClosed'] as Map<String, dynamic>;

    expect(ec['closed'], false);
    expect(ec.containsKey('until'), false);
    expect(ec.containsKey('description'), false);
  });
}
