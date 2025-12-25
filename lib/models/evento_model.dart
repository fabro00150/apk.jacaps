class EventoModel {
  final int? id;
  final String nombre;
  final DateTime fecha;
  final String lugar;
  final String descripcion;
  final String? createdAt;
  final String? updatedAt;

  EventoModel({
    this.id,
    required this.nombre,
    required this.fecha,
    required this.lugar,
    required this.descripcion,
    this.createdAt,
    this.updatedAt,
  });

  factory EventoModel.fromJson(Map<String, dynamic> json) {
    return EventoModel(
      id: json['id'],
      nombre: json['nombre'] ?? '',
      fecha:
          json['fecha'] != null
              ? DateTime.parse(json['fecha'])
              : DateTime.now(),
      lugar: json['lugar'] ?? '',
      descripcion: json['descripcion'] ?? '',
      createdAt: json['created_at'],
      updatedAt: json['updated_at'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nombre': nombre,
      'fecha': fecha.toIso8601String(),
      'lugar': lugar,
      'descripcion': descripcion,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory EventoModel.fromMap(Map<String, dynamic> map) {
    return EventoModel(
      id: map['id'],
      nombre: map['nombre'] ?? '',
      fecha:
          map['fecha'] != null ? DateTime.parse(map['fecha']) : DateTime.now(),
      lugar: map['lugar'] ?? '',
      descripcion: map['descripcion'] ?? '',
      createdAt: map['created_at'],
      updatedAt: map['updated_at'],
    );
  }
}
