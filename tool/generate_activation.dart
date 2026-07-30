import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';

const String _secretSeed = 'am_tech_erp_2024_license_secret';

String generateActivationCode(String requestCode) {
  final cleanCode = requestCode
      .replaceAll('-', '')
      .replaceAll(' ', '')
      .toUpperCase();

  final raw = '$_secretSeed::activate::$cleanCode';
  final hash = sha256.convert(utf8.encode(raw)).toString().toUpperCase();
  final short = hash.substring(0, 16);

  return short
      .replaceAllMapped(
        RegExp(r'.{4}'),
        (match) => '${match.group(0)}-',
      )
      .replaceFirst(RegExp(r'-$'), '');
}

void main(List<String> args) {
  if (args.isEmpty) {
    print('==================================================');
    print('🔑 أداة توليد كود التفعيل (Devixa ERP Activation Generator)');
    print('==================================================');
    stdout.write('أدخل كود الطلب (Request Code): ');
    final input = stdin.readLineSync()?.trim();
    if (input != null && input.isNotEmpty) {
      _generateAndPrint(input);
    } else {
      print('❌ لم يتم إدخال كود الطلب.');
    }
    return;
  }

  final requestCode = args[0].trim();
  _generateAndPrint(requestCode);
}

void _generateAndPrint(String requestCode) {
  final activationCode = generateActivationCode(requestCode);
  print('');
  print('==================================================');
  print('  كود الطلب (Request Code):    $requestCode');
  print('  كود التفعيل (Activation Code): $activationCode');
  print('==================================================');
  print('');
}
