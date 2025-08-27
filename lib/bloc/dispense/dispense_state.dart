import 'package:equatable/equatable.dart';
import 'package:ls/models/dispense_category.dart';

class DispenseState extends Equatable {
  final List<DispenseCategory> categories;
  final bool loading;
  final String? error;
  final List<Map<String, dynamic>> spendingSummary;
  final Map<String, double> totalDispensesByCurrency;

  const DispenseState({
    this.categories = const [],
    this.loading = false,
    this.error,
    this.spendingSummary = const [],
    this.totalDispensesByCurrency = const {},
  });

  DispenseState copyWith({
    List<DispenseCategory>? categories,
    bool? loading,
    String? error,
    List<Map<String, dynamic>>? spendingSummary,
    Map<String, double>? totalDispensesByCurrency,
  }) {
    return DispenseState(
      categories: categories ?? this.categories,
      loading: loading ?? this.loading,
      error: error,
      spendingSummary: spendingSummary ?? this.spendingSummary,
      totalDispensesByCurrency: totalDispensesByCurrency ?? this.totalDispensesByCurrency,
    );
  }

  @override
  List<Object?> get props => [categories, loading, error, spendingSummary, totalDispensesByCurrency];
}