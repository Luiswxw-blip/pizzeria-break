import 'dart:convert';
import 'package:http/http.dart' as http;
import 'models.dart';

/// Cambia la URL al publicar: flutter build web --dart-define=API_URL=https://tu-api.com
const apiBase =
    String.fromEnvironment('API_URL', defaultValue: 'http://127.0.0.1:8000');

class PedidoCreado {
  final int id;
  final int total;
  final String estado;
  final String tipo;
  final int? mesa;

  PedidoCreado({
    required this.id,
    required this.total,
    required this.estado,
    required this.tipo,
    required this.mesa,
  });

  factory PedidoCreado.fromJson(Map<String, dynamic> j) => PedidoCreado(
        id: j['id'] as int,
        total: j['total'] as int,
        estado: j['estado'] as String,
        tipo: j['tipo'] as String,
        mesa: j['mesa'] as int?,
      );
}

dynamic _json(http.Response r) => jsonDecode(utf8.decode(r.bodyBytes));

Future<List<Producto>> cargarMenu() async {
  final r = await http.get(Uri.parse('$apiBase/menu'));
  if (r.statusCode != 200) throw Exception('No se pudo cargar el menú');
  return (_json(r) as List)
      .map((e) => Producto.fromJson(e as Map<String, dynamic>))
      .toList();
}

String _mensajeError(http.Response r) {
  try {
    final detail = _json(r)['detail'];
    if (detail is String) return detail;
    if (detail is List && detail.isNotEmpty) {
      return (detail.first['msg'] ?? 'Datos inválidos').toString();
    }
  } catch (_) {}
  return 'No se pudo enviar el pedido (${r.statusCode})';
}

Future<PedidoCreado> enviarPedido(Map<String, dynamic> body) async {
  final r = await http.post(
    Uri.parse('$apiBase/pedidos'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode(body),
  );
  if (r.statusCode != 201) throw Exception(_mensajeError(r));
  return PedidoCreado.fromJson(_json(r) as Map<String, dynamic>);
}

Future<String> consultarEstado(int id) async {
  final r = await http.get(Uri.parse('$apiBase/pedidos/$id'));
  if (r.statusCode != 200) throw Exception('No se pudo consultar el pedido');
  return (_json(r) as Map<String, dynamic>)['estado'] as String;
}
