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

/// Cliente HTTP para la API local de Panadería Pivalsan.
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
  }) async {
    final client = http.Client();
    try {
      final headers = {
        'Accept': 'application/json',
        'Content-Type': 'application/json; charset=utf-8',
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
        'La conexión tardó demasiado. Verifica que la computadora esté encendida y en la misma Wi-Fi.',
      );
    } on SocketException {
      throw ApiException(
        'No se pudo conectar con $baseUrl. Revisa la dirección, que el sistema esté abierto en la PC y que ambos estén en la misma red Wi-Fi.',
      );
    } on http.ClientException {
      throw ApiException(
        'No se pudo conectar con $baseUrl. Revisa la dirección y la conexión Wi-Fi.',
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

  Future<List<Pedido>> getPedidos() async {
    final data = await _send('GET', '/api/pedidos/reparto?filtro=todos');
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

  Future<void> cambiarEstado(int pedidoId, String estado) async {
    await _send(
      'PATCH',
      '/api/pedidos/$pedidoId/estado',
      body: {'estado': estado},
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
