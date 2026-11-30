class Precio {
  final String tamano;
  final int? porciones;
  final int precio;

  Precio({required this.tamano, required this.porciones, required this.precio});

  factory Precio.fromJson(Map<String, dynamic> j) => Precio(
        tamano: j['tamano'] as String,
        porciones: j['porciones'] as int?,
        precio: j['precio'] as int,
      );

  String get etiqueta {
    if (tamano == 'unico') return '';
    final nombre = tamano[0].toUpperCase() + tamano.substring(1);
    return porciones == null ? nombre : '$nombre · $porciones porciones';
  }
}

class Producto {
  final int id;
  final String nombre;
  final String descripcion;
  final String categoria;
  final List<Precio> precios;

  Producto({
    required this.id,
    required this.nombre,
    required this.descripcion,
    required this.categoria,
    required this.precios,
  });

  factory Producto.fromJson(Map<String, dynamic> j) => Producto(
        id: j['id'] as int,
        nombre: j['nombre'] as String,
        descripcion: (j['descripcion'] ?? '') as String,
        categoria: j['categoria'] as String,
        precios: (j['precios'] as List)
            .map((e) => Precio.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  int get precioDesde =>
      precios.map((p) => p.precio).reduce((a, b) => a < b ? a : b);
}

class LineaCarrito {
  final Producto producto;
  final String tamano;
  final int precioUnitario;
  final String notas;
  int cantidad;

  LineaCarrito({
    required this.producto,
    required this.tamano,
    required this.precioUnitario,
    required this.cantidad,
    this.notas = '',
  });

  int get subtotal => precioUnitario * cantidad;
}

/// 17000 -> "$17.000"
String peso(int v) {
  final s = v.toString();
  final b = StringBuffer('\$');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}
