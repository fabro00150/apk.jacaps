class LecturaModel {
  final int? id;
  final int consumo;
  final int mes;
  final int anio;
  final int usuarioId;
  final String? createdAt;
  final String? updatedAt;
  final String? fotoPath; 

  LecturaModel({
    this.id,
    required this.consumo,
    required this.mes,
    required this.anio,
    required this.usuarioId,
    this.createdAt,
    this.updatedAt,
    this.fotoPath,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'consumo': consumo,
      'mes': mes,
      'anio': anio,
      'usuario': usuarioId,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'foto_path': fotoPath, 
    };
  }

  factory LecturaModel.fromJson(Map<String, dynamic> json) {
    return LecturaModel(
      id: json['id'],
      consumo: json['consumo'] ?? 0,
      mes: json['mes'] ?? 1,
      anio: json['anio'] ?? 2025,
      usuarioId: json['usuario'] ?? json['usuario_id'] ?? 0,
      createdAt: json['created_at'],
      updatedAt: json['updated_at'],
      fotoPath: json['foto_path'],
    );
  }

  factory LecturaModel.fromMap(Map<String, dynamic> map) {
    return LecturaModel(
      id: map['id'],
      consumo: map['consumo'] ?? 0,
      mes: map['mes'] ?? 1,
      anio: map['anio'] ?? 2025,
      usuarioId: map['usuario'] ?? 0,
      createdAt: map['created_at'],
      updatedAt: map['updated_at'],
      fotoPath: map['foto_path'],
    );
  }
}
