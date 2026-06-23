import 'dart:async';
import 'package:flutter/material.dart';
import '../models/shop_status.dart';
import '../services/auth_service.dart';
import '../services/data_service.dart';

class _HomeScreenConfig {
  const _HomeScreenConfig._();

  static const statusPollingInterval = Duration(seconds: 30);
  static const initialSelectedTime = TimeOfDay(hour: 18, minute: 0);
  static const defaultLanguage = 'DE';

  static const languages = {
    'DE': 'Deutsch',
    'EN': 'English',
    'FR': 'Français',
    'IT': 'Italiano',
    'ES': 'Español',
  };

  static const openLabel = 'OPEN';
  static const closedLabel = 'CLOSED';
  static const openStateText = 'Gerade geöffnet';
  static const closedStateText = 'Heute geschlossen';
  static const loadingStateText = 'Status wird geladen...';
  static const untilPrefix = 'Offen bis ';

  static const logoutTitle = 'Abmelden';
  static const logoutMessage =
      'Sind Sie sicher, dass Sie sich abmelden möchten?';
  static const backButtonText = 'Zurück';
  static const logoutButtonText = 'Abmelden';

  static const statusLoadError = 'Aktueller Status konnte nicht geladen werden';
  static const closeError = 'Fehler beim Schliessen';
  static const openError = 'Fehler beim Öffnen';

  static const closeButtonText = 'SCHLIESSEN';
  static const openButtonText = 'ÖFFNEN';
  static const closeUntilLabel = 'Geschlossen bis:';
  static const reasonLabel = 'Begründung:';
  static const currentReasonLabel = 'Aktuelle Begründung:';
  static const reasonHint = 'Grund eingeben...';

  static const profileTooltip = 'Logout / Profile';

  static const fallbackOpenColor = Color(0xFF66BB6A);
  static const fallbackClosedColor = Color(0xFFE86E74);
  static const fallbackHeaderTextColor = Colors.white;
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isOpen = true;
  ShopStatus? _shopStatus;
  bool _isStatusLoading = true;
  Timer? _statusPollTimer;
  TimeOfDay _selectedTime = _HomeScreenConfig.initialSelectedTime;
  String _selectedLanguage = _HomeScreenConfig.defaultLanguage;

  final Map<String, TextEditingController> _descControllers = {
    for (final code in _HomeScreenConfig.languages.keys)
      code: TextEditingController(),
  };

  @override
  void initState() {
    super.initState();
    _loadShopStatus();
    _statusPollTimer = Timer.periodic(_HomeScreenConfig.statusPollingInterval, (
      _,
    ) {
      _loadShopStatus(showError: false);
    });
  }

