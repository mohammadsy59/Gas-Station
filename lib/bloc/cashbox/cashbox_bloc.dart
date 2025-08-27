import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ls/models/invoice.dart';
import 'cashbox_event.dart';
import 'cashbox_state.dart';
import '../../db_helper.dart';

class CashboxBloc extends Bloc<CashboxEvent, CashboxState> {
  CashboxBloc() : super(const CashboxState(loading: true)) {
    on<LoadCashbox>((event, emit) async {
      emit(state.copyWith(loading: true));
      try {
        final data = await DBHelper.getCashbox();
        emit(CashboxLoaded(data));
      } catch (e) {
        // You may want to emit an error state here if you define one
        emit(state.copyWith(loading: false));
      }
    });

    on<UpdateCashbox>((event, emit) async {
      emit(state.copyWith(loading: true));
      await DBHelper.updateCashbox(event.usd, event.tryAmount, event.syp);
      emit(
        state.copyWith(
          usd: event.usd,
          tryAmount: event.tryAmount,
          syp: event.syp,
          loading: false,
        ),
      );
    });

    // Add this handler to your existing CashboxBloc class
    on<ExchangeMoney>((event, emit) async {
      emit(state.copyWith(loading: true));
      try {
        // Get exchange rates
        double? fromRate =
            event.fromCurrency == 'USD'
                ? 1.0
                : await DBHelper.getExchangeRate(event.fromCurrency);
        double? toRate =
            event.toCurrency == 'USD'
                ? 1.0
                : await DBHelper.getExchangeRate(event.toCurrency);

        if (fromRate == null || toRate == null) {
          throw Exception('Exchange rates not available');
        }

        // Calculate exchange amount
        double amountInUsd =
            event.fromCurrency == 'USD'
                ? event.amount
                : event.amount / fromRate;
        double convertedAmount =
            event.toCurrency == 'USD' ? amountInUsd : amountInUsd * toRate;

        // Remove from source currency
        await DBHelper.removeMoney(event.fromCurrency, event.amount);

        // Add to target currency
        await DBHelper.addMoney(event.toCurrency, convertedAmount);
        // Record the transaction for the source currency (withdrawal)
        await DBHelper.addinvoice(
          Invoice(
            type: 'withdraw',
            category: 'exchange',
            amount: event.amount,
            currency: event.fromCurrency,
            notes: 'Exchange from ${event.fromCurrency} to ${event.toCurrency}',
            timestamp: DateTime.now(),
          ),
        );
        // Record the transaction for the target currency (deposit)
        await DBHelper.addinvoice(
          Invoice(
            type: 'deposit',
            category: 'exchange',
            amount: convertedAmount,
            currency: event.toCurrency,
            notes: 'Exchange from ${event.fromCurrency} to ${event.toCurrency}',
            timestamp: DateTime.now(),
          ),
        );

        // Reload cashbox state
        final updatedCashbox = await DBHelper.getCashbox();
        emit(
          state.copyWith(
            usd: updatedCashbox['usd'] ?? state.usd,
            tryAmount: updatedCashbox['try'] ?? state.tryAmount,
            syp: updatedCashbox['syp'] ?? state.syp,
            loading: false,
          ),
        );
      } catch (e) {
        emit(state.copyWith(loading: false, error: e.toString()));
      }
    });

    on<LoadCashboxAfterDispense>((event, emit) async {
      try {
        final data = await DBHelper.getCashbox();
        emit(CashboxLoaded(data));
      } catch (e) {
        emit(state.copyWith(loading: false, error: e.toString()));
      }
    });
  }
}
