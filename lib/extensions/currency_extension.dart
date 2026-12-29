extension CurrencyExtension on int {
  /// Formats an amount in Vietnamese dong, e.g. `35000` becomes `35.000đ`.
  String toVnd() {
    final digits = abs().toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+$)'),
          (_) => '.',
        );
    return '${isNegative ? '-' : ''}$digitsđ';
  }
}
