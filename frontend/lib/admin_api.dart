import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api.dart' show apiBase;

class DetalleAdmin {
  final String nombre;
  final String tamano;
  final int cantidad;
  final String notas;

  DetalleAdmin({
    required this.nombre,
    required this.tamano,
    required this.cantidad,
    required this.notas,
  });

  factory DetalleAdmin.fromJson(Map<String, dynamic> j) => DetalleAdmin(
        nombre: j['nombre_producto'] as String,
        tamano: j['tamano'] as String,
        cantidad: j['cantidad'] as int,
        notas: (j['notas'] ?? '') as String,
      );
}

class PedidoAdmin {
  final int id;
  final String tipo;
  final int? mesa;
  final String nombreCliente;
  final String telefono;
  final String direccion;
  final String referencia;
  final String notas;
  final String metodoPago;
  final String estado;
  final int total;
  final DateTime creadoEn;
  final List<DetalleAdmin> detalles;

  PedidoAdmin({
    required this.id,
    required this.tipo,
    required this.mesa,
    required this.nombreCliente,
    required this.telefono,
    required this.direccion,
    required this.referencia,
    required this.notas,
    required this.metodoPago,
    required this.estado,
    required this.total,
    required this.creadoEn,
    required this.detalles,
  });

  factory PedidoAdmin.fromJson(Map<String, dynamic> j) => PedidoAdmin(
        id: j['id'] as int,
        tipo: j['tipo'] as String,
        mesa: j['mesa'] as int?,
        nombreCliente: (j['nombre_cliente'] ?? '') as String,
        telefono: (j['telefono'] ?? '') as String,
        direccion: (j['direccion'] ?? '') as String,
        referencia: (j['referencia'] ?? '') as String,
        notas: (j['notas'] ?? '') as String,
        metodoPago: (j['metodo_pago'] ?? '') as String,
        estado: j['estado'] as String,
        total: j['total'] as int,
        creadoEn: DateTime.parse(j['creado_en'] as String),
        detalles: (j['detalles'] as List)
            .map((e) => DetalleAdmin.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class ClaveIncorrecta implements Exception {}

Map<String, String> _headers(String clave) =>
    {'X-Admin-Key': clave, 'Content-Type': 'application/json'};

Future<List<PedidoAdmin>> listarPedidos(String clave) async {
  final r = await http.get(Uri.parse('$apiBase/admin/pedidos'),
      headers: _headers(clave));
  if (r.statusCode == 401) throw ClaveIncorrecta();
  if (r.statusCode != 200) throw Exception('Error ${r.statusCode}');
  return (jsonDecode(utf8.decode(r.bodyBytes)) as List)
      .map((e) => PedidoAdmin.fromJson(e as Map<String, dynamic>))
      .toList();
}

Future<void> cambiarEstado(String clave, int id, String estado) async {
  final r = await http.patch(
    Uri.parse('$apiBase/admin/pedidos/$id/estado'),
    headers: _headers(clave),
    body: jsonEncode({'estado': estado}),
  );
  if (r.statusCode == 401) throw ClaveIncorrecta();
  if (r.statusCode != 200) throw Exception('No se pudo actualizar el pedido');
}
