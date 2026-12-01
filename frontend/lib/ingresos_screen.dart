import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'admin_api.dart' show ClaveIncorrecta;
import 'api.dart' show apiBase;
import 'models.dart' show peso;

String _fechaApi(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String _fechaCorta(String iso) {
  final p = iso.split('-'); // yyyy-MM-dd
  return p.length == 3 ? '${p[2]}/${p[1]}' : iso;
}

Future<Map<String, dynamic>> cargarIngresos(
    String clave, DateTime desde, DateTime hasta) async {
  final uri = Uri.parse(
      '$apiBase/admin/ingresos?desde=${_fechaApi(desde)}&hasta=${_fechaApi(hasta)}');
  final r = await http.get(uri, headers: {'X-Admin-Key': clave});
  if (r.statusCode == 401) throw ClaveIncorrecta();
  if (r.statusCode != 200) throw Exception('Error ${r.statusCode}');
  return jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
}

class IngresosScreen extends StatefulWidget {
  const IngresosScreen({super.key, required this.clave});
  final String clave;

  @override
  State<IngresosScreen> createState() => _IngresosScreenState();
}

class _IngresosScreenState extends State<IngresosScreen> {
  String _rango = 'hoy'; // hoy | 7 | 30 | custom
  DateTimeRange? _custom;
  Map<String, dynamic>? _datos;
  String? _error;
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  DateTimeRange _periodo() {
    final ahora = DateTime.now();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    switch (_rango) {
      case '7':
        return DateTimeRange(
            start: hoy.subtract(const Duration(days: 6)), end: hoy);
      case '30':
        return DateTimeRange(
            start: hoy.subtract(const Duration(days: 29)), end: hoy);
      case 'custom':
        return _custom ?? DateTimeRange(start: hoy, end: hoy);
      default:
        return DateTimeRange(start: hoy, end: hoy);
    }
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    final p = _periodo();
    try {
      final d = await cargarIngresos(widget.clave, p.start, p.end);
      if (mounted) setState(() => _datos = d);
    } on ClaveIncorrecta {
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) setState(() => _error = 'No se pudieron cargar los ingresos');
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _elegirFechas() async {
    final ahora = DateTime.now();
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: DateTime(ahora.year, ahora.month, ahora.day),
      initialDateRange: _custom,
    );
    if (r != null) {
      setState(() {
        _custom = r;
        _rango = 'custom';
      });
      _cargar();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _periodo();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ingresos · Break',
            style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
              tooltip: 'Actualizar',
              onPressed: _cargar,
              icon: const Icon(Icons.refresh)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  SegmentedButton<String>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: 'hoy', label: Text('Hoy')),
                      ButtonSegment(value: '7', label: Text('7 días')),
                      ButtonSegment(value: '30', label: Text('30 días')),
                      ButtonSegment(value: 'custom', label: Text('Rango')),
                    ],
                    selected: {_rango},
                    onSelectionChanged: (s) {
                      if (s.first == 'custom') {
                        _elegirFechas();
                      } else {
                        setState(() => _rango = s.first);
                        _cargar();
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(p.start == p.end
                          ? _fechaCorta(_fechaApi(p.start))
                          : '${_fechaCorta(_fechaApi(p.start))} → ${_fechaCorta(_fechaApi(p.end))}'),
                      if (_rango == 'custom')
                        TextButton(
                            onPressed: _elegirFechas,
                            child: const Text('Cambiar fechas')),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (_cargando && _datos == null)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(_error!),
                    const SizedBox(height: 8),
                    FilledButton(
                        onPressed: _cargar, child: const Text('Reintentar')),
                  ],
                ),
              ),
            )
          else if (_datos != null)
            ..._contenido(_datos!),
        ],
      ),
    );
  }

  List<Widget> _contenido(Map<String, dynamic> d) {
    final total = d['total_ingresos'] as int;
    final pedidos = d['total_pedidos'] as int;
    final porTipo = (d['por_tipo'] as List).cast<Map<String, dynamic>>();
    final porDia = (d['por_dia'] as List).cast<Map<String, dynamic>>();
    final top = (d['mas_vendidos'] as List).cast<Map<String, dynamic>>();

    if (pedidos == 0) {
      return [
        const Card(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('Sin ventas en este periodo')),
          ),
        ),
      ];
    }

    final promedio = (total / pedidos).round();
    final maxDia = porDia.fold<int>(
        1, (m, e) => (e['ingresos'] as int) > m ? e['ingresos'] as int : m);

    return [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(child: _Dato('Ingresos', peso(total), grande: true)),
              Expanded(child: _Dato('Pedidos', '$pedidos')),
              Expanded(child: _Dato('Ticket promedio', peso(promedio))),
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),
      _Seccion(
        'Por tipo de pedido',
        [
          for (final t in porTipo)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(t['tipo'] == 'local' ? 'En el local' : 'Domicilio',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text('${peso(t['ingresos'] as int)} · ${t['pedidos']} pedidos'),
                    ],
                  ),
                  const SizedBox(height: 4),
                  LinearProgressIndicator(
                    value: total == 0 ? 0 : (t['ingresos'] as int) / total,
                    minHeight: 10,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ],
              ),
            ),
        ],
      ),
      const SizedBox(height: 12),
      _Seccion(
        'Ventas por día',
        [
          for (final dia in porDia)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  SizedBox(
                      width: 48, child: Text(_fechaCorta(dia['fecha'] as String))),
                  Expanded(
                    child: LinearProgressIndicator(
                      value: (dia['ingresos'] as int) / maxDia,
                      minHeight: 14,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 84,
                    child: Text(peso(dia['ingresos'] as int),
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
        ],
      ),
      const SizedBox(height: 12),
      _Seccion(
        'Más vendidos',
        [
          for (var i = 0; i < top.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  SizedBox(
                      width: 28,
                      child: Text('${i + 1}.',
                          style: const TextStyle(fontWeight: FontWeight.w800))),
                  Expanded(
                    child: Text(
                        '${top[i]['producto']}${top[i]['tamano'] == 'unico' ? '' : ' (${top[i]['tamano']})'}'),
                  ),
                  Text('${top[i]['unidades']} uds',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ],
              ),
            ),
        ],
      ),
      const SizedBox(height: 24),
    ];
  }
}

class _Dato extends StatelessWidget {
  const _Dato(this.titulo, this.valor, {this.grande = false});
  final String titulo;
  final String valor;
  final bool grande;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(titulo, style: const TextStyle(fontSize: 12)),
        const SizedBox(height: 4),
        Text(valor,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: grande ? 20 : 16, fontWeight: FontWeight.w800)),
      ],
    );
  }
}

class _Seccion extends StatelessWidget {
  const _Seccion(this.titulo, this.hijos);
  final String titulo;
  final List<Widget> hijos;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titulo,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            ...hijos,
          ],
        ),
      ),
    );
  }
}
