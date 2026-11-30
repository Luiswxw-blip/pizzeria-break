import 'package:flutter/foundation.dart';
import 'models.dart';

class Cart extends ChangeNotifier {
  final List<LineaCarrito> lineas = [];

  int get total => lineas.fold(0, (s, l) => s + l.subtotal);
  int get unidades => lineas.fold(0, (s, l) => s + l.cantidad);

  void agregar({
    required Producto producto,
    required Precio precio,
    required int cantidad,
    String notas = '',
  }) {
    final existente = lineas.where((l) =>
        l.producto.id == producto.id &&
        l.tamano == precio.tamano &&
        l.notas == notas);
    if (existente.isNotEmpty) {
      existente.first.cantidad += cantidad;
    } else {
      lineas.add(LineaCarrito(
        producto: producto,
        tamano: precio.tamano,
        precioUnitario: precio.precio,
        cantidad: cantidad,
        notas: notas,
      ));
    }
    notifyListeners();
  }

  void cambiarCantidad(LineaCarrito l, int delta) {
    l.cantidad += delta;
    if (l.cantidad <= 0) lineas.remove(l);
    notifyListeners();
  }

  void vaciar() {
    lineas.clear();
    notifyListeners();
  }
}

/// Carrito único de la app (suficiente para este proyecto).
final cart = Cart();
