class Usuario {
  final int id;
  final String nombre;
  final String correo;
  final String rol;
  final String telefono;
  final String direccion;

  const Usuario({
    this.id = 0,
    required this.nombre,
    required this.correo,
    this.rol = 'cliente',
    this.telefono = '',
    this.direccion = '',
  });

  factory Usuario.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    return Usuario(
      id: id is num ? id.toInt() : int.tryParse('$id') ?? 0,
      nombre: (json['nombre'] ?? '').toString(),
      correo: (json['correo'] ?? '').toString(),
      rol: (json['rol'] ?? 'cliente').toString(),
      telefono: (json['telefono'] ?? '').toString(),
      direccion: (json['direccion'] ?? '').toString(),
    );
  }

  bool get esPersonal => rol == 'admin' || rol == 'operador';

  String get rolTexto => switch (rol) {
        'admin' => 'Administrador',
        'operador' => 'Operador',
        _ => 'Cliente',
      };

  String get iniciales {
    final partes =
        nombre.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (partes.isEmpty) return '?';
    if (partes.length == 1) return partes.first[0].toUpperCase();
    return (partes[0][0] + partes[1][0]).toUpperCase();
  }
}
