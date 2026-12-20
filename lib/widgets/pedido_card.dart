import 'package:material_ui/material_ui.dart';

import '../main.dart' show kBrandGreen;
import '../models/pedido.dart';
import '../utils/formato.dart';

class _Pill {
  const _Pill(this.bg, this.fg);
  final Color bg;
  final Color fg;
}

_Pill _pillEstado(String estado, bool dark) {
  switch (estado) {
    case 'reservado':
      return dark
          ? const _Pill(Color(0xFF223A56), Color(0xFF9DC7FF))
          : const _Pill(Color(0xFFE9F2FF), Color(0xFF1A62B8));
    case 'en_preparacion':
      return dark
          ? const _Pill(Color(0xFF483722), Color(0xFFEFC284))
          : const _Pill(Color(0xFFFFF3DF), Color(0xFF8C5F19));
    case 'entregado':
      return dark
          ? const _Pill(Color(0xFF213E33), Color(0xFF94D6B1))
          : const _Pill(Color(0xFFE7F5EC), Color(0xFF267347));
    case 'cancelado':
      return dark
          ? const _Pill(Color(0xFF4A2C33), Color(0xFFFFC1CA))
          : const _Pill(Color(0xFFFFEBEB), Color(0xFFB23A3A));
    default:
      return dark
          ? const _Pill(Color(0xFF2A3443), Color(0xFFCBD5E3))
          : const _Pill(Color(0xFFEEF1F5), Color(0xFF5A6577));
  }
}

_Pill _pillPago(String estadoPago, bool dark) {
  switch (estadoPago) {
    case 'adelanto_parcial':
      return dark
          ? const _Pill(Color(0xFF483722), Color(0xFFEFC284))
          : const _Pill(Color(0xFFFFF3DF), Color(0xFF8C5F19));
    case 'pagado_completo':
      return dark
          ? const _Pill(Color(0xFF213E33), Color(0xFF94D6B1))
          : const _Pill(Color(0xFFE7F5EC), Color(0xFF267347));
    case 'reservado_sin_pago':
    default:
      return dark
          ? const _Pill(Color(0xFF4A2C33), Color(0xFFFFC1CA))
          : const _Pill(Color(0xFFFFEBEB), Color(0xFFB23A3A));
  }
}

Color _colorEstado(String estado) {
  switch (estado) {
    case 'reservado':
      return const Color(0xFF0865D9);
    case 'en_preparacion':
      return const Color(0xFFD98A1F);
    case 'entregado':
      return const Color(0xFF2F9E5B);
    case 'cancelado':
      return const Color(0xFFC94A4A);
    default:
      return const Color(0xFF98A2B3);
  }
}

class PedidoCard extends StatelessWidget {
  const PedidoCard({
    super.key,
    required this.pedido,
    required this.ocupado,
    required this.expandido,
    required this.onCambiarEstado,
    required this.onEntregar,
    required this.onCobrar,
    required this.onLlamar,
    required this.onWhatsapp,
    required this.onToggleItems,
  });

  final Pedido pedido;
  final bool ocupado;
  final bool expandido;
  final void Function(String estado) onCambiarEstado;
  final VoidCallback onEntregar;
  final VoidCallback onCobrar;
  final VoidCallback onLlamar;
  final VoidCallback onWhatsapp;
  final VoidCallback onToggleItems;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final surface = dark ? const Color(0xFF1E2532) : Colors.white;
    final line = dark ? const Color(0xFF2C3647) : const Color(0xFFE8EBF0);
    final muted = dark ? const Color(0xFF9AA6B8) : const Color(0xFF737B89);
    final body = dark ? const Color(0xFFD9E0EA) : const Color(0xFF414B5A);
    final strong = dark ? const Color(0xFFE7EBF2) : const Color(0xFF202632);
    final metricBg = dark ? const Color(0xFF232C3B) : const Color(0xFFF7F8FA);
    final link = dark ? const Color(0xFF80B6FF) : const Color(0xFF0865D9);
    final dangerFg = dark
        ? const Color(0xFFFFC1CA)
        : const Color(0xFFB23A3A);
    final dangerLine = dark
        ? const Color(0xFF70404A)
        : const Color(0xFFF0D7D7);
    final greenBg = dark
        ? const Color(0xFF213E33)
        : const Color(0xFFE7F5EC);
    final greenFg = dark
        ? const Color(0xFF94D6B1)
        : const Color(0xFF267347);
    final amberBg = dark
        ? const Color(0xFF483722)
        : const Color(0xFFFFF6E8);
    final amberFg = dark
        ? const Color(0xFFF4D59D)
        : const Color(0xFF8C5F19);
    final amberLine = dark
        ? const Color(0xFF67512F)
        : const Color(0xFFF2DFBD);

