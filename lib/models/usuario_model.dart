class UsuarioModel {
  final int? id;
  final String dniCedula;
  final String apellidoPaterno;
  final String? apellidoMaterno;
  final String nombres;
  final String? telefono;
  final int sectorId;
  final String? createdAt;
  final String? updatedAt;

  UsuarioModel({
    this.id,
    required this.dniCedula,
    required this.apellidoPaterno,
    this.apellidoMaterno,
    required this.nombres,
    this.telefono,
    required this.sectorId,
    this.createdAt,
    this.updatedAt,
  });
  
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'dni_cedula': dniCedula,
      'apellido_paterno': apellidoPaterno,
      'apellido_materno': apellidoMaterno,
      'nombres': nombres,
      'telefono': telefono,
      'sector': sectorId,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
  
  factory UsuarioModel.fromJson(Map<String, dynamic> json) {
    return UsuarioModel(
      id: json['id'],
      dniCedula: json['dni_cedula'] ?? '',
      apellidoPaterno: json['apellido_paterno'] ?? '',
      apellidoMaterno: json['apellido_materno'],
      nombres: json['nombres'] ?? '',
      telefono: json['telefono'],
      sectorId: json['sector'] ?? json['sector_id'] ?? 0,
      createdAt: json['created_at'],
      updatedAt: json['updated_at'],
    );
  }
  
  factory UsuarioModel.fromMap(Map<String, dynamic> map) {
    return UsuarioModel(
      id: map['id'],
      dniCedula: map['dni_cedula'] ?? '',
      apellidoPaterno: map['apellido_paterno'] ?? '',
      apellidoMaterno: map['apellido_materno'],
      nombres: map['nombres'] ?? '',
      telefono: map['telefono'],
      sectorId: map['sector'] ?? 0,
      createdAt: map['created_at'],
      updatedAt: map['updated_at'],
    );
  }
}
