import 'package:flutter/material.dart';
import 'api.dart';
import 'cart.dart';
import 'checkout_screen.dart';
import 'models.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key, this.mesa});
  final int? mesa;

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  late Future<List<Producto>> _menu = cargarMenu();

  void _reintentar() => setState(() => _menu = cargarMenu());

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Pizzería y Juguería Break',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              if (widget.mesa != null)
                Text('Mesa ${widget.mesa}',
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w500)),
            ],
          ),
          bottom: const TabBar(
              tabs: [Tab(text: 'Pizzas'), Tab(text: 'Bebidas')]),
        ),
        body: FutureBuilder<List<Producto>>(
          future: _menu,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('No se pudo cargar el menú. Revisa tu conexión.'),
                    const SizedBox(height: 12),
                    FilledButton(
                        onPressed: _reintentar, child: const Text('Reintentar')),
                  ],
                ),
              );
            }
            final productos = snap.data!;
            return TabBarView(children: [
              _Lista(productos.where((p) => p.categoria == 'pizza').toList()),
              _Lista(productos.where((p) => p.categoria == 'bebida').toList()),
            ]);
          },
        ),
        bottomNavigationBar: ListenableBuilder(
          listenable: cart,
          builder: (context, _) {
            if (cart.unidades == 0) return const SizedBox.shrink();
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: FilledButton(
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52)),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => CheckoutScreen(mesa: widget.mesa)),
                  ),
                  child: Text(
                      'Ver pedido (${cart.unidades}) · ${peso(cart.total)}'),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Lista extends StatelessWidget {
  const _Lista(this.productos);
  final List<Producto> productos;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: productos.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final p = productos[i];
        return Card(
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            title: Text(p.nombre,
                style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: p.descripcion.isEmpty ? null : Text(p.descripcion),
            trailing: Text(
              p.precios.length > 1
                  ? 'Desde ${peso(p.precioDesde)}'
                  : peso(p.precioDesde),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            onTap: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              builder: (_) => _ProductoSheet(producto: p),
            ),
          ),
        );
      },
    );
  }
}

class _ProductoSheet extends StatefulWidget {
  const _ProductoSheet({required this.producto});
  final Producto producto;

  @override
  State<_ProductoSheet> createState() => _ProductoSheetState();
}

class _ProductoSheetState extends State<_ProductoSheet> {
  late Precio _sel = widget.producto.precios.first;
  int _cantidad = 1;
  final _notas = TextEditingController();

  @override
  void dispose() {
    _notas.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.producto;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(p.nombre,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            if (p.descripcion.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(p.descripcion),
            ],
            if (p.precios.length > 1) ...[
              const SizedBox(height: 16),
              const Text('Tamaño', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final pr in p.precios)
                    ChoiceChip(
                      selected: _sel == pr,
                      onSelected: (_) => setState(() => _sel = pr),
                      label: Column(
                        children: [
                          Text(pr.etiqueta),
                          Text(peso(pr.precio),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            TextField(
              controller: _notas,
              maxLength: 100,
              decoration: const InputDecoration(
                labelText: 'Notas (opcional)',
                hintText: 'Ej: sin cebolla, bien cocida',
                border: OutlineInputBorder(),
              ),
            ),
            Row(
              children: [
                IconButton.outlined(
                  onPressed:
                      _cantidad > 1 ? () => setState(() => _cantidad--) : null,
                  icon: const Icon(Icons.remove),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text('$_cantidad',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w700)),
                ),
                IconButton.outlined(
                  onPressed:
                      _cantidad < 20 ? () => setState(() => _cantidad++) : null,
                  icon: const Icon(Icons.add),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      cart.agregar(
                        producto: p,
                        precio: _sel,
                        cantidad: _cantidad,
                        notas: _notas.text.trim(),
                      );
                      Navigator.of(context).pop();
                    },
                    child: Text('Agregar · ${peso(_sel.precio * _cantidad)}'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
