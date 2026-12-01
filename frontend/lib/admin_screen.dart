import 'dart:async';
import 'package:flutter/material.dart';
import 'admin_api.dart';
import 'ingresos_screen.dart';
import 'models.dart' show peso;

const _rojo = Color(0xFFC8102E);

String _hora(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return '$h:$m ${d.hour < 12 ? 'a. m.' : 'p. m.'}';
}

String _hace(DateTime d) {
  final m = DateTime.now().difference(d).inMinutes;
  if (m < 1) return 'ahora';
  if (m < 60) return 'hace $m min';
  return 'hace ${m ~/ 60} h';
}

// ---------------------------------------------------------------- Login

class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final _clave = TextEditingController();
  bool _entrando = false;
  String? _error;

  @override
  void dispose() {
    _clave.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    final clave = _clave.text.trim();
    if (clave.isEmpty) return;
    setState(() {
      _entrando = true;
      _error = null;
    });
    try {
      await listarPedidos(clave); // si la clave es mala, lanza ClaveIncorrecta
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => KitchenScreen(clave: clave)),
      );
    } on ClaveIncorrecta {
      setState(() => _error = 'Clave incorrecta');
    } catch (_) {
      setState(() => _error = 'No se pudo conectar con el servidor');
    } finally {
      if (mounted) setState(() => _entrando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cocina · Break')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Ingresa la clave de administrador',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _clave,
                    obscureText: true,
                    onSubmitted: (_) => _entrar(),
                    decoration: InputDecoration(
                      labelText: 'Clave',
                      errorText: _error,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _entrando ? null : _entrar,
                    child: _entrando
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Entrar'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- Cocina

class KitchenScreen extends StatefulWidget {
  const KitchenScreen({super.key, required this.clave});
  final String clave;

  @override
  State<KitchenScreen> createState() => _KitchenScreenState();
}

class _KitchenScreenState extends State<KitchenScreen> {
  static const _activos = ['recibido', 'preparando', 'listo'];

  List<PedidoAdmin> _pedidos = [];
  final Set<int> _vistos = {};
  final Set<int> _ocupados = {};
  bool _primeraCarga = true;
  String? _error;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _cargar();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _cargar());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _salir() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const AdminLoginScreen()),
    );
  }

  Future<void> _cargar() async {
    try {
      final lista = await listarPedidos(widget.clave);
      if (!mounted) return;
      final nuevos = lista
          .where((p) => p.estado == 'recibido' && !_vistos.contains(p.id))
          .toList();
      setState(() {
        _pedidos = lista;
        _error = null;
        _primeraCarga = false;
      });
      final eraPrimera = _vistos.isEmpty;
      _vistos.addAll(lista.map((p) => p.id));
      if (!eraPrimera && nuevos.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(nuevos.length == 1
              ? 'Nuevo pedido #${nuevos.first.id}'
              : '${nuevos.length} pedidos nuevos'),
        ));
      }
    } on ClaveIncorrecta {
      if (mounted) _salir();
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Sin conexión con el servidor. Reintentando...';
          _primeraCarga = false;
        });
      }
    }
  }

  Future<void> _cambiar(PedidoAdmin p, String estado) async {
    setState(() => _ocupados.add(p.id));
    try {
      await cambiarEstado(widget.clave, p.id, estado);
      await _cargar();
    } on ClaveIncorrecta {
      if (mounted) _salir();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo actualizar el pedido')),
        );
      }
    } finally {
      if (mounted) setState(() => _ocupados.remove(p.id));
    }
  }

  Future<void> _cancelar(PedidoAdmin p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('¿Cancelar el pedido #${p.id}?'),
        content: const Text('El pedido dejará de contarse en los ingresos.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('No')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Sí, cancelar')),
        ],
      ),
    );
    if (ok == true) await _cambiar(p, 'cancelado');
  }

  @override
  Widget build(BuildContext context) {
    final activos = _pedidos.where((p) => _activos.contains(p.estado)).toList()
      ..sort((a, b) => a.creadoEn.compareTo(b.creadoEn)); // el más viejo primero
    final historial =
        _pedidos.where((p) => !_activos.contains(p.estado)).toList();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Cocina · Break',
              style: TextStyle(fontWeight: FontWeight.w800)),
          actions: [
            IconButton(
                tooltip: 'Ingresos',
                onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => IngresosScreen(clave: widget.clave)),
                    ),
                icon: const Icon(Icons.bar_chart)),
            IconButton(
                tooltip: 'Actualizar',
                onPressed: _cargar,
                icon: const Icon(Icons.refresh)),
            IconButton(
                tooltip: 'Salir', onPressed: _salir, icon: const Icon(Icons.logout)),
          ],
          bottom: TabBar(tabs: [
            Tab(text: 'Activos (${activos.length})'),
            const Tab(text: 'Historial'),
          ]),
        ),
        body: _primeraCarga
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  if (_error != null)
                    Container(
                      width: double.infinity,
                      color: Colors.black87,
                      padding: const EdgeInsets.all(8),
                      child: Text(_error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white)),
                    ),
                  Expanded(
                    child: TabBarView(children: [
                      _listaActivos(activos),
                      _listaHistorial(historial),
                    ]),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _listaActivos(List<PedidoAdmin> activos) {
    if (activos.isEmpty) {
      return const Center(
        child: Text('No hay pedidos pendientes',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: activos.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final p = activos[i];
        return _PedidoCard(
          pedido: p,
          ocupado: _ocupados.contains(p.id),
          onAvanzar: () => _cambiar(p, _PedidoCard.siguiente[p.estado]!),
          onCancelar: () => _cancelar(p),
        );
      },
    );
  }

  Widget _listaHistorial(List<PedidoAdmin> historial) {
    if (historial.isEmpty) {
      return const Center(child: Text('Aún no hay pedidos en el historial'));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: historial.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final p = historial[i];
        return Card(
          child: ListTile(
            title: Text(
                '#${p.id} · ${p.tipo == 'local' ? 'Mesa ${p.mesa}' : 'Domicilio'} · ${peso(p.total)}'),
            subtitle: Text('${p.estado} · ${_hora(p.creadoEn)}'),
          ),
        );
      },
    );
  }
}

