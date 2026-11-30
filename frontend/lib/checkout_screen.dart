import 'package:flutter/material.dart';
import 'api.dart';
import 'cart.dart';
import 'confirmation_screen.dart';
import 'models.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key, this.mesa});
  final int? mesa; // viene del QR (?mesa=5)

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _form = GlobalKey<FormState>();
  late String _tipo = widget.mesa != null ? 'local' : 'domicilio';
  String _pago = 'efectivo';
  late final _mesa = TextEditingController(text: widget.mesa?.toString() ?? '');
  final _nombre = TextEditingController();
  final _telefono = TextEditingController();
  final _direccion = TextEditingController();
  final _referencia = TextEditingController();
  final _notas = TextEditingController();
  bool _enviando = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_mesa, _nombre, _telefono, _direccion, _referencia, _notas]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _obligatorio(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Este dato es obligatorio' : null;

  Future<void> _enviar() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      final body = {
        'tipo': _tipo,
        if (_tipo == 'local') 'mesa': int.parse(_mesa.text.trim()),
        'nombre_cliente': _nombre.text.trim(),
        'telefono': _telefono.text.trim(),
        'direccion': _direccion.text.trim(),
        'referencia': _referencia.text.trim(),
        'notas': _notas.text.trim(),
        'metodo_pago': _pago,
        'items': cart.lineas
            .map((l) => {
                  'producto_id': l.producto.id,
                  'tamano': l.tamano,
                  'cantidad': l.cantidad,
                  'notas': l.notas,
                })
            .toList(),
      };
      final pedido = await enviarPedido(body);
      cart.vaciar();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => ConfirmationScreen(pedido: pedido)),
        (route) => route.isFirst,
      );
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tu pedido')),
      body: ListenableBuilder(
        listenable: cart,
        builder: (context, _) {
          if (cart.lineas.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Tu pedido está vacío'),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Volver al menú'),
                  ),
                ],
              ),
            );
          }
          return Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        for (final l in cart.lineas)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(l.producto.nombre),
                            subtitle: Text([
                              if (l.tamano != 'unico') l.tamano,
                              if (l.notas.isNotEmpty) l.notas,
                              peso(l.precioUnitario),
                            ].join(' · ')),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  onPressed: () => cart.cambiarCantidad(l, -1),
                                  icon: const Icon(Icons.remove_circle_outline),
                                ),
                                Text('${l.cantidad}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700)),
                                IconButton(
                                  onPressed: l.cantidad < 20
                                      ? () => cart.cambiarCantidad(l, 1)
                                      : null,
                                  icon: const Icon(Icons.add_circle_outline),
                                ),
                              ],
                            ),
                          ),
                        const Divider(),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Subtotal',
                                style: TextStyle(fontWeight: FontWeight.w700)),
                            Text(peso(cart.total),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800, fontSize: 16)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SegmentedButton<String>(
                          segments: const [
                            ButtonSegment(
                                value: 'local',
                                icon: Icon(Icons.table_restaurant),
                                label: Text('En el local')),
                            ButtonSegment(
                                value: 'domicilio',
                                icon: Icon(Icons.delivery_dining),
                                label: Text('Domicilio')),
                          ],
                          selected: {_tipo},
                          onSelectionChanged: (s) =>
                              setState(() => _tipo = s.first),
                        ),
                        const SizedBox(height: 16),
                        if (_tipo == 'local')
                          TextFormField(
                            controller: _mesa,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Número de mesa',
                                border: OutlineInputBorder()),
                            validator: (v) {
                              final n = int.tryParse((v ?? '').trim());
                              if (n == null || n < 1 || n > 99) {
                                return 'Escribe el número de tu mesa';
                              }
                              return null;
                            },
                          )
                        else ...[
                          TextFormField(
                            controller: _nombre,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                                labelText: 'Nombre',
                                border: OutlineInputBorder()),
                            validator: _obligatorio,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _telefono,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                                labelText: 'Teléfono',
                                border: OutlineInputBorder()),
                            validator: _obligatorio,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _direccion,
                            decoration: const InputDecoration(
                                labelText: 'Dirección',
                                border: OutlineInputBorder()),
                            validator: _obligatorio,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _referencia,
                            decoration: const InputDecoration(
                                labelText: 'Referencia (opcional)',
                                hintText: 'Ej: casa azul, frente al parque',
                                border: OutlineInputBorder()),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                              'El costo del domicilio se suma al confirmar el pedido.',
                              style: TextStyle(fontSize: 13)),
                        ],
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          initialValue: _pago,
                          decoration: const InputDecoration(
                              labelText: 'Método de pago',
                              border: OutlineInputBorder()),
                          items: const [
                            DropdownMenuItem(
                                value: 'efectivo', child: Text('Efectivo')),
                            DropdownMenuItem(
                                value: 'nequi', child: Text('Nequi')),
                            DropdownMenuItem(
                                value: 'transferencia',
                                child: Text('Transferencia')),
                            DropdownMenuItem(
                                value: 'datafono', child: Text('Datáfono')),
                          ],
                          onChanged: (v) => setState(() => _pago = v ?? 'efectivo'),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _notas,
                          maxLines: 2,
                          decoration: const InputDecoration(
                              labelText: 'Notas para el pedido (opcional)',
                              border: OutlineInputBorder()),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!,
                      style: const TextStyle(
                          color: Colors.red, fontWeight: FontWeight.w700)),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52)),
                  onPressed: _enviando ? null : _enviar,
                  child: _enviando
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Confirmar pedido'),
                ),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }
}
