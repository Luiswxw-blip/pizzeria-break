import 'package:flutter/material.dart';
import 'api.dart';
import 'models.dart';

class ConfirmationScreen extends StatefulWidget {
  const ConfirmationScreen({super.key, required this.pedido});
  final PedidoCreado pedido;

  @override
  State<ConfirmationScreen> createState() => _ConfirmationScreenState();
}

class _ConfirmationScreenState extends State<ConfirmationScreen> {
  late String _estado = widget.pedido.estado;
  bool _cargando = false;

  static const _textos = {
    'recibido': 'Recibimos tu pedido',
    'preparando': 'Estamos preparando tu pedido',
    'listo': 'Tu pedido está listo',
    'entregado': 'Pedido entregado',
    'cancelado': 'Pedido cancelado',
  };

  Future<void> _actualizar() async {
    setState(() => _cargando = true);
    try {
      final e = await consultarEstado(widget.pedido.id);
      if (mounted) setState(() => _estado = e);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo actualizar el estado')),
        );
      }
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.pedido;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pedido enviado'),
        automaticallyImplyLeading: false,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.check_circle, size: 64, color: Colors.green),
                  const SizedBox(height: 12),
                  Text('Pedido #${p.id}',
                      style: const TextStyle(
                          fontSize: 24, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(_textos[_estado] ?? _estado,
                      style: const TextStyle(fontSize: 16)),
                  const SizedBox(height: 12),
                  Text(
                    p.tipo == 'local'
                        ? 'Mesa ${p.mesa}'
                        : 'Domicilio (el costo ya está en el total)',
                  ),
                  const SizedBox(height: 4),
                  Text('Total: ${peso(p.total)}',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 20),
                  OutlinedButton(
                    onPressed: _cargando ? null : _actualizar,
                    child: Text(_cargando ? 'Actualizando...' : 'Ver estado del pedido'),
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: () =>
                        Navigator.of(context).popUntil((r) => r.isFirst),
                    child: const Text('Hacer otro pedido'),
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