class _PedidoCard extends StatelessWidget {
  const _PedidoCard({
    required this.pedido,
    required this.ocupado,
    required this.onAvanzar,
    required this.onCancelar,
  });

  final PedidoAdmin pedido;
  final bool ocupado;
  final VoidCallback onAvanzar;
  final VoidCallback onCancelar;

  static const siguiente = {
    'recibido': 'preparando',
    'preparando': 'listo',
    'listo': 'entregado',
  };
  static const _accion = {
    'recibido': 'Empezar a preparar',
    'preparando': 'Marcar listo',
    'listo': 'Marcar entregado',
  };

  Color get _color {
    switch (pedido.estado) {
      case 'recibido':
        return _rojo;
      case 'preparando':
        return Colors.orange;
      default:
        return Colors.green;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = pedido;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: _color, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('#${p.id}',
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(width: 10),
                Chip(
                  label: Text(p.tipo == 'local' ? 'Mesa ${p.mesa}' : 'Domicilio'),
                  visualDensity: VisualDensity.compact,
                ),
                const Spacer(),
                Text('${_hora(p.creadoEn)} · ${_hace(p.creadoEn)}'),
              ],
            ),
            const Divider(),
            for (final d in p.detalles) ...[
              Text(
                '${d.cantidad} × ${d.nombre}${d.tamano == 'unico' ? '' : ' (${d.tamano})'}',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              if (d.notas.isNotEmpty)
                Text('   Nota: ${d.notas}',
                    style: const TextStyle(fontStyle: FontStyle.italic)),
            ],
            if (p.notas.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Notas del pedido: ${p.notas}',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
            if (p.tipo == 'domicilio') ...[
              const Divider(),
              Text('${p.nombreCliente} · ${p.telefono}'),
              Text(p.direccion),
              if (p.referencia.isNotEmpty) Text('Ref: ${p.referencia}'),
            ],
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Pago: ${p.metodoPago}'),
                Text(peso(p.total),
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w800)),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: ocupado ? null : onAvanzar,
                    child: Text(_accion[p.estado] ?? 'Avanzar'),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: ocupado ? null : onCancelar,
                  child: const Text('Cancelar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