  @override
  void dispose() {
    _statusPollTimer?.cancel();
    for (var controller in _descControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  bool _isLoading = false;

  Future<void> _loadShopStatus({bool showError = true}) async {
    setState(() => _isStatusLoading = true);
    final status = await DataService.fetchShopStatus();
    if (!mounted) return;

    if (status != null) {
      setState(() {
        _shopStatus = status;
        _isOpen = status.isOpen;
        _isStatusLoading = false;
      });
      return;
    }

    setState(() => _isStatusLoading = false);
    if (showError) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(_HomeScreenConfig.statusLoadError)),
      );
    }
  }

  Color _blendWithWhite(Color color, double amount) {
    return Color.lerp(color, Colors.white, amount) ?? color;
  }

  String _statusInfoText() {
    if (_isStatusLoading && _shopStatus == null) {
      return _HomeScreenConfig.loadingStateText;
    }

    if (_isOpen) {
      if (_shopStatus?.closingTime != null &&
          _shopStatus!.closingTime!.isNotEmpty) {
        return '${_HomeScreenConfig.untilPrefix}${_shopStatus!.closingTime}';
      }
      return _HomeScreenConfig.openStateText;
    }

    if (_shopStatus?.todayHours != null &&
        _shopStatus!.todayHours!.isNotEmpty) {
      return _shopStatus!.todayHours!;
    }
    return _HomeScreenConfig.closedStateText;
  }

  Future<void> _closeShop() async {
    final time =
        '${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}';
    final descriptions = <String, String>{};
    for (final entry in _descControllers.entries) {
      if (entry.value.text.isNotEmpty) {
        descriptions[entry.key.toLowerCase()] = entry.value.text;
      }
    }

    setState(() => _isLoading = true);
    final success = await DataService.emergencyClose(
      until: time,
      descriptions: descriptions,
    );
    setState(() => _isLoading = false);

    if (success) {
      await _loadShopStatus(showError: false);
      if (!mounted) return;
      if (_shopStatus == null) {
        setState(() => _isOpen = false);
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(_HomeScreenConfig.closeError)),
      );
    }
  }

  Future<void> _openShop() async {
    setState(() => _isLoading = true);
    final success = await DataService.emergencyOpen();
    setState(() => _isLoading = false);

    if (success) {
      await _loadShopStatus(showError: false);
      if (!mounted) return;
      setState(() {
        if (_shopStatus == null) {
          _isOpen = true;
        }
        for (final c in _descControllers.values) {
          c.clear();
        }
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(_HomeScreenConfig.openError)),
      );
    }
  }

  Future<void> _selectTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
      builder: (BuildContext context, Widget? child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedTime) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  void _logout() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text(_HomeScreenConfig.logoutTitle),
          content: const Text(_HomeScreenConfig.logoutMessage),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text(_HomeScreenConfig.backButtonText),
            ),
            TextButton(
              onPressed: () async {
                await AuthService.logout();
                Navigator.of(context).pop();
                Navigator.pushReplacementNamed(context, '/login');
              },
              child: const Text(_HomeScreenConfig.logoutButtonText),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final openColor =
        _shopStatus?.colorOpen ?? _HomeScreenConfig.fallbackOpenColor;
    final closedColor =
        _shopStatus?.colorClosed ?? _HomeScreenConfig.fallbackClosedColor;
    final headerTextColor =
        _shopStatus?.colorTextHeader ??
        _HomeScreenConfig.fallbackHeaderTextColor;
    final statusBaseColor = _isOpen ? openColor : closedColor;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.account_circle, size: 36),
            tooltip: _HomeScreenConfig.profileTooltip,
            onPressed: _logout,
          ),
          const SizedBox(width: 16),
        ],
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 10.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 80,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    statusBaseColor,
                    _blendWithWhite(statusBaseColor, 0.22),
                  ],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.white, width: 1.5),
                      borderRadius: BorderRadius.circular(20),
                      color: Colors.white.withValues(alpha: 0.2),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _isOpen ? Icons.check_circle_outline : Icons.close,
                          color: headerTextColor,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _isOpen
                              ? _HomeScreenConfig.openLabel
                              : _HomeScreenConfig.closedLabel,
                          style: TextStyle(
                            color: headerTextColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Right side info
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.access_time,
                        color: Colors.black54,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _statusInfoText(),
                        style: const TextStyle(
                          color: Colors.black54,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 40),

            if (_isOpen) ...[
              Center(
                child: SizedBox(
                  width: 200,
                  height: 200,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _closeShop,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      shape: const CircleBorder(),
                      elevation: 8,
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.lock_outline, size: 60),
                        SizedBox(height: 12),
                        Text(
                          _HomeScreenConfig.closeButtonText,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 40),

              const Text(
                _HomeScreenConfig.closeUntilLabel,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 10),

              InkWell(
                onTap: () => _selectTime(context),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 24,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade400),
                    borderRadius: BorderRadius.circular(12),
                    color: Colors.grey.shade50,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.access_time_filled,
                        size: 28,
                        color: Colors.blueGrey,
                      ),
                      const SizedBox(width: 16),
                      Text(
                        _selectedTime.format(context),
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 40),

              const Text(
                _HomeScreenConfig.reasonLabel,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade400),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedLanguage,
                    isExpanded: true,
                    items: _HomeScreenConfig.languages.entries.map((entry) {
                      return DropdownMenuItem<String>(
                        value: entry.key,
                        child: Text(entry.value),
                      );
                    }).toList(),
                    onChanged: (String? newValue) {
                      if (newValue != null) {
                        setState(() {
                          _selectedLanguage = newValue;
                        });
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                key: ValueKey(_selectedLanguage),
                controller: _descControllers[_selectedLanguage],
                decoration: InputDecoration(
                  labelText:
                      'Grund (${_HomeScreenConfig.languages[_selectedLanguage]})',
                  hintText: _HomeScreenConfig.reasonHint,
                  border: const OutlineInputBorder(),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                maxLines: 3,
                minLines: 1,
              ),
            ] else ...[
              Center(
                child: SizedBox(
                  width: 200,
                  height: 200,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _openShop,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      shape: const CircleBorder(),
                      elevation: 8,
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.lock_open, size: 60),
                        SizedBox(height: 12),
                        Text(
                          _HomeScreenConfig.openButtonText,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Show current status description
              if (_descControllers.values.any((c) => c.text.isNotEmpty)) ...[
                const SizedBox(height: 40),
                const Text(
                  _HomeScreenConfig.currentReasonLabel,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                ..._descControllers.entries
                    .where((entry) => entry.value.text.isNotEmpty)
                    .map(
                      (entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _HomeScreenConfig.languages[entry.key] ??
                                    entry.key,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.blueGrey,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                entry.value.text,
                                style: const TextStyle(fontSize: 15),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
              ],
            ],

            const SizedBox(height: 40), // Bottom padding
          ],
        ),
      ),
    );
  }
}
