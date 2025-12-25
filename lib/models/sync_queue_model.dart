class SyncQueueModel {
  final int? id;
  final String tableName;
  final String operation; 
  final int recordId;
  final String payload; 
  final String status; 
  final int attempts;
  final DateTime createdAt;
  final DateTime? syncedAt;

  SyncQueueModel({
    this.id,
    required this.tableName,
    required this.operation,
    required this.recordId,
    required this.payload,
    this.status = 'pending',
    this.attempts = 0,
    required this.createdAt,
    this.syncedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'table_name': tableName,
      'operation': operation,
      'record_id': recordId,
      'payload': payload,
      'status': status,
      'attempts': attempts,
      'created_at': createdAt.toIso8601String(),
      'synced_at': syncedAt?.toIso8601String(),
    };
  }

  factory SyncQueueModel.fromMap(Map<String, dynamic> map) {
    return SyncQueueModel(
      id: map['id'],
      tableName: map['table_name'],
      operation: map['operation'],
      recordId: map['record_id'],
      payload: map['payload'],
      status: map['status'] ?? 'pending',
      attempts: map['attempts'] ?? 0,
      createdAt: DateTime.parse(map['created_at']),
      syncedAt:
          map['synced_at'] != null ? DateTime.parse(map['synced_at']) : null,
    );
  }
}
