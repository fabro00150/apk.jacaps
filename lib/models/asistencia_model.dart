class AsistenciaModel {
  final int? id;
  final int usuario;
  final int evento; 
  final bool asistio;
  final DateTime fechaHora;
  final String? createdAt;
  final String? updatedAt;

  AsistenciaModel({
    this.id,
    required this.usuario,
    required this.evento,
    required this.asistio,
    required this.fechaHora,
    this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'usuario': usuario,
      'evento': evento,
      'asistio': asistio,
      'fecha_hora': fechaHora.toIso8601String(),
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory AsistenciaModel.fromJson(Map<String, dynamic> json) {
    return AsistenciaModel(
      id: json['id'],
      usuario: json['usuario'] ?? 0,
      evento: json['evento'] ?? 0,
      asistio:
          (json['asistio'] ?? 0) == 1 || (json['asistio'] ?? false) == true,
      fechaHora:
          json['fecha_hora'] != null
              ? DateTime.parse(json['fecha_hora'])
              : DateTime.now(),
      createdAt: json['created_at'],
      updatedAt: json['updated_at'],
    );
  }

  factory AsistenciaModel.fromMap(Map<String, dynamic> map) {
    return AsistenciaModel(
      id: map['id'],
      usuario: map['usuario'] ?? 0,
      evento: map['evento'] ?? 0,
      asistio: (map['asistio'] ?? 0) == 1 || (map['asistio'] ?? false) == true,
      fechaHora:
          map['fecha_hora'] != null
              ? DateTime.parse(map['fecha_hora'])
              : DateTime.now(),
      createdAt: map['created_at'],
      updatedAt: map['updated_at'],
    );
  }

  AsistenciaModel copyWith({
    int? id,
    int? usuario,
    int? evento,
    bool? asistio,
    DateTime? fechaHora,
    String? createdAt,
    String? updatedAt,
  }) {
    return AsistenciaModel(
      id: id ?? this.id,
      usuario: usuario ?? this.usuario,
      evento: evento ?? this.evento,
      asistio: asistio ?? this.asistio,
      fechaHora: fechaHora ?? this.fechaHora,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
