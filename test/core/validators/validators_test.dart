import 'package:flutter_test/flutter_test.dart';
import 'package:devixa_erp_system/core/validators/validators.dart';

void main() {
  group('Validators.required', () {
    test('returns null for valid non-empty value', () {
      expect(Validators.required('hello'), isNull);
    });

    test('returns error message for empty string', () {
      final result = Validators.required('');
      expect(result, isNotNull);
      expect(result, contains('مطلوب'));
    });

    test('returns error message for whitespace-only string', () {
      final result = Validators.required('   ');
      expect(result, isNotNull);
      expect(result, contains('مطلوب'));
    });

    test('returns error message for null value', () {
      final result = Validators.required(null);
      expect(result, isNotNull);
      expect(result, contains('مطلوب'));
    });

    test('uses custom field name in error message', () {
      final result = Validators.required('', field: 'اسم الشركة');
      expect(result, isNotNull);
      expect(result, contains('اسم الشركة'));
    });

    test(
      'returns null for value with leading/trailing spaces but non-empty content',
      () {
        expect(Validators.required('  hello  '), isNull);
      },
    );
  });

  group('Validators.egyptPhone', () {
    test('returns null for valid Egyptian phone number starting with 010', () {
      expect(Validators.egyptPhone('01012345678'), isNull);
    });

    test('returns null for valid Egyptian phone number starting with 011', () {
      expect(Validators.egyptPhone('01112345678'), isNull);
    });

    test('returns null for valid Egyptian phone number starting with 012', () {
      expect(Validators.egyptPhone('01212345678'), isNull);
    });

    test('returns null for valid Egyptian phone number starting with 015', () {
      expect(Validators.egyptPhone('01512345678'), isNull);
    });

    test(
      'returns null for phone with spaces or dashes (strips non-digits)',
      () {
        expect(Validators.egyptPhone('010-123-45678'), isNull);
      },
    );

    test('returns error for empty value', () {
      final result = Validators.egyptPhone('');
      expect(result, isNotNull);
      expect(result, contains('مطلوب'));
    });

    test('returns error for null value', () {
      final result = Validators.egyptPhone(null);
      expect(result, isNotNull);
      expect(result, contains('مطلوب'));
    });

    test('returns error for phone not starting with 01', () {
      final result = Validators.egyptPhone('02012345678');
      expect(result, isNotNull);
    });

    test('returns error for phone with less than 11 digits', () {
      final result = Validators.egyptPhone('0101234567');
      expect(result, isNotNull);
    });

    test('returns error for phone with more than 11 digits', () {
      final result = Validators.egyptPhone('010123456789');
      expect(result, isNotNull);
    });

    test('returns error for phone starting with 013 (invalid prefix)', () {
      final result = Validators.egyptPhone('01312345678');
      expect(result, isNotNull);
    });
  });

  group('Validators.nationalId', () {
    test('returns null for valid 14-digit national ID', () {
      expect(Validators.nationalId('29001011234567'), isNull);
    });

    test('returns null for empty value (optional field)', () {
      expect(Validators.nationalId(''), isNull);
    });

    test('returns null for null value (optional field)', () {
      expect(Validators.nationalId(null), isNull);
    });

    test('returns error for national ID with less than 14 digits', () {
      final result = Validators.nationalId('1234567890');
      expect(result, isNotNull);
      expect(result, contains('14'));
    });

    test('returns error for national ID with more than 14 digits', () {
      final result = Validators.nationalId('123456789012345');
      expect(result, isNotNull);
      expect(result, contains('14'));
    });

    test('strips non-digit characters before validation', () {
      expect(Validators.nationalId('2900101-1234567'), isNull);
    });
  });

  group('Validators.positiveNumber', () {
    test('returns null for valid positive number', () {
      expect(Validators.positiveNumber('100'), isNull);
    });

    test('returns null for zero', () {
      expect(Validators.positiveNumber('0'), isNull);
    });

    test('returns null for decimal number', () {
      expect(Validators.positiveNumber('99.99'), isNull);
    });

    test('returns error for empty value', () {
      final result = Validators.positiveNumber('');
      expect(result, isNotNull);
      expect(result, contains('مطلوبة'));
    });

    test('returns error for null value', () {
      final result = Validators.positiveNumber(null);
      expect(result, isNotNull);
      expect(result, contains('مطلوبة'));
    });

    test('returns error for non-numeric string', () {
      final result = Validators.positiveNumber('abc');
      expect(result, isNotNull);
      expect(result, contains('رقم'));
    });

    test('returns error for negative number', () {
      final result = Validators.positiveNumber('-50');
      expect(result, isNotNull);
      expect(result, contains('سالبة'));
    });

    test('uses custom field name in error messages', () {
      final result = Validators.positiveNumber('', field: 'السعر');
      expect(result, isNotNull);
      expect(result, contains('السعر'));
    });
  });

  group('Validators.minLength', () {
    test('returns null for value meeting minimum length', () {
      expect(Validators.minLength('hello', 5), isNull);
    });

    test('returns null for value exceeding minimum length', () {
      expect(Validators.minLength('hello world', 5), isNull);
    });

    test('returns error for value shorter than minimum', () {
      final result = Validators.minLength('hi', 5);
      expect(result, isNotNull);
      expect(result, contains('5'));
    });

    test('returns error for null value', () {
      final result = Validators.minLength(null, 3);
      expect(result, isNotNull);
      expect(result, contains('3'));
    });

    test('returns error for empty string when min > 0', () {
      final result = Validators.minLength('', 1);
      expect(result, isNotNull);
    });

    test('uses custom field name in error message', () {
      final result = Validators.minLength('ab', 5, field: 'كلمة المرور');
      expect(result, isNotNull);
      expect(result, contains('كلمة المرور'));
    });

    test('returns null when value length exactly equals min', () {
      expect(Validators.minLength('abc', 3), isNull);
    });
  });
}
