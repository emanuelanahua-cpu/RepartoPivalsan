// Verificación rápida contra un servidor real de Panadería Pivalsan.
// Uso: dart run tool/smoke_api.dart http://192.168.1.50:3000
// ignore_for_file: avoid_print
import 'package:reparto_pivalsan/api/pivalsan_api.dart';
import 'package:reparto_pivalsan/utils/formato.dart';

Future<void> main(List<String> args) async {
  final url = args.isNotEmpty ? args.first : 'http://localhost:3000';
  final api = PivalsanApi(url);
  final ok = await api.checkHealth();
  if (!ok) {
    throw StateError('El servidor respondió pero la base no está disponible.');
  }
  final pedidos = await api.getPedidos();
  final metodos = await api.getMetodosPago();
  print('Servidor: ${api.baseUrl}');
  print('Salud: OK (base conectada)');
  print('Pedidos: ${pedidos.length}');
  for (final p in pedidos.take(5)) {
    print(
      '  #${p.pedidoId} ${p.cliente} · ${estadoLabel(p.estado)} · '
      '${estadoPagoLabel(p.estadoPago)} · total ${money(p.total)} · '
      'saldo ${money(p.saldo)}',
    );
  }
  print(
    metodos.isEmpty
        ? 'Métodos de pago: ninguno'
        : 'Métodos de pago: ${metodos.map((m) => m.nombre).join(', ')}',
  );
}
