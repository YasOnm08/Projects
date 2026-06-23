import 'dart:ui';

class ShopStatus {
  final bool isOpen;
  final String? closingTime;
  final String? todayHours;
  final Color? colorOpen;
  final Color? colorClosed;
  final Color? colorTextHeader;

  const ShopStatus({
    required this.isOpen,
    this.closingTime,
    this.todayHours,
    this.colorOpen,
    this.colorClosed,
    this.colorTextHeader,
  });
}
