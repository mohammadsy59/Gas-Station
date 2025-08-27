import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ls/db_helper.dart';
import 'package:ls/models/dispense_category.dart';
import 'dispense_event.dart';
import 'dispense_state.dart';

class DispenseBloc extends Bloc<DispenseEvent, DispenseState> {
  DispenseBloc() : super(const DispenseState(loading: true)) {
    on<LoadDispenseCategories>((event, emit) async {
      emit(state.copyWith(loading: true));
      try {
        final categoriesData = await DBHelper.getDispenseCategories();
        final categories =
            categoriesData
                .map((data) => DispenseCategory.fromMap(data))
                .toList();
        final totalDispensesByCurrency = await DBHelper.getTotalDispensesByCurrency();
        emit(state.copyWith(
          categories: categories, 
          totalDispensesByCurrency: totalDispensesByCurrency,
          loading: false
        ));
      } catch (e) {
        emit(state.copyWith(loading: false, error: e.toString()));
      }
    });

    on<AddDispenseCategory>((event, emit) async {
      emit(state.copyWith(loading: true));
      try {
        await DBHelper.addDispenseCategory(event.category.toMap());
        final categoriesData = await DBHelper.getDispenseCategories();
        final categories =
            categoriesData
                .map((data) => DispenseCategory.fromMap(data))
                .toList();
        emit(state.copyWith(categories: categories, loading: false));
      } catch (e) {
        emit(state.copyWith(loading: false, error: e.toString()));
      }
    });

    on<UpdateDispenseCategory>((event, emit) async {
      emit(state.copyWith(loading: true));
      try {
        await DBHelper.updateDispenseCategory(
          event.category.id!,
          event.category.toMap(),
        );
        add(LoadDispenseCategories());
      } catch (e) {
        emit(state.copyWith(loading: false, error: e.toString()));
      }
    });

    on<DeleteDispenseCategory>((event, emit) async {
      emit(state.copyWith(loading: true));
      try {
        await DBHelper.deleteDispenseCategory(event.categoryId);
        add(LoadDispenseCategories());
      } catch (e) {
        emit(state.copyWith(loading: false, error: e.toString()));
      }
    });

    on<AddDispense>((event, emit) async {
      emit(state.copyWith(loading: true));
      try {
        // Use addDispense instead of addinvoice to properly update cashbox
        await DBHelper.addDispense(event.invoice);

        // Load updated categories, spending summary, and total dispenses
        final categoriesData = await DBHelper.getDispenseCategories();
        final categories =
            categoriesData
                .map((data) => DispenseCategory.fromMap(data))
                .toList();
        final spendingSummary = await DBHelper.getSpendingSummaryByCategory();
        final totalDispensesByCurrency = await DBHelper.getTotalDispensesByCurrency();

        emit(
          state.copyWith(
            loading: false,
            categories: categories,
            spendingSummary: spendingSummary,
            totalDispensesByCurrency: totalDispensesByCurrency,
          ),
        );
      } catch (e) {
        emit(state.copyWith(loading: false, error: e.toString()));
      }
    });

    on<AddDispenseRecord>((event, emit) async {
      emit(state.copyWith(loading: true));
      try {
        await DBHelper.addDispenseRecord(event.dispense);

        // Load updated categories, spending summary, and total dispenses
        final categoriesData = await DBHelper.getDispenseCategories();
        final categories =
            categoriesData
                .map((data) => DispenseCategory.fromMap(data))
                .toList();
        final spendingSummary = await DBHelper.getSpendingSummaryByCategory();
        final totalDispensesByCurrency = await DBHelper.getTotalDispensesByCurrency();

        emit(
          state.copyWith(
            loading: false,
            categories: categories,
            spendingSummary: spendingSummary,
            totalDispensesByCurrency: totalDispensesByCurrency,
          ),
        );
      } catch (e) {
        emit(state.copyWith(loading: false, error: e.toString()));
      }
    });

    on<LoadSpendingSummary>((event, emit) async {
      emit(state.copyWith(loading: true));
      try {
        final summary = await DBHelper.getSpendingSummaryByCategory();
        emit(state.copyWith(spendingSummary: summary, loading: false));
      } catch (e) {
        emit(state.copyWith(loading: false, error: e.toString()));
      }
    });

    on<LoadTotalDispensesByCurrency>((event, emit) async {
      emit(state.copyWith(loading: true));
      try {
        final totalDispensesByCurrency = await DBHelper.getTotalDispensesByCurrency();
        emit(state.copyWith(totalDispensesByCurrency: totalDispensesByCurrency, loading: false));
      } catch (e) {
        emit(state.copyWith(loading: false, error: e.toString()));
      }
    });
  }
}
