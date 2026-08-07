import 'package:equatable/equatable.dart';

/// Print template domain entity (Clean Architecture Domain Layer).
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
