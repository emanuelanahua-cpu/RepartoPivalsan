import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/pedido.dart';

class ApiException implements Exception {
  ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Cliente HTTP para la API de Panadería Pivalsan (red local o Internet).
class PivalsanApi {
  PivalsanApi(String rawUrl) : baseUrl = normalizeBaseUrl(rawUrl);

  final String baseUrl;

  static const _timeout = Duration(seconds: 9);

  /// Acepta "192.168.1.50:3000", "http://192.168.1.50:3000/reparto", etc.
  static String normalizeBaseUrl(String raw) {
    var url = raw.trim();
    if (url.isEmpty) return '';
    if (!RegExp(r'^https?://', caseSensitive: false).hasMatch(url)) {
      url = 'http://$url';
    }
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    final reparto = RegExp(r'/reparto$', caseSensitive: false);
    if (reparto.hasMatch(url)) {
      url = url.substring(0, url.length - '/reparto'.length);
    }
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    return url;
  }

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? extraHeaders,
  }) async {
    final client = http.Client();
    try {
      final headers = {
        'Accept': 'application/json',
        'Content-Type': 'application/json; charset=utf-8',
        // Evita la página de aviso de los túneles gratuitos de ngrok.
        'ngrok-skip-browser-warning': 'true',
        ...?extraHeaders,
      };
      http.Response response;
      switch (method) {
        case 'GET':
          response = await client.get(_uri(path), headers: headers).timeout(_timeout);
          break;
        case 'PATCH':
          response = await client
              .patch(_uri(path), headers: headers, body: jsonEncode(body ?? {}))
              .timeout(_timeout);
          break;
        case 'POST':
          response = await client
              .post(_uri(path), headers: headers, body: jsonEncode(body ?? {}))
              .timeout(_timeout);
          break;
        default:
          throw ApiException('Método no soportado: $method');
      }

      final texto = utf8.decode(response.bodyBytes);
      dynamic data;
      if (texto.trim().isNotEmpty) {
        try {
          data = jsonDecode(texto);
        } catch (_) {
          data = texto;
        }
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        var mensaje = 'El servidor respondió con error (${response.statusCode}).';
        if (data is Map) {
          final error = data['error'] ?? data['message'] ?? data['mensaje'];
          if (error != null && '$error'.trim().isNotEmpty) {
            mensaje = '$error';
          }
        }
        throw ApiException(mensaje);
      }
      return data;
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException(
        'La conexión tardó demasiado. Revisa tu conexión a Internet y que la computadora de la panadería esté encendida.',
      );
    } on SocketException {
      throw ApiException(
        'No se pudo conectar con $baseUrl. Revisa la dirección y que tengas Internet o estés en la red local de la panadería.',
      );
    } on http.ClientException {
      throw ApiException(
        'No se pudo conectar con $baseUrl. Revisa la dirección y tu conexión a Internet.',
      );
    } on HandshakeException {
      throw ApiException('No se pudo establecer una conexión segura con el servidor.');
    } finally {
      client.close();
    }
  }

  Future<bool> checkHealth() async {
    final data = await _send('GET', '/api/health');
    if (data is Map) {
      final ok = data['ok'];
      return ok == true || ok == 'true';
    }
    return false;
  }

  Future<List<Pedido>> getPedidos({int? repartidorId}) async {
    final filtro = repartidorId == null ? '' : '&repartidor_id=$repartidorId';
    final data = await _send('GET', '/api/pedidos/reparto?filtro=todos$filtro');
    if (data is! List) return const [];
    final pedidos = <Pedido>[];
    for (final item in data) {
      if (item is Map) {
        pedidos.add(Pedido.fromJson(Map<String, dynamic>.from(item)));
      }
    }
    return pedidos;
  }

  Future<List<MetodoPago>> getMetodosPago() async {
    final data = await _send('GET', '/api/metodos-pago');
    if (data is! List) return const [];
    final metodos = <MetodoPago>[];
    for (final item in data) {
      if (item is Map) {
        metodos.add(MetodoPago.fromJson(Map<String, dynamic>.from(item)));
      }
    }
    return metodos;
  }

  Future<List<Cliente>> getClientes() async {
    final data = await _send('GET', '/api/clientes');
    if (data is! List) return const [];
    final clientes = <Cliente>[];
    for (final item in data) {
      if (item is Map) {
        clientes.add(Cliente.fromJson(Map<String, dynamic>.from(item)));
      }
    }
    return clientes;
  }

  Future<List<Producto>> getProductos() async {
    final data = await _send('GET', '/api/productos');
    if (data is! List) return const [];
    final productos = <Producto>[];
    for (final item in data) {
      if (item is Map) {
        productos.add(Producto.fromJson(Map<String, dynamic>.from(item)));
      }
    }
    return productos;
  }

  /// Repartidores activos para asignar como responsable de un pedido.
  Future<List<Repartidor>> getRepartidores() async {
    final data = await _send('GET', '/api/trabajadores/repartidores');
    if (data is! List) return const [];
    final lista = <Repartidor>[];
    for (final item in data) {
      if (item is Map) {
        lista.add(Repartidor.fromJson(Map<String, dynamic>.from(item)));
      }
    }
    return lista;
  }

  /// Crea un pedido nuevo (para hoy, mañana u otra fecha de entrega).
  /// [fechaEntrega] va como 'AAAA-MM-DD'. Devuelve el id del pedido creado.
  Future<int> crearPedido({
    required int clienteId,
    required String fechaEntrega,
    required List<ItemNuevoPedido> items,
    String? observaciones,
    int usuarioId = 1,
    int? metodoPagoId,
    double? montoPago,
    int? repartidorId,
  }) async {
    final data = await _send(
      'POST',
      '/api/pedidos',
      body: {
        'cliente_id': clienteId,
        'usuario_id': usuarioId,
        'fecha_entrega': fechaEntrega,
        'observaciones': observaciones,
        'items': items.map((i) => i.toJson()).toList(),
        'metodo_pago_id': ?metodoPagoId,
        'monto_pago': ?montoPago,
        'repartidor_id': ?repartidorId,
      },
    );
    if (data is Map) {
      final id = data['pedido_id'];
      if (id is num) return id.toInt();
      if (id is String) return int.tryParse(id) ?? 0;
    }
    return 0;
  }

  Future<void> cambiarEstado(int pedidoId, String estado) async {
    await _send(
      'PATCH',
      '/api/pedidos/$pedidoId/estado',
      body: {'estado': estado},
    );
  }

  /// Valida el PIN del área elegida ('reparto' o 'produccion').
  Future<void> validarAcceso({required String area, required String pin}) async {
    await _send(
      'POST',
      '/api/acceso',
      body: {'area': area, 'pin': pin},
    );
  }

  /// Valida el acceso propio de un repartidor (nombre/usuario + clave).
  Future<Repartidor> validarRepartidor({
    required String nombre,
    required String clave,
  }) async {
    final data = await _send(
      'POST',
      '/api/acceso/repartidor',
      body: {'nombre': nombre, 'clave': clave},
    );
    if (data is Map && data['repartidor'] is Map) {
      return Repartidor.fromJson(
        Map<String, dynamic>.from(data['repartidor'] as Map),
      );
    }
    throw ApiException('No se pudo validar el acceso del repartidor.');
  }

  /// Marca el pedido como entregado y, si queda saldo, registra el pago
  /// completo con el método elegido. Devuelve cuánto se cobró.
  Future<double> entregarPedido({
    required int pedidoId,
    int? metodoPagoId,
    int usuarioId = 1,
  }) async {
    final data = await _send(
      'POST',
      '/api/pedidos/$pedidoId/entregar',
      body: {
        'metodo_pago_id': metodoPagoId,
        'usuario_id': usuarioId,
      },
    );
    if (data is Map) {
      final pagado = data['pago_registrado'];
      if (pagado is num) return pagado.toDouble();
      if (pagado is String) return double.tryParse(pagado) ?? 0;
    }
    return 0;
  }

  /// Productos con su stock actual (requiere el PIN de producción).
  Future<List<Producto>> getProduccionProductos({required String pin}) async {
    final data = await _send(
      'GET',
      '/api/produccion/productos',
      extraHeaders: {'X-Pin-Produccion': pin},
    );
    if (data is! List) return const [];
    final productos = <Producto>[];
    for (final item in data) {
      if (item is Map) {
        productos.add(Producto.fromJson(Map<String, dynamic>.from(item)));
      }
    }
    return productos;
  }

  /// Lo que ya se produjo hoy, agrupado por producto.
  Future<List<RegistroProduccion>> getProduccionHoy({
    required String pin,
  }) async {
    final data = await _send(
      'GET',
      '/api/produccion/hoy',
      extraHeaders: {'X-Pin-Produccion': pin},
    );
    if (data is! List) return const [];
    final registros = <RegistroProduccion>[];
    for (final item in data) {
      if (item is Map) {
        registros.add(
          RegistroProduccion.fromJson(Map<String, dynamic>.from(item)),
        );
      }
    }
    return registros;
  }

  /// Suma cantidades producidas al stock y registra la producción de hoy.
  Future<void> agregarProduccion({
    required String pin,
    required List<ItemNuevoPedido> items,
    int usuarioId = 1,
  }) async {
    await _send(
      'POST',
      '/api/produccion',
      extraHeaders: {'X-Pin-Produccion': pin},
      body: {
        'items': items.map((i) => i.toJson()).toList(),
        'usuario_id': usuarioId,
      },
    );
  }

  Future<void> registrarPago({
    required int pedidoId,
    required int metodoPagoId,
    required double monto,
    int usuarioId = 1,
  }) async {
    await _send(
      'POST',
      '/api/pagos',
      body: {
        'pedido_id': pedidoId,
        'metodo_pago_id': metodoPagoId,
        'usuario_id': usuarioId,
        'monto': monto,
      },
    );
  }
}
