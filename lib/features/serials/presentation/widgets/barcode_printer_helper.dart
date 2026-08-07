import 'package:flutter/material.dart';

import '../../../../app/app_initializer.dart';
import '../../../../core/printing/manager/print_manager.dart';
import '../../../../core/printing/print_data_models.dart';
import '../../../../core/printing/printer/print_types.dart';
import '../../../settings/domain/entities/settings_entities.dart';

/// Helper function to print barcode labels for a list of serial items.
Future<void> printBarcodesFor(
  List<({String serial, String product})> items, [
  BuildContext? context,
  AppSettingsEntity? appSettings,
]) async {
  if (items.isEmpty) return;
  final labels = items
      .map(
        (it) => BarcodeLabelData(
          productName: it.product,
          barcode: it.serial,
          serialNumber: it.serial,
          companyName: appSettings?.companyName,
        ),
      )
      .toList();
  final manager = sl<PrintManager>();
  final result = await manager.printLabels(
    labels,
    context: context,
    appSettings: appSettings,
  );
  if (!result.success && context == null) {
    await manager.printLabels(labels, destination: PrintDestination.share);
  }
}
