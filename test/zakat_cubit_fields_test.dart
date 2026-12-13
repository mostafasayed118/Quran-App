import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/features/zakat/presentation/zakat_cubit.dart';
import 'package:quran_yahdi/features/zakat/presentation/zakat_state.dart';

void main() {
  group('field setters', () {
    test('setNisabBySilver flips the metal and recomputes the nisab', () {
      final cubit = ZakatCubit();
      addTearDown(cubit.close);

      expect((cubit.state as ZakatReady).nisabBySilver, isTrue);

      cubit.setNisabBySilver(false);
      cubit.setGoldPrice('4000');

      final state = cubit.state as ZakatReady;
      expect(state.nisabBySilver, isFalse);
      expect(state.result.nisabValue, closeTo(87.48 * 4000, 0.001));
    });

    test('the silver nisab values the threshold in silver grams', () {
      final cubit = ZakatCubit();
      addTearDown(cubit.close);

      cubit.setNisabBySilver(true);
      cubit.setSilverPrice('30');

      final state = cubit.state as ZakatReady;
      expect(state.silverPrice, '30');
      expect(state.result.nisabValue, closeTo(612.36 * 30, 0.001));
    });

    test('setDebts stores the text and deducts it from the zakatable', () {
      final cubit = ZakatCubit();
      addTearDown(cubit.close);

      cubit.setCash('400000');
      cubit.setDebts('10000');

      final state = cubit.state as ZakatReady;
      expect(state.debts, '10000');
      expect(state.result.zakatable, closeTo(390000, 0.001));
    });

    test('reaching the nisab makes zakat due at 2.5 percent', () {
      final cubit = ZakatCubit();
      addTearDown(cubit.close);

      cubit.setNisabBySilver(false);
      cubit.setGoldPrice('4000');
      cubit.setCash('100000');
      var state = cubit.state as ZakatReady;
      expect(state.result.due, isFalse);
      expect(state.result.amount, 0);

      cubit.setCash('400000');
      state = cubit.state as ZakatReady;
      expect(state.result.due, isTrue);
      expect(state.result.amount, closeTo(400000 * 0.025, 0.001));
    });

    test('setters on a closed cubit change nothing and never throw', () async {
      final cubit = ZakatCubit();
      cubit.setCash('5000');
      await cubit.close();

      cubit.setCash('9999');
      cubit.setDebts('1');
      cubit.setNisabBySilver(false);

      final state = cubit.state as ZakatReady;
      expect(state.cash, '5000');
      expect(state.debts, '');
      expect(state.nisabBySilver, isTrue);
    });
  });
}
