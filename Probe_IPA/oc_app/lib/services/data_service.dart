import 'dart:ui';
import 'package:html/parser.dart' as html_parser;
import 'api_client.dart';
import 'auth_service.dart';
import '../models/shop_status.dart';

class DataService {
  static const _iframeLang = 'en';
  static const _iframeSize = 'medium';

  static const _statusTextSelector = '.status-text';
  static const _closingTextSelector = '.closing-text';
  static const _todayHoursSelector = '.today-hours';
  static const _customStyleSelector = '.custom-styles style';
  static const _openText = 'open';

  static final _timeRegex = RegExp(r'(\d{1,2}:\d{2})');
  static final _cssColorRegex = RegExp(
    r'(--color-[\w-]+):\s*(#[0-9a-fA-F]{3,8})',
  );

  static const _cssColorOpen = '--color-open';
  static const _cssColorClosed = '--color-closed';
  static const _cssColorTextHeader = '--color-text-header';

  static const _userConfigPathSuffix = '/config';
  static const _emergencyClosedKey = 'emergencyClosed';
  static const _closedKey = 'closed';
  static const _untilKey = 'until';
  static const _descriptionKey = 'description';

  static Future<ShopStatus?> fetchShopStatus() async {
    final userId = await AuthService.getUserIdFromToken();
    if (userId == null) return null;

    final url =
        '${ApiClient.serverUrl}/$_iframeLang/iframe/$userId?size=$_iframeSize';
    final response = await ApiClient.getUrl(url);

    if (response.statusCode != 200) return null;

    return parseHtml(response.body);
  }

  static ShopStatus parseHtml(String html) {
    final document = html_parser.parse(html);

    final statusElement = document.querySelector(_statusTextSelector);
    final isOpen = statusElement?.text.trim().toLowerCase() == _openText;

    final closingElement = document.querySelector(_closingTextSelector);
    String? closingTime;
    if (closingElement != null) {
      final match = _timeRegex.firstMatch(closingElement.text);
      closingTime = match?.group(1);
    }

    final hoursElement = document.querySelector(_todayHoursSelector);
    final todayHours = hoursElement?.text.trim();

    final colors = _parseCssColors(
      document.querySelector(_customStyleSelector)?.text ?? '',
    );

    return ShopStatus(
      isOpen: isOpen,
      closingTime: closingTime,
      todayHours: todayHours,
      colorOpen: colors[_cssColorOpen],
      colorClosed: colors[_cssColorClosed],
      colorTextHeader: colors[_cssColorTextHeader],
    );
  }

  static Map<String, Color> _parseCssColors(String css) {
    final map = <String, Color>{};

    for (final match in _cssColorRegex.allMatches(css)) {
      final name = match.group(1)!;
      final hex = match.group(2)!;
      final color = _hexToColor(hex);
      if (color != null) map[name] = color;
    }

    return map;
  }

  static Color? _hexToColor(String hex) {
    var h = hex.replaceFirst('#', '');
    if (h.length == 3) {
      h = h.split('').map((c) => '$c$c').join();
    }
    if (h.length == 6) h = 'FF$h';
    if (h.length != 8) return null;

    final value = int.tryParse(h, radix: 16);
    return value != null ? Color(value) : null;
  }

  static Future<bool> updateUserConfig(Map<String, dynamic> body) async {
    try {
      final userId = await AuthService.getUserIdFromToken();
      if (userId == null) return false;

      final response = await ApiClient.patch(
        '/users/$userId$_userConfigPathSuffix',
        body: body,
      );

      return response.statusCode == 201;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> emergencyClose({
    required String until,
    required Map<String, String> descriptions,
  }) async {
    try {
      final body = {
        _emergencyClosedKey: {
          _closedKey: true,
          _untilKey: until,
          _descriptionKey: descriptions,
        },
      };
      return await updateUserConfig(body);
    } catch (e) {
      return false;
    }
  }

  static Future<bool> emergencyOpen() async {
    try {
      final body = {
        _emergencyClosedKey: {_closedKey: false},
      };
      return await updateUserConfig(body);
    } catch (e) {
      return false;
    }
  }
}
