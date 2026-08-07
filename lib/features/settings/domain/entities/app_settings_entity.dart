import 'package:equatable/equatable.dart';

import '../../../../core/constants/app_constants.dart';

/// Application settings domain entity (Clean Architecture Domain Layer).
class AppSettingsEntity extends Equatable {
  const AppSettingsEntity({
    this.id,
    this.companyName = AppConstants.appName,
    this.logo,
    this.phone,
    this.address,
    this.commercialRegister,
    this.currency = 'EGP',
    this.theme = 'light',
    this.backupPath,
    this.autoBackup = false,
    this.language = 'ar',
  });

  final int? id;
  final String companyName;
  final String? logo;
  final String? phone;
  final String? address;
  final String? commercialRegister;
  final String currency;
  final String theme;
  final String? backupPath;
  final bool autoBackup;
  final String language;

  AppSettingsEntity copyWith({
    int? id,
    String? companyName,
    String? logo,
    String? phone,
    String? address,
    String? commercialRegister,
    String? currency,
    String? theme,
    String? backupPath,
    bool? autoBackup,
    String? language,
  }) {
    return AppSettingsEntity(
      id: id ?? this.id,
      companyName: companyName ?? this.companyName,
      logo: logo ?? this.logo,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      commercialRegister: commercialRegister ?? this.commercialRegister,
      currency: currency ?? this.currency,
      theme: theme ?? this.theme,
      backupPath: backupPath ?? this.backupPath,
      autoBackup: autoBackup ?? this.autoBackup,
      language: language ?? this.language,
    );
  }

  @override
  List<Object?> get props => [
    id,
    companyName,
    logo,
    phone,
    address,
    currency,
    language,
    theme,
    commercialRegister,
  ];
}
