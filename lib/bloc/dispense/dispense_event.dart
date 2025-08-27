import 'package:equatable/equatable.dart';
import 'package:ls/models/dispense_category.dart';
import 'package:ls/models/invoice.dart';
import 'package:ls/models/dispense.dart';

abstract class DispenseEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadDispenseCategories extends DispenseEvent {}

class AddDispenseCategory extends DispenseEvent {
  final DispenseCategory category;

  AddDispenseCategory(this.category);

  @override
  List<Object?> get props => [category];
}

class UpdateDispenseCategory extends DispenseEvent {
  final DispenseCategory category;

  UpdateDispenseCategory(this.category);

  @override
  List<Object?> get props => [category];
}

class DeleteDispenseCategory extends DispenseEvent {
  final int categoryId;

  DeleteDispenseCategory(this.categoryId);

  @override
  List<Object?> get props => [categoryId];
}

class AddDispense extends DispenseEvent {
  final Invoice invoice;

  AddDispense(this.invoice);

  @override
  List<Object?> get props => [invoice];
}

class AddDispenseRecord extends DispenseEvent {
  final Dispense dispense;

  AddDispenseRecord(this.dispense);

  @override
  List<Object?> get props => [dispense];
}

class LoadSpendingSummary extends DispenseEvent {}

class LoadTotalDispensesByCurrency extends DispenseEvent {}
