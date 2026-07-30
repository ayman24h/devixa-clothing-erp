import 'package:equatable/equatable.dart';

import '../../../../core/constants/app_constants.dart';

/// إعدادات التطبيق (سجل واحد).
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

/// قالب طباعة.
class PrintTemplateEntity extends Equatable {
  const PrintTemplateEntity({
    this.id,
    required this.name,
    required this.templateKey,
    required this.documentType,
    this.paperSize = 'receipt_80',
    this.customWidth,
    this.customHeight,
    this.margin = 3.0,
    this.isActive = true,
    this.isDefault = false,
    this.settings,
    this.createdBy,
    this.updatedBy,
    this.createdAt,
    this.updatedAt,
  });

  final int? id;
  final String name;
  final String templateKey;
  final String documentType;
  final String paperSize;
  final double? customWidth;
  final double? customHeight;
  final double margin;
  final bool isActive;
  final bool isDefault;
  final String? settings;
  final int? createdBy;
  final int? updatedBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  PrintTemplateEntity copyWith({
    int? id,
    String? name,
    String? templateKey,
    String? documentType,
    String? paperSize,
    double? customWidth,
    double? customHeight,
    double? margin,
    bool? isActive,
    bool? isDefault,
    String? settings,
    int? createdBy,
    int? updatedBy,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PrintTemplateEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      templateKey: templateKey ?? this.templateKey,
      documentType: documentType ?? this.documentType,
      paperSize: paperSize ?? this.paperSize,
      customWidth: customWidth ?? this.customWidth,
      customHeight: customHeight ?? this.customHeight,
      margin: margin ?? this.margin,
      isActive: isActive ?? this.isActive,
      isDefault: isDefault ?? this.isDefault,
      settings: settings ?? this.settings,
      createdBy: createdBy ?? this.createdBy,
      updatedBy: updatedBy ?? this.updatedBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [id, templateKey, documentType, isDefault];
}

/// قالب باركود.
class BarcodeTemplateEntity extends Equatable {
  const BarcodeTemplateEntity({
    this.id,
    required this.printTemplateId,
    required this.name,
    required this.width,
    required this.height,
    this.barcodeType = 'code128',
    this.fontSize = 7,
    this.margin = 1.5,
    this.showProductName = true,
    this.showBarcodeNumber = true,
    this.showPrice = true,
    this.isActive = true,
    this.createdBy,
    this.updatedBy,
    this.createdAt,
    this.updatedAt,
  });

  final int? id;
  final int printTemplateId;
  final String name;
  final double width;
  final double height;
  final String barcodeType;
  final int fontSize;
  final double margin;
  final bool showProductName;
  final bool showBarcodeNumber;
  final bool showPrice;
  final bool isActive;
  final int? createdBy;
  final int? updatedBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  BarcodeTemplateEntity copyWith({
    int? id,
    int? printTemplateId,
    String? name,
    double? width,
    double? height,
    String? barcodeType,
    int? fontSize,
    double? margin,
    bool? showProductName,
    bool? showBarcodeNumber,
    bool? showPrice,
    bool? isActive,
    int? createdBy,
    int? updatedBy,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return BarcodeTemplateEntity(
      id: id ?? this.id,
      printTemplateId: printTemplateId ?? this.printTemplateId,
      name: name ?? this.name,
      width: width ?? this.width,
      height: height ?? this.height,
      barcodeType: barcodeType ?? this.barcodeType,
      fontSize: fontSize ?? this.fontSize,
      margin: margin ?? this.margin,
      showProductName: showProductName ?? this.showProductName,
      showBarcodeNumber: showBarcodeNumber ?? this.showBarcodeNumber,
      showPrice: showPrice ?? this.showPrice,
      isActive: isActive ?? this.isActive,
      createdBy: createdBy ?? this.createdBy,
      updatedBy: updatedBy ?? this.updatedBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [id, printTemplateId, name, width, height];
}

/// سجل نسخة احتياطية.
class BackupEntity extends Equatable {
  const BackupEntity({
    this.id,
    required this.name,
    required this.path,
    this.size = 0,
    this.createdBy,
    this.createdAt,
    this.status = 'completed',
  });

  final int? id;
  final String name;
  final String path;
  final int size;
  final int? createdBy;
  final DateTime? createdAt;
  final String status;

  @override
  List<Object?> get props => [id, name, path, createdAt];
}
