double _asDouble(dynamic valor) {
  if (valor is num) return valor.toDouble();
  if (valor is String) return double.tryParse(valor) ?? 0;
  return 0;
}

String _asText(dynamic valor) => valor == null ? '' : valor.toString();

class PedidoItem {
  const PedidoItem({
    required this.producto,
    required this.cantidad,
    required this.precioUnitario,
    required this.subtotal,
  });

  final String producto;
  final double cantidad;
  final double precioUnitario;
  final double subtotal;

  factory PedidoItem.fromJson(Map<String, dynamic> json) {
    return PedidoItem(
      producto: _asText(json['producto']),
      cantidad: _asDouble(json['cantidad']),
      precioUnitario: _asDouble(json['precio_unitario']),
      subtotal: _asDouble(json['subtotal']),
    );
  }

  String get cantidadTexto {
    if (cantidad == cantidad.roundToDouble()) {
      return cantidad.toInt().toString();
    }
    return cantidad.toString();
  }
}

class Pedido {
  const Pedido({
    required this.pedidoId,
    required this.clienteId,
    required this.cliente,
    required this.estado,
    required this.total,
    required this.totalPagado,
    required this.saldo,
    required this.estadoPago,
    required this.telefono,
    required this.fechaPedido,
    required this.fechaEntrega,
    required this.observaciones,
    required this.items,
    this.repartidorId,
    this.repartidor,
  });

  final int pedidoId;
  final int clienteId;
  final String cliente;
  final String estado;
  final double total;
  final double totalPagado;
  final double saldo;
  final String estadoPago;
  final String? telefono;
  final String? fechaPedido;
  final String? fechaEntrega;
  final String? observaciones;
  final List<PedidoItem> items;
  final int? repartidorId;
  final String? repartidor;

  factory Pedido.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = <PedidoItem>[];
    if (rawItems is List) {
      for (final item in rawItems) {
        if (item is Map) {
          items.add(PedidoItem.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }
    return Pedido(
      pedidoId: (_asDouble(json['pedido_id'])).toInt(),
      clienteId: (_asDouble(json['cliente_id'])).toInt(),
      cliente: _asText(json['cliente']),
      estado: _asText(json['estado']),
      total: _asDouble(json['total']),
      totalPagado: _asDouble(json['total_pagado']),
      saldo: _asDouble(json['saldo']),
      estadoPago: _asText(json['estado_pago']),
      telefono: (json['telefono'] == null || '${json['telefono']}'.isEmpty)
          ? null
          : '${json['telefono']}',
      fechaPedido: json['fecha_pedido']?.toString(),
      fechaEntrega: json['fecha_entrega']?.toString(),
      observaciones:
          (json['observaciones'] == null || '${json['observaciones']}'.isEmpty)
          ? null
          : '${json['observaciones']}',
      items: items,
      repartidorId: json['repartidor_id'] == null
          ? null
          : _asDouble(json['repartidor_id']).toInt(),
      repartidor: (json['repartidor'] == null ||
              '${json['repartidor']}'.trim().isEmpty)
          ? null
          : '${json['repartidor']}'.trim(),
    );
  }

  bool get esPendiente => estado == 'reservado' || estado == 'en_preparacion';
  bool get esEntregado => estado == 'entregado';
  bool get esCancelado => estado == 'cancelado';
  bool get tieneSaldo => saldo > 0.009;
}

class Repartidor {
  const Repartidor({
    required this.id,
    required this.nombre,
    required this.funcion,
    this.usuario,
  });

  final int id;
  final String nombre;
  final String funcion;
  final String? usuario;

  factory Repartidor.fromJson(Map<String, dynamic> json) {
    final u = json['usuario'];
    return Repartidor(
      id: _asDouble(json['id']).toInt(),
      nombre: _asText(json['nombre']),
      funcion: _asText(json['funcion']),
      usuario: (u == null || '$u'.trim().isEmpty) ? null : '$u'.trim(),
    );
  }
}

class MetodoPago {
  const MetodoPago({required this.id, required this.nombre});

  final int id;
  final String nombre;

  factory MetodoPago.fromJson(Map<String, dynamic> json) {
    return MetodoPago(
      id: (_asDouble(json['id'])).toInt(),
      nombre: _asText(json['nombre']),
    );
  }
}

double _asInt(dynamic valor) {
  if (valor is int) return valor.toDouble();
  if (valor is num) return valor.toDouble();
  if (valor is String) return double.tryParse(valor) ?? 0;
  return 0;
}

class Cliente {
  const Cliente({required this.id, required this.nombre, this.telefono});

  final int id;
  final String nombre;
  final String? telefono;

  factory Cliente.fromJson(Map<String, dynamic> json) {
    final tel = json['telefono'];
    return Cliente(
      id: _asInt(json['id']).toInt(),
      nombre: _asText(json['nombre']),
      telefono: (tel == null || '$tel'.trim().isEmpty) ? null : '$tel'.trim(),
    );
  }
}

class Producto {
  const Producto({
    required this.id,
    required this.nombre,
    required this.precio,
    required this.stock,
  });

  final int id;
  final String nombre;
  final double precio;
  final int stock;

  factory Producto.fromJson(Map<String, dynamic> json) {
    return Producto(
      id: _asInt(json['id']).toInt(),
      nombre: _asText(json['nombre']),
      precio: _asDouble(json['precio']),
      stock: _asInt(json['stock']).toInt(),
    );
  }
}

/// Línea de un pedido nuevo o de producción: producto y cantidad entera.
class ItemNuevoPedido {
  const ItemNuevoPedido({required this.productoId, required this.cantidad});

  final int productoId;
  final int cantidad;

  Map<String, dynamic> toJson() => {
    'producto_id': productoId,
    'cantidad': cantidad,
  };
}

/// Cantidad producida de un producto en el día (respuesta de /api/produccion/hoy).
class RegistroProduccion {
  const RegistroProduccion({
    required this.productoId,
    required this.producto,
    required this.cantidad,
  });

  final int productoId;
  final String producto;
  final int cantidad;

  factory RegistroProduccion.fromJson(Map<String, dynamic> json) {
    return RegistroProduccion(
      productoId: _asInt(json['producto_id']).toInt(),
      producto: _asText(json['producto']),
      cantidad: _asInt(json['cantidad']).toInt(),
    );
  }
}
