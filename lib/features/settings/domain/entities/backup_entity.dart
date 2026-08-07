import 'package:equatable/equatable.dart';

/// Backup metadata domain entity (Clean Architecture Domain Layer).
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
