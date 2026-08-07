import 'package:equatable/equatable.dart';

/// Barcode label template domain entity (Clean Architecture Domain Layer).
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
