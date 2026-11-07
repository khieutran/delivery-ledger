// =============================================================================
// FILE: base_viewmodel.dart
// PURPOSE: Base class for all ViewModels
// =============================================================================
//
// WHAT IS A VIEWMODEL?
// - ViewModel is the "brain" behind a screen
// - It holds the screen's state (data)
// - It contains logic (what happens when button pressed)
// - It notifies the UI when data changes
//
// WHY USE ChangeNotifier?
// - ChangeNotifier is Flutter's built-in way to notify listeners
// - When we call notifyListeners(), all widgets watching this ViewModel rebuild
// - This is the foundation of the MVVM pattern in Flutter
// =============================================================================

import 'package:flutter/foundation.dart';

/// ViewModelState - Represents the current state of a ViewModel
/// 
/// States:
/// - idle: Nothing happening, waiting for user action
/// - loading: Fetching data or processing
/// - success: Operation completed successfully
/// - error: Something went wrong
enum ViewModelState {
  idle,
  loading,
  success,
  error,
}

/// BaseViewModel - All ViewModels extend this class
/// 
/// Provides:
/// - State management (loading, error, success)
/// - Error message handling
/// - Common methods all ViewModels need
abstract class BaseViewModel extends ChangeNotifier {
  // Current state of the ViewModel
  ViewModelState _state = ViewModelState.idle;
  
  // Error message if state is error
  String? _errorMessage;

  /// Get current state
  ViewModelState get state => _state;
  
  /// Get error message
  String? get errorMessage => _errorMessage;

  /// Check if loading
  bool get isLoading => _state == ViewModelState.loading;
  
  /// Check if error
  bool get hasError => _state == ViewModelState.error;
  
  /// Check if success
  bool get isSuccess => _state == ViewModelState.success;

  /// Set state to loading
  /// Call this before starting async operations
  @protected
  void setLoading() {
    _state = ViewModelState.loading;
    _errorMessage = null;
    notifyListeners();
  }

  /// Set state to success
  /// Call this when operation completes successfully
  @protected
  void setSuccess() {
    _state = ViewModelState.success;
    _errorMessage = null;
    notifyListeners();
  }

  /// Set state to error
  /// Call this when operation fails
  @protected
  void setError(String message) {
    _state = ViewModelState.error;
    _errorMessage = message;
    notifyListeners();
  }

  /// Set state to idle
  /// Call this to reset state
  @protected
  void setIdle() {
    _state = ViewModelState.idle;
    _errorMessage = null;
    notifyListeners();
  }

  /// Safe execution wrapper
  /// 
  /// Wraps async operations with loading/error handling
  /// 
  /// Usage:
  /// ```dart
  /// await safeExecute(() async {
  ///   // Your async code here
  /// });
  /// ```
  @protected
  Future<T?> safeExecute<T>(Future<T> Function() action) async {
    try {
      setLoading();
      final result = await action();
      setSuccess();
      return result;
    } catch (e) {
      setError(e.toString());
      return null;
    }
  }
}
