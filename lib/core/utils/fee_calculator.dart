import '../../core/constants/colors.dart';

/// FeeCalculator - Centralized fee calculation rules
/// 
/// SINGLE SOURCE OF TRUTH for all fee calculations.
/// All screens and repositories MUST use this class.
/// 
/// BUSINESS RULES:
/// - First order of day: 120,000 VND
/// - Subsequent orders: 100,000 VND
/// - Free distance: 15 km
/// - Distance fee: 5,000 VND/km (after free distance)
class FeeCalculator {
  FeeCalculator._();

  // ===========================================================================
  // FEE CONSTANTS
  // ===========================================================================

  /// Fee for first order of the day
  static const int firstOrderFee = 120000;

  /// Fee for subsequent orders (2nd, 3rd, ...)
  static const int subsequentOrderFee = 100000;

  /// Free distance in kilometers (no fee for distance <= this)
  static const double freeDistanceKm = 15.0;

  /// Fee per kilometer after free distance
  static const int feePerKm = 5000;

  // ===========================================================================
  // CALCULATION METHODS
  // ===========================================================================

  /// Calculate order fee based on sequence number
  /// - First order (sequence == 1): 120,000 VND
  /// - Subsequent orders: 100,000 VND
  static int calculateOrderFee(int orderSequence) {
    return orderSequence == 1 ? firstOrderFee : subsequentOrderFee;
  }

  /// Calculate distance fee
  /// - Distance <= 15km: 0 VND
  /// - Distance > 15km: (distance - 15) * 5000 VND
  static int calculateDistanceFee(double distanceKm) {
    if (distanceKm <= freeDistanceKm) return 0;
    return ((distanceKm - freeDistanceKm) * feePerKm).round();
  }

  /// Calculate total income for a delivery
  static int calculateTotalIncome({
    required int orderSequence,
    required double distanceKm,
    int tip = 0,
  }) {
    final orderFee = calculateOrderFee(orderSequence);
    final distanceFee = calculateDistanceFee(distanceKm);
    return orderFee + distanceFee + tip;
  }

  // ===========================================================================
  // FORMATTING HELPERS
  // ===========================================================================

  /// Format number as Vietnamese currency (e.g., "120.000đ")
  static String formatCurrency(int amount) {
    final formatted = amount.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
    return '${formatted}đ';
  }

  /// Format currency with VND suffix
  static String formatCurrencyVND(int amount) {
    final formatted = amount.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
    return '$formatted VND';
  }

  /// Format distance with unit
  static String formatDistance(double km) {
    return '${km.toStringAsFixed(1)} km';
  }
}
