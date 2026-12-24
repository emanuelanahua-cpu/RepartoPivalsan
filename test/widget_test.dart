import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:reparto_pivalsan/api/pivalsan_api.dart';
import 'package:reparto_pivalsan/main.dart';
import 'package:reparto_pivalsan/models/pedido.dart';
import 'package:reparto_pivalsan/utils/formato.dart';

void main() {
  group('Formato', () {
    test('money usa soles con dos decimales y separador de miles', () {
      expect(money(0), 'S/ 0.00');
      expect(money(12.5), 'S/ 12.50');
      expect(money(1234.5), 'S/ 1,234.50');
      expect(money(null), 'S/ 0.00');
    });

    test('normalizarBusqueda ignora tildes y mayúsculas', () {
      expect(normalizarBusqueda('Panadería ÑOÑO'), 'panaderia nono');
    });

    test('telefonoWhatsapp antepone 51 a celulares de 9 dígitos', () {
      expect(telefonoWhatsapp('987 654 321'), '51987654321');
      expect(telefonoWhatsapp('+51 987654321'), '51987654321');
      expect(telefonoWhatsapp(''), '');
    });

    test('fechaBonita formatea fechas de la API', () {
      expect(fechaBonita('2026-12-17 22:45:19.123'), '17/12 22:45');
      expect(
        fechaBonita('2026-12-17 00:00:00', soloFechaSiMedianoche: true),
        '17/12/2026',
      );
      expect(fechaBonita('2026-12-17', soloFechaSiMedianoche: true), '17/12/2026');
      expect(fechaBonita(null), '');
    });

    test('esDeHoy compara contra la fecha actual', () {
      final hoy = DateTime(2026, 12, 17, 10);
      expect(esDeHoy('2026-12-17 00:00:00', null, hoy), isTrue);
      expect(esDeHoy(null, '2026-12-16 08:00:00', hoy), isFalse);
    });

    test('fechas para pedidos nuevos (hoy, mañana u otra fecha)', () {
      final ahora = DateTime(2026, 12, 18, 22, 30);
      expect(fechaIso(DateTime(2026, 12, 19)), '2026-12-19');
      expect(fechaIso(DateTime(2027, 1, 5)), '2027-01-05');
      expect(etiquetaEntrega(DateTime(2026, 12, 18), ahora), 'Hoy');
      expect(etiquetaEntrega(DateTime(2026, 12, 19), ahora), 'Mañana');
      expect(
        etiquetaEntrega(DateTime(2026, 12, 21), ahora),
        'lunes, 21 de diciembre',
      );
      expect(
        fechaLarga(DateTime(2026, 12, 19), conAnio: true),
        'sábado, 19 de diciembre de 2026',
      );
      expect(fechaCorta(DateTime(2026, 12, 19), ahora), '19/12');
      expect(fechaCorta(DateTime(2027, 1, 5), ahora), '05/01/2027');
    });
  });

  group('Modelos de pedido nuevo', () {
    test('Cliente y Producto toleran números como texto', () {
      final c = Cliente.fromJson({'id': '3', 'nombre': 'Ana', 'telefono': ' 987654321 '});
      expect(c.id, 3);
      expect(c.nombre, 'Ana');
      expect(c.telefono, '987654321');

      final p = Producto.fromJson({'id': 2, 'nombre': 'Pan Azul', 'precio': '4.50', 'stock': '8'});
      expect(p.id, 2);
      expect(p.precio, 4.5);
      expect(p.stock, 8);
    });

    test('ItemNuevoPedido se serializa como espera la API', () {
      const item = ItemNuevoPedido(productoId: 2, cantidad: 5);
      expect(item.toJson(), {'producto_id': 2, 'cantidad': 5});
    });

    test('Repartidor se deserializa desde la API', () {
      final r = Repartidor.fromJson({
        'id': '5',
        'nombre': 'Carlos',
        'funcion': 'Repartidor',
        'usuario': 'carlos',
      });
      expect(r.id, 5);
      expect(r.nombre, 'Carlos');
      expect(r.usuario, 'carlos');
    });

    test('RegistroProduccion tolera números como texto', () {
      final r = RegistroProduccion.fromJson({
        'producto_id': '4',
        'producto': 'Pan francés',
        'cantidad': '12',
      });
      expect(r.productoId, 4);
      expect(r.producto, 'Pan francés');
      expect(r.cantidad, 12);
    });
  });

  group('PivalsanApi', () {
    test('normaliza direcciones escritas de distintas formas', () {
      expect(
        PivalsanApi.normalizeBaseUrl('192.168.1.50:3000/'),
        'http://192.168.1.50:3000',
      );
      expect(
        PivalsanApi.normalizeBaseUrl('http://10.0.0.5:3000/reparto'),
        'http://10.0.0.5:3000',
      );
      expect(
        PivalsanApi.normalizeBaseUrl('https://pivalsan.example.com//'),
        'https://pivalsan.example.com',
      );
      expect(PivalsanApi.normalizeBaseUrl('   '), '');
    });
  });

  group('Pedido', () {
    test('deserializa la respuesta de /api/pedidos/reparto', () {
      final pedido = Pedido.fromJson({
        'pedido_id': 7,
        'cliente_id': 3,
        'cliente': 'María López',
        'estado': 'reservado',
        'total': '36.50',
        'total_pagado': '10.00',
        'saldo': '26.50',
        'estado_pago': 'adelanto_parcial',
        'telefono': '987654321',
        'fecha_pedido': '2026-12-17 09:15:00',
        'fecha_entrega': '2026-12-17 00:00:00',
        'observaciones': 'Sin azúcar',
        'items': [
          {
            'producto': 'Pan francés',
            'cantidad': 10,
            'precio_unitario': 3.65,
            'subtotal': 36.5,
          },
        ],
      });

      expect(pedido.pedidoId, 7);
      expect(pedido.cliente, 'María López');
      expect(pedido.esPendiente, isTrue);
      expect(pedido.tieneSaldo, isTrue);
      expect(pedido.total, 36.5);
      expect(pedido.saldo, 26.5);
      expect(pedido.items.single.producto, 'Pan francés');
      expect(pedido.items.single.cantidadTexto, '10');
      expect(estadoLabel(pedido.estado), 'Reservado');
      expect(estadoPagoLabel(pedido.estadoPago), 'Adelanto parcial');
    });
  });

  testWidgets('Sin servidor guardado muestra la configuración inicial', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const PivalsanApp());
    await tester.pumpAndSettle();

    expect(find.text('Reparto Pivalsan'), findsOneWidget);
    expect(find.text('Probar conexión y entrar'), findsOneWidget);
  });
}
