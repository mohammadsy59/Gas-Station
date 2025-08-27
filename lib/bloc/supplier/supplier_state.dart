import 'package:equatable/equatable.dart';

class SupplierState extends Equatable {
  final List<Map<String, dynamic>> suppliers;
  final List<Map<String, dynamic>> supplierDebts;
  final bool loading;
  final String? error;
  final String? searchQuery;

  const SupplierState({
    this.suppliers = const [],
    this.supplierDebts = const [],
    this.loading = false,
    this.error,
    this.searchQuery,
  });

  SupplierState copyWith({
    List<Map<String, dynamic>>? suppliers,
    List<Map<String, dynamic>>? supplierDebts,
    bool? loading,
    String? error,
    String? searchQuery,
  }) {
    return SupplierState(
      suppliers: suppliers ?? this.suppliers,
      supplierDebts: supplierDebts ?? this.supplierDebts,
      loading: loading ?? this.loading,
      error: error,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }

  @override
  List<Object?> get props => [
    suppliers,
    supplierDebts,
    loading,
    error,
    searchQuery,
  ];
}
