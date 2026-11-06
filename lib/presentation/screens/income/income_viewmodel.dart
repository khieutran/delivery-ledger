// =============================================================================
// FILE: income_viewmodel.dart
// PURPOSE: ViewModel for Income Screen
// =============================================================================
//
// WHAT THIS VIEWMODEL DOES:
// - Manages year and month selection
// - Loads delivery records and calculates income
// - Provides data for calendar display
// - Handles income breakdown per day/month
// =============================================================================

import '../../viewmodels/base_viewmodel.dart';
import '../../../data/models/delivery_model.dart';
import '../../../data/repositories/delivery_repository.dart';

/// IncomeViewModel - Manages state for Income Screen
class IncomeViewModel extends BaseViewModel {
  final DeliveryRepository _deliveryRepository = DeliveryRepository();

  // ===================
  // STATE
  // ===================
  
  /// Selected year
  int _selectedYear = DateTime.now().year;
  
  /// Selected month (1-12, null if no month selected)
  int? _selectedMonth;
  
  /// Selected day (for viewing daily details)
  DateTime? _selectedDay;
  
  /// Working dates in selected month (dates with deliveries)
  Set<DateTime> _workingDates = {};
  
  /// Deliveries for selected day
  List<DeliveryModel> _dailyDeliveries = [];
  
  /// Monthly income summary
  MonthlyIncomeSummary? _monthlySummary;
  
  /// Daily income breakdown
  IncomeBreakdown? _dailyBreakdown;

  // ===================
  // GETTERS
  // ===================
  
  int get selectedYear => _selectedYear;
  int? get selectedMonth => _selectedMonth;
  DateTime? get selectedDay => _selectedDay;
  Set<DateTime> get workingDates => _workingDates;
  List<DeliveryModel> get dailyDeliveries => _dailyDeliveries;
  MonthlyIncomeSummary? get monthlySummary => _monthlySummary;
  IncomeBreakdown? get dailyBreakdown => _dailyBreakdown;
  
  /// Current year and month
  int get currentYear => DateTime.now().year;
  int get currentMonth => DateTime.now().month;

  /// Check if a month is in the past
  bool isMonthPast(int month) {
    if (_selectedYear < currentYear) return true;
    if (_selectedYear > currentYear) return false;
    return month < currentMonth;
  }

  /// Check if a month is current
  bool isMonthCurrent(int month) {
    return _selectedYear == currentYear && month == currentMonth;
  }

  /// Check if a month is in the future
  bool isMonthFuture(int month) {
    if (_selectedYear > currentYear) return true;
    if (_selectedYear < currentYear) return false;
    return month > currentMonth;
  }

  // ===================
  // INITIALIZATION
  // ===================

  /// Initialize ViewModel
  Future<void> initialize() async {
    // Set to current month
    _selectedYear = DateTime.now().year;
    _selectedMonth = DateTime.now().month;
    await loadMonthData();
  }

  // ===================
  // YEAR SELECTION
  // ===================

  /// Change selected year
  Future<void> selectYear(int year) async {
    _selectedYear = year;
    _selectedMonth = null;
    _selectedDay = null;
    _workingDates = {};
    _dailyDeliveries = [];
    _monthlySummary = null;
    _dailyBreakdown = null;
    notifyListeners();
  }

  /// Get available years (from first delivery to current year + 1)
  List<int> get availableYears {
    final current = DateTime.now().year;
    // Show last 5 years and next year
    return List.generate(7, (i) => current - 5 + i);
  }

  // ===================
  // MONTH SELECTION
  // ===================

  /// Select a month and load its data
  Future<void> selectMonth(int month) async {
    // Don't allow selecting future months
    if (isMonthFuture(month)) return;
    
    _selectedMonth = month;
    _selectedDay = null;
    _dailyDeliveries = [];
    _dailyBreakdown = null;
    
    await loadMonthData();
  }

  /// Tải lại dữ liệu đang xem (gọi khi mở tab Thu nhập)
  Future<void> refresh() async {
    await loadMonthData();
    final day = _selectedDay;
    if (day != null) await selectDay(day);
  }

  /// Load data for selected month
  Future<void> loadMonthData() async {
    if (_selectedMonth == null) return;
    
    try {
      setLoading();
      
      // Load working dates for calendar
      _workingDates = await _deliveryRepository.getWorkingDates(
        _selectedYear,
        _selectedMonth!,
      );
      
      // Load monthly summary
      _monthlySummary = await _deliveryRepository.getMonthlyIncomeSummary(
        _selectedYear,
        _selectedMonth!,
      );
      
      setSuccess();
    } catch (e) {
      setError('Không thể tải dữ liệu tháng: $e');
    }
  }

  // ===================
  // DAY SELECTION
  // ===================

  /// Select a day and load its deliveries
  Future<void> selectDay(DateTime day) async {
    _selectedDay = day;
    
    try {
      setLoading();
      
      // Load deliveries for this day
      _dailyDeliveries = await _deliveryRepository.getDeliveriesByDate(day);
      
      // Load daily breakdown
      _dailyBreakdown = await _deliveryRepository.getIncomeBreakdown(day);
      
      setSuccess();
    } catch (e) {
      setError('Không thể tải dữ liệu ngày: $e');
    }
  }

  /// Clear selected day
  void clearSelectedDay() {
    _selectedDay = null;
    _dailyDeliveries = [];
    _dailyBreakdown = null;
    notifyListeners();
  }

  // ===================
  // HELPER METHODS
  // ===================

  /// Check if a date has deliveries
  bool hasDeliveries(DateTime date) {
    return _workingDates.any((d) =>
      d.year == date.year && d.month == date.month && d.day == date.day
    );
  }

  /// Get formatted month name
  String getMonthName(int month) {
    const months = [
      'Tháng 1', 'Tháng 2', 'Tháng 3', 'Tháng 4',
      'Tháng 5', 'Tháng 6', 'Tháng 7', 'Tháng 8',
      'Tháng 9', 'Tháng 10', 'Tháng 11', 'Tháng 12',
    ];
    return months[month - 1];
  }

  /// Format currency
  String formatCurrency(int amount) {
    return amount.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    ) + ' VND';
  }

  /// Format date for display
  String formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
           '${date.month.toString().padLeft(2, '0')}/'
           '${date.year}';
  }
}
