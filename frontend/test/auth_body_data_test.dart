import 'package:flutter_test/flutter_test.dart';
import 'package:macrobuddy/features/auth/body_data_screen.dart';

void main() {
  group('validateBodyData', () {
    test('pide peso y estatura', () {
      expect(
        validateBodyData(
          weight: null,
          height: 170,
          bodyFatText: '',
          bodyFat: null,
        ),
        isNotNull,
      );
    });

    test('la grasa corporal es opcional', () {
      expect(
        validateBodyData(
          weight: 70,
          height: 170,
          bodyFatText: '',
          bodyFat: null,
        ),
        isNull,
      );
    });

    test('rechaza grasa corporal fuera de rango', () {
      expect(
        validateBodyData(
          weight: 70,
          height: 170,
          bodyFatText: '90',
          bodyFat: 90,
        ),
        isNotNull,
      );
    });

    test('acepta coma decimal', () {
      expect(parseDecimal('72,5'), 72.5);
    });
  });
}
