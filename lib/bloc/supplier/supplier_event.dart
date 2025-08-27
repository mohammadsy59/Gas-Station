import 'package:equatable/equatable.dart';

abstract class SupplierEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadSuppliers extends SupplierEvent {}

class SearchSuppliers extends SupplierEvent {
  final String query;
  SearchSuppliers(this.query);
  @override
  List<Object?> get props => [query];
}

class AddSupplier extends SupplierEvent {
  final Map<String, dynamic> data;

  AddSupplier(this.data);

  @override
  List<Object?> get props => [data];
}

class UpdateSupplier extends SupplierEvent {
  final int supplierId;
  final Map<String, dynamic> data;

  UpdateSupplier(this.supplierId, this.data);

  @override
  List<Object?> get props => [supplierId, data];
}

class DeleteSupplier extends SupplierEvent {
  final int supplierId;

  DeleteSupplier(this.supplierId);

  @override
  List<Object?> get props => [supplierId];
}

class AddSupplierDebt extends SupplierEvent {
  final int supplierId;
  final double amount;
  final String currency;
  final String type; // 'add' or 'deposit'
  final String? notes;

  AddSupplierDebt({
    required this.supplierId,
    required this.amount,
    required this.currency,
    required this.type,
    this.notes,
  });

  @override
  List<Object?> get props => [supplierId, amount, currency, type, notes];
}

class LoadSupplierDebts extends SupplierEvent {
  final int supplierId;
  LoadSupplierDebts(this.supplierId);
  @override
  List<Object?> get props => [supplierId];
}