    final estadoPill = _pillEstado(pedido.estado, dark);
    final pagoPill = _pillPago(pedido.estadoPago, dark);
    final items = pedido.items;
    final visibles = expandido ? items : items.take(3).toList();

    ButtonStyle primaryStyle(Color bg, Color fg) {
      return FilledButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: fg,
        disabledBackgroundColor: bg.withValues(alpha: 0.55),
        disabledForegroundColor: fg,
        minimumSize: const Size.fromHeight(48),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      );
    }

    ButtonStyle outlinedStyle(Color fg, Color border) {
      return OutlinedButton.styleFrom(
        foregroundColor: fg,
        disabledForegroundColor: fg.withValues(alpha: 0.55),
        side: BorderSide(color: border),
        backgroundColor: dark ? Colors.transparent : Colors.white,
        minimumSize: const Size.fromHeight(46),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
        textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: line),
        boxShadow: dark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x0A24385B),
                  blurRadius: 14,
                  offset: Offset(0, 4),
                ),
              ],
      ),
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 13),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: _colorEstado(pedido.estado)),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(13, 14, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 7,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          '#${pedido.pedidoId}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: muted,
                            letterSpacing: 0.2,
                          ),
                        ),
                        _Chip(
                          label: estadoLabel(pedido.estado),
                          bg: estadoPill.bg,
                          fg: estadoPill.fg,
                        ),
                        _Chip(
                          label: estadoPagoLabel(pedido.estadoPago),
                          bg: pagoPill.bg,
                          fg: pagoPill.fg,
                        ),
                      ],
                    ),
                    const SizedBox(height: 9),
                    Text(
                      pedido.cliente,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        color: strong,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (pedido.fechaEntrega != null &&
                        pedido.fechaEntrega!.trim().isNotEmpty)
                      _MetaLine(
                        label: 'Entrega',
                        value: fechaBonita(
                          pedido.fechaEntrega,
                          soloFechaSiMedianoche: true,
                        ),
                        muted: muted,
                        body: body,
                      )
                    else if (pedido.fechaPedido != null &&
                        pedido.fechaPedido!.trim().isNotEmpty)
                      _MetaLine(
                        label: 'Pedido',
                        value: fechaBonita(pedido.fechaPedido),
                        muted: muted,
                        body: body,
                      ),
                    if (pedido.observaciones != null) ...[
                      const SizedBox(height: 3),
                      _MetaLine(
                        label: 'Nota',
                        value: pedido.observaciones!,
                        muted: muted,
                        body: body,
                      ),
                    ],
                    if (pedido.telefono != null &&
                        pedido.telefono!.trim().isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Icon(Icons.phone_outlined, size: 18, color: body),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              pedido.telefono!,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: body,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: onLlamar,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: link,
                              side: BorderSide(
                                color: dark
                                    ? const Color(0xFF365478)
                                    : const Color(0xFFDFE4EB),
                              ),
                              backgroundColor: dark
                                  ? const Color(0xFF222E3F)
                                  : const Color(0xFFF8FAFC),
                              minimumSize: const Size(0, 36),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              visualDensity: VisualDensity.compact,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              textStyle: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            icon: const Icon(Icons.call_rounded, size: 15),
                            label: const Text('Llamar'),
                          ),
                          const SizedBox(width: 7),
                          OutlinedButton.icon(
                            onPressed: onWhatsapp,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: greenFg,
                              side: BorderSide(
                                color: dark
                                    ? const Color(0xFF37634D)
                                    : const Color(0xFFCFE8D9),
                              ),
                              backgroundColor: dark
                                  ? const Color(0xFF1F342D)
                                  : const Color(0xFFEFFAF4),
                              minimumSize: const Size(0, 36),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              visualDensity: VisualDensity.compact,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              textStyle: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            icon: const Icon(
                              Icons.chat_bubble_outline_rounded,
                              size: 14,
                            ),
                            label: const Text('WhatsApp'),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(color: line, width: 0.8),
                          bottom: BorderSide(color: line, width: 0.8),
                        ),
                      ),
                      child: Column(
                        children: [
                          for (final it in visibles)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${it.producto} ×${it.cantidadTexto}',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        color: body,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    money(it.subtotal),
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: body,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (items.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'Sin productos registrados',
                                  style: TextStyle(fontSize: 13, color: muted),
                                ),
                              ),
                            ),
                          if (items.length > 3)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton(
                                onPressed: onToggleItems,
                                style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  minimumSize: const Size(0, 32),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: Text(
                                  expandido
                                      ? 'Ver menos'
                                      : 'Ver los ${items.length} productos',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: link,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _Metrica(
                            label: 'Total',
                            value: money(pedido.total),
                            bg: metricBg,
                            muted: muted,
                            valueColor: strong,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _Metrica(
                            label: 'Pagado',
                            value: money(pedido.totalPagado),
                            bg: metricBg,
                            muted: muted,
                            valueColor: strong,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _Metrica(
                            label: 'Saldo',
                            value: money(pedido.saldo),
                            bg: metricBg,
                            muted: muted,
                            valueColor: pedido.tieneSaldo
                                ? dangerFg
                                : greenFg,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ..._acciones(
                      dark: dark,
                      primaryStyle: primaryStyle,
                      outlinedStyle: outlinedStyle,
                      greenBg: greenBg,
                      greenFg: greenFg,
                      dangerFg: dangerFg,
                      dangerLine: dangerLine,
                      amberBg: amberBg,
                      amberFg: amberFg,
                      amberLine: amberLine,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _acciones({
    required bool dark,
    required ButtonStyle Function(Color bg, Color fg) primaryStyle,
    required ButtonStyle Function(Color fg, Color border) outlinedStyle,
    required Color greenBg,
    required Color greenFg,
    required Color dangerFg,
    required Color dangerLine,
    required Color amberBg,
    required Color amberFg,
    required Color amberLine,
  }) {
    final widgets = <Widget>[];

    Widget cobrarBoton() {
      return SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: ocupado ? null : onCobrar,
          style: primaryStyle(amberBg, amberFg).copyWith(
            side: WidgetStatePropertyAll(BorderSide(color: amberLine)),
          ),
          icon: const Icon(Icons.payments_outlined, size: 19),
          label: Text('Cobrar ${money(pedido.saldo)}'),
        ),
      );
    }

    if (pedido.esPendiente) {
      widgets.add(
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: ocupado ? null : onEntregar,
            style: primaryStyle(kBrandGreen, Colors.white),
            icon: ocupado
                ? const SizedBox(
                    width: 17,
                    height: 17,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.check_circle_outline_rounded, size: 19),
            label: Text(ocupado ? 'Guardando…' : 'Entregar y cobrar'),
          ),
        ),
      );
      widgets.add(const SizedBox(height: 9));
      widgets.add(
        Row(
          children: [
            if (pedido.estado == 'reservado') ...[
              Expanded(
                child: OutlinedButton(
                  onPressed: ocupado
                      ? null
                      : () => onCambiarEstado('en_preparacion'),
                  style: outlinedStyle(
                    dark ? const Color(0xFF3F4A5C) : const Color(0xFF3F4A5C),
                    dark ? const Color(0xFF344052) : const Color(0xFFDFE4EB),
                  ),
                  child: Text(ocupado ? 'Guardando…' : 'En preparación'),
                ),
              ),
              const SizedBox(width: 9),
            ],
            Expanded(
              child: OutlinedButton(
                onPressed: ocupado
                    ? null
                    : () => onCambiarEstado('cancelado'),
                style: outlinedStyle(dangerFg, dangerLine),
                child: const Text('Cancelar'),
              ),
            ),
          ],
        ),
      );
      if (pedido.tieneSaldo) {
        widgets.add(const SizedBox(height: 9));
        widgets.add(cobrarBoton());
      }
    } else if (pedido.esCancelado) {
      widgets.add(
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: ocupado ? null : () => onCambiarEstado('reservado'),
            style: outlinedStyle(
              dark ? const Color(0xFFD9E0EA) : const Color(0xFF3F4A5C),
              dark ? const Color(0xFF344052) : const Color(0xFFDFE4EB),
            ),
            child: Text(ocupado ? 'Guardando…' : 'Reactivar pedido'),
          ),
        ),
      );
    } else if (pedido.esEntregado) {
      if (pedido.tieneSaldo) {
        widgets.add(cobrarBoton());
        widgets.add(const SizedBox(height: 6));
        widgets.add(
          Center(
            child: TextButton(
              onPressed: ocupado ? null : () => onCambiarEstado('cancelado'),
              style: TextButton.styleFrom(
                foregroundColor: dangerFg,
                textStyle: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: const Text('Cancelar pedido'),
            ),
          ),
        );
      } else {
        widgets.add(
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: greenBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '✓ Pedido entregado y pagado',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: greenFg,
              ),
            ),
          ),
        );
      }
    }

    return widgets;
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.bg, required this.fg});

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}

class _MetaLine extends StatelessWidget {
  const _MetaLine({
    required this.label,
    required this.value,
    required this.muted,
    required this.body,
  });

  final String label;
  final String value;
  final Color muted;
  final Color body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$label: ',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: body,
              ),
            ),
            TextSpan(
              text: value,
              style: TextStyle(fontSize: 12.5, color: muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _Metrica extends StatelessWidget {
  const _Metrica({
    required this.label,
    required this.value,
    required this.bg,
    required this.muted,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color bg;
  final Color muted;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
              color: muted,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
