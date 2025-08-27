/// Utility functions for handling pump counter operations,
/// especially digital counter rollover for 4-digit displays
class PumpCounterUtils {
  /// Maximum value for 4-digit digital counter (9999)
  static const double maxDigitalValue = 9999.0;
  
  /// Calculates the actual fuel amount sold considering digital counter rollover
  /// 
  /// For 4-digit counters that reset from 9999 to 0000:
  /// - If current >= previous: normal calculation (current - previous)
  /// - If current < previous: rollover occurred (9999 - previous + current + 1)
  /// 
  /// Example: previous = 9999, current = 4
  /// Result: (9999 - 9999) + 4 + 1 = 5 liters
  static double calculateSoldFuel(double previousCounter, double currentCounter) {
    if (currentCounter >= previousCounter) {
      // Normal case: no rollover
      return currentCounter - previousCounter;
    } else {
      // Rollover case: counter went from 9999 to 0000
      return (maxDigitalValue - previousCounter) + currentCounter + 1;
    }
  }
  
  /// Normalizes a digital counter value to stay within 4-digit range (0-9999)
  /// 
  /// When calibrating or updating counters, this ensures the value
  /// wraps around correctly if it exceeds 9999
  static double normalizeDigitalCounter(double value) {
    if (value > maxDigitalValue) {
      // Calculate how many times it rolled over and get the remainder
      return value % (maxDigitalValue + 1);
    }
    return value;
  }
  
  /// Adds an amount to a digital counter with proper rollover handling
  /// 
  /// Example: current = 9998, amount = 5
  /// Result: 3 (because 9998 + 5 = 10003, which becomes 3 after rollover)
  static double addToDigitalCounter(double currentValue, double amount) {
    final newValue = currentValue + amount;
    return normalizeDigitalCounter(newValue);
  }
  
  /// Validates if a digital counter value is within valid range (0-9999)
  static bool isValidDigitalCounter(double value) {
    return value >= 0 && value <= maxDigitalValue;
  }
  
  /// Formats a counter value for display (removes unnecessary decimals)
  static String formatCounterValue(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(2);
  }
}