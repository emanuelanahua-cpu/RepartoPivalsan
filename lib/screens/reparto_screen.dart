import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api/pivalsan_api.dart';
import '../main.dart' show kBrandBrown, kBrandGreen;
import '../models/pedido.dart';
import '../utils/formato.dart';
import '../widgets/pedido_card.dart';
import 'config_screen.dart';
import 'nuevo_pedido_screen.dart';

enum FiltroReparto { pendientes, hoy, todos }

class RepartoScreen extends StatefulWidget {
  const RepartoScreen({
    super.key,
    required this.serverUrl,
    required this.onServerChanged,
    this.onCambiarArea,
    this.repartidor,
  });

  final String serverUrl;
  final Repartidor? repartidor;
  final Future<void> Function(String url) onServerChanged;
  final VoidCallback? onCambiarArea;

  @override
  State<RepartoScreen> createState() => _RepartoScreenState();
}

class _RepartoScreenState extends State<RepartoScreen> {
  late PivalsanApi _api;
  final TextEditingController _busquedaCtrl = TextEditingController();

  List<Pedido> _pedidos = const [];
  List<MetodoPago> _metodos = const [];
  FiltroReparto _filtro = FiltroReparto.pendientes;
  String _consulta = '';
  bool _cargando = true;
  bool _actualizando = false;
  String? _error;
  int? _ocupadoId;
  final Set<int> _expandidos = <int>{};

  @override
  void initState() {
    super.initState();
    _api = PivalsanApi(widget.serverUrl);
    _recargar();
  }

  @override
  void didUpdateWidget(covariant RepartoScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.serverUrl != widget.serverUrl) {
      _api = PivalsanApi(widget.serverUrl);
      _cargando = true;
      _error = null;
      _recargar();
    }
  }

  @override
  void dispose() {
    _busquedaCtrl.dispose();
    super.dispose();
  }

  Future<void> _recargar({bool silencioso = false}) async {
    if (!silencioso && mounted) {
      setState(() {
        _cargando = true;
        _error = null;
      });
    }
    try {
      final resultados = await Future.wait([
        _api.getPedidos(repartidorId: widget.repartidor?.id),
        _api.getMetodosPago(),
      ]);
      if (!mounted) return;
      setState(() {
        _pedidos = resultados[0] as List<Pedido>;
        _metodos = resultados[1] as List<MetodoPago>;
        _cargando = false;
        _error = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _error = 'No se pudieron cargar los pedidos.';
      });
    }
  }

  Future<void> _abrirNuevoPedido() async {
    final creado = await Navigator.of(context).push<int>(
      MaterialPageRoute(
        builder: (_) => NuevoPedidoScreen(
          api: _api,
          repartidorActual: widget.repartidor,
        ),
      ),
    );
    if (creado == null || !mounted) return;
    setState(() {
      _filtro = FiltroReparto.pendientes;
      _consulta = '';
      _busquedaCtrl.clear();
    });
    await _recargar(silencioso: true);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(
          creado > 0
              ? 'Pedido #$creado guardado. Ya aparece en Pendientes.'
              : 'Pedido guardado. Ya aparece en Pendientes.',
        ),
      ),
    );
  }

  Future<void> _refrescarVisual() async {
    setState(() => _actualizando = true);
    await _recargar(silencioso: true);
    if (!mounted) return;
    setState(() => _actualizando = false);
  }

  List<Pedido> get _visibles {
    final q = normalizarBusqueda(_consulta.trim());
    return _pedidos.where((p) {
      final pasaFiltro = switch (_filtro) {
        FiltroReparto.pendientes => p.esPendiente,
        FiltroReparto.hoy => esDeHoy(p.fechaEntrega, p.fechaPedido),
        FiltroReparto.todos => true,
      };
      if (!pasaFiltro) return false;
      if (q.isEmpty) return true;
      final texto = normalizarBusqueda(
        '${p.cliente} #${p.pedidoId} ${p.telefono ?? ''} '
        '${p.observaciones ?? ''}',
      );
      return texto.contains(q);
    }).toList();
  }

  int get _totalPendientes => _pedidos.where((p) => p.esPendiente).length;

  Future<void> _cambiarEstado(Pedido pedido, String estado) async {
    if (_ocupadoId != null) return;
    setState(() => _ocupadoId = pedido.pedidoId);
    try {
      await _api.cambiarEstado(pedido.pedidoId, estado);
      if (!mounted) return;
      _avisar(switch (estado) {
        'entregado' => 'Pedido #${pedido.pedidoId} marcado como entregado',
        'en_preparacion' => 'Pedido #${pedido.pedidoId} en preparación',
        'cancelado' => 'Pedido #${pedido.pedidoId} cancelado',
        'reservado' => 'Pedido #${pedido.pedidoId} reactivado',
        _ => 'Pedido actualizado',
      });
      await _recargar(silencioso: true);
    } on ApiException catch (e) {
      if (!mounted) return;
      _avisar(e.message, error: true);
    } finally {
      if (mounted) setState(() => _ocupadoId = null);
    }
  }

  Future<void> _abrirEntrega(Pedido pedido) async {
    if (_ocupadoId != null) return;
    final resultado = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EntregaSheet(
        api: _api,
        pedido: pedido,
        metodos: _metodos,
      ),
    );
    if (resultado == true) {
      if (!mounted) return;
      _avisar(
        pedido.tieneSaldo
            ? 'Pedido #${pedido.pedidoId} entregado y cobrado'
            : 'Pedido #${pedido.pedidoId} entregado',
      );
      await _recargar(silencioso: true);
    }
  }

  Future<void> _abrirCobro(Pedido pedido) async {
    if (_ocupadoId != null) return;
    final registrado = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CobroSheet(api: _api, pedido: pedido, metodos: _metodos),
    );
    if (registrado == true) {
      if (!mounted) return;
      _avisar('Pago registrado para ${pedido.cliente}');
      await _recargar(silencioso: true);
    }
  }

  Future<void> _abrirServidor() async {
    final nueva = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => ConfigScreen(
          initialUrl: widget.serverUrl,
          allowBack: true,
        ),
      ),
    );
    if (nueva != null && nueva.isNotEmpty && nueva != widget.serverUrl) {
      await widget.onServerChanged(nueva);
    }
  }

  Future<void> _llamar(Pedido pedido) async {
    final numero = soloDigitos(pedido.telefono);
    if (numero.isEmpty) {
      _avisar('Este cliente no tiene teléfono registrado.', error: true);
      return;
    }
    await _abrirUri(Uri(scheme: 'tel', path: numero));
  }

  Future<void> _whatsapp(Pedido pedido) async {
    final numero = telefonoWhatsapp(pedido.telefono);
    if (numero.isEmpty) {
      _avisar('Este cliente no tiene teléfono registrado.', error: true);
      return;
    }
    final texto =
        'Hola ${pedido.cliente}, le escribimos de Panadería Pivalsan por su pedido #${pedido.pedidoId}.';
    await _abrirUri(
      Uri.https('wa.me', '/$numero', {'text': texto}),
    );
  }

  Future<void> _abrirUri(Uri uri) async {
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) {
        _avisar('No se pudo abrir la aplicación correspondiente.', error: true);
      }
    } catch (_) {
      _avisar('No se pudo abrir la aplicación correspondiente.', error: true);
    }
  }

  void _avisar(String mensaje, {bool error = false}) {
    if (!mounted) return;
    final dark = Theme.of(context).brightness == Brightness.dark;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(mensaje),
          behavior: SnackBarBehavior.floating,
          backgroundColor: error
              ? const Color(0xFFB23A3A)
              : (dark ? const Color(0xFF2A3443) : const Color(0xFF2B3440)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final topBg = dark ? const Color(0xFF171E29) : kBrandBrown;
    final pageBg = dark
        ? const Color(0xFF141820)
        : const Color(0xFFF3F4F7);
    final textStrong = dark ? const Color(0xFFE7EBF2) : const Color(0xFF202632);
    final muted = dark ? const Color(0xFF9AA6B8) : const Color(0xFF737B89);
    final surface = dark ? const Color(0xFF1E2532) : Colors.white;
    final line = dark ? const Color(0xFF2C3647) : const Color(0xFFE4E8EE);
    final visibles = _visibles;

    return Scaffold(
      backgroundColor: pageBg,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _abrirNuevoPedido,
        backgroundColor: kBrandGreen,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Nuevo pedido',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _refrescarVisual,
        color: kBrandBrown,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: _Header(
                topBg: topBg,
                muted: dark ? const Color(0xFFB9C2D0) : const Color(0xFFEBD9C8),
                serverUrl: widget.serverUrl,
                repartidor: widget.repartidor,
                pendientes: _totalPendientes,
                actualizando: _actualizando,
                onServidor: _abrirServidor,
                onRefrescar: _refrescarVisual,
                onCambiarArea: widget.onCambiarArea,
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 16, 14, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _busquedaCtrl,
                      onChanged: (v) => setState(() => _consulta = v),
                      textInputAction: TextInputAction.search,
                      style: TextStyle(fontSize: 15, color: textStrong),
                      decoration: InputDecoration(
                        hintText: 'Buscar cliente o pedido…',
                        hintStyle: TextStyle(color: muted),
                        prefixIcon: Icon(Icons.search_rounded, color: muted),
                        suffixIcon: _consulta.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Limpiar búsqueda',
                                onPressed: () {
                                  _busquedaCtrl.clear();
                                  setState(() => _consulta = '');
                                },
                                icon: Icon(Icons.close_rounded, color: muted),
                              ),
                        filled: true,
                        fillColor: surface,
                        contentPadding: const EdgeInsets.symmetric(vertical: 14),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: line),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(
                            color: dark
                                ? const Color(0xFF82B9FF)
                                : kBrandBrown,
                            width: 1.6,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _Filtros(
                      filtro: _filtro,
                      dark: dark,
                      onCambio: (f) => setState(() => _filtro = f),
                    ),
                    const SizedBox(height: 14),
                    if (!_cargando && _error == null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          '${visibles.length} ${visibles.length == 1 ? 'pedido' : 'pedidos'} · ${fechaHoyLarga()}',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: muted,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (_cargando)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _MensajeEstado(
                  icono: Icons.cloud_off_rounded,
                  titulo: 'Sin conexión con la panadería',
                  texto: _error!,
                  accion: FilledButton.icon(
                    onPressed: _recargar,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Reintentar'),
                  ),
                  extra: TextButton.icon(
                    onPressed: _abrirServidor,
                    icon: const Icon(Icons.dns_rounded, size: 18),
                    label: const Text('Cambiar dirección del servidor'),
                  ),
                  dark: dark,
                ),
              )
            else if (visibles.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _MensajeEstado(
                  icono: _consulta.trim().isEmpty
                      ? Icons.inbox_rounded
                      : Icons.search_off_rounded,
                  titulo: _consulta.trim().isEmpty
                      ? (_filtro == FiltroReparto.pendientes
                            ? 'No hay pedidos pendientes'
                            : _filtro == FiltroReparto.hoy
                            ? 'No hay pedidos para hoy'
                            : 'Todavía no hay pedidos')
                      : 'Sin resultados',
                  texto: _consulta.trim().isEmpty
                      ? 'Cuando se registren pedidos aparecerán aquí. Desliza hacia abajo para actualizar.'
                      : 'Ningún pedido coincide con “${_consulta.trim()}”.',
                  dark: dark,
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 96),
                sliver: SliverList.builder(
                  itemCount: visibles.length,
                  itemBuilder: (context, i) {
                    final p = visibles[i];
                    final tieneTel =
                        p.telefono != null && p.telefono!.trim().isNotEmpty;
                    return PedidoCard(
                      key: ValueKey(p.pedidoId),
                      pedido: p,
                      ocupado: _ocupadoId == p.pedidoId,
                      expandido: _expandidos.contains(p.pedidoId),
                      onCambiarEstado: (e) => _cambiarEstado(p, e),
                      onEntregar: () => _abrirEntrega(p),
                      onCobrar: () => _abrirCobro(p),
                      onLlamar: tieneTel ? () => _llamar(p) : () {},
                      onWhatsapp: tieneTel ? () => _whatsapp(p) : () {},
                      onToggleItems: () {
                        setState(() {
                          if (!_expandidos.remove(p.pedidoId)) {
                            _expandidos.add(p.pedidoId);
                          }
                        });
                      },
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.topBg,
    required this.muted,
    required this.serverUrl,
    required this.repartidor,
    required this.pendientes,
    required this.actualizando,
    required this.onServidor,
    required this.onRefrescar,
    this.onCambiarArea,
  });

  final Color topBg;
  final Color muted;
  final String serverUrl;
  final Repartidor? repartidor;
  final int pendientes;
  final bool actualizando;
  final VoidCallback onServidor;
  final VoidCallback onRefrescar;
  final VoidCallback? onCambiarArea;

  @override
  Widget build(BuildContext context) {
    final compacto = serverUrl.replaceFirst(RegExp(r'^https?://'), '');
    return Container(
      decoration: BoxDecoration(
        color: topBg,
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(26),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 12, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(
                      Icons.local_shipping_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          repartidor?.nombre ?? 'Reparto Pivalsan',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          repartidor == null
                              ? 'Pedidos y entregas'
                              : 'Repartidor · Pedidos y entregas',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFFEBD9C8),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Actualizar',
                    onPressed: actualizando ? null : onRefrescar,
                    icon: actualizando
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(
                            Icons.refresh_rounded,
                            color: Colors.white,
                          ),
                  ),
                  if (onCambiarArea != null)
                    IconButton(
                      tooltip: 'Cambiar de área',
                      onPressed: onCambiarArea,
                      icon: const Icon(
                        Icons.lock_rounded,
                        color: Colors.white,
                      ),
                    ),
                  IconButton(
                    tooltip: 'Configurar servidor',
                    onPressed: onServidor,
                    icon: const Icon(
                      Icons.settings_rounded,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.circle,
                          color: Color(0xFF7EE3A3),
                          size: 9,
                        ),
                        const SizedBox(width: 7),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 220),
                          child: Text(
                            compacto,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      pendientes == 1
                          ? '1 pendiente'
                          : '$pendientes pendientes',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Filtros extends StatelessWidget {
  const _Filtros({
    required this.filtro,
    required this.dark,
    required this.onCambio,
  });

  final FiltroReparto filtro;
  final bool dark;
  final ValueChanged<FiltroReparto> onCambio;

  @override
  Widget build(BuildContext context) {
    final items = const [
      (FiltroReparto.pendientes, 'Pendientes'),
      (FiltroReparto.hoy, 'Hoy'),
      (FiltroReparto.todos, 'Todos'),
    ];
    final track = dark ? const Color(0xFF1E2532) : const Color(0xFFE9ECF1);
    final activeBg = dark ? const Color(0xFF3B4A61) : Colors.white;
    final activeFg = dark ? Colors.white : kBrandBrown;
    final inactiveFg = dark ? const Color(0xFF9AA6B8) : const Color(0xFF6B7482);

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: track,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (final (valor, etiqueta) in items)
            Expanded(
              child: Semantics(
                selected: filtro == valor,
                button: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(11),
                  onTap: () => onCambio(valor),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: filtro == valor ? activeBg : Colors.transparent,
                      borderRadius: BorderRadius.circular(11),
                      boxShadow: filtro == valor && !dark
                          ? const [
                              BoxShadow(
                                color: Color(0x14000000),
                                blurRadius: 6,
                                offset: Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      etiqueta,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: filtro == valor
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: filtro == valor ? activeFg : inactiveFg,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MensajeEstado extends StatelessWidget {
  const _MensajeEstado({
    required this.icono,
    required this.titulo,
    required this.texto,
    required this.dark,
    this.accion,
    this.extra,
  });

  final IconData icono;
  final String titulo;
  final String texto;
  final bool dark;
  final Widget? accion;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final strong = dark ? const Color(0xFFE7EBF2) : const Color(0xFF202632);
    final muted = dark ? const Color(0xFF9AA6B8) : const Color(0xFF737B89);
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 20, 28, 44),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 66,
                height: 66,
                decoration: BoxDecoration(
                  color: dark
                      ? const Color(0xFF222B39)
                      : const Color(0xFFF1E5D8),
                  shape: BoxShape.circle,
                ),
                child: Icon(icono, size: 32, color: const Color(0xFF9A622F)),
              ),
              const SizedBox(height: 16),
              Text(
                titulo,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: strong,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                texto,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, height: 1.45, color: muted),
              ),
              if (accion != null) ...[const SizedBox(height: 18), accion!],
              if (extra != null) ...[const SizedBox(height: 6), extra!],
            ],
          ),
        ),
      ),
    );
  }
}

/// Hoja inferior para registrar un cobro parcial o total.
class _CobroSheet extends StatefulWidget {
  const _CobroSheet({
    required this.api,
    required this.pedido,
    required this.metodos,
  });

  final PivalsanApi api;
  final Pedido pedido;
  final List<MetodoPago> metodos;

  @override
  State<_CobroSheet> createState() => _CobroSheetState();
}

class _CobroSheetState extends State<_CobroSheet> {
  late final TextEditingController _montoCtrl;
  int? _metodoId;
  bool _guardando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _montoCtrl = TextEditingController(
      text: widget.pedido.saldo.toStringAsFixed(2),
    );
    if (widget.metodos.isNotEmpty) {
      _metodoId = widget.metodos.first.id;
    }
  }

  @override
  void dispose() {
    _montoCtrl.dispose();
    super.dispose();
  }

  double? _parseMonto(String texto) {
    final limpio = texto.trim().replaceAll(' ', '').replaceAll(',', '.');
    return double.tryParse(limpio);
  }

  Future<void> _registrar() async {
    final saldo = widget.pedido.saldo;
    final monto = _parseMonto(_montoCtrl.text);
    if (_metodoId == null) {
      setState(() => _error = 'Selecciona el método de pago.');
      return;
    }
    if (monto == null || monto <= 0) {
      setState(() => _error = 'Escribe un monto mayor que 0.');
      return;
    }
    if (monto > saldo + 0.009) {
      setState(
        () => _error =
            'El monto no puede superar el saldo pendiente (${money(saldo)}).',
      );
      return;
    }
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      await widget.api.registrarPago(
        pedidoId: widget.pedido.pedidoId,
        metodoPagoId: _metodoId!,
        monto: double.parse(monto.toStringAsFixed(2)),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _guardando = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _guardando = false;
        _error = 'No se pudo registrar el pago.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final surface = dark ? const Color(0xFF1E2532) : Colors.white;
    final line = dark ? const Color(0xFF2C3647) : const Color(0xFFE2E7EF);
    final muted = dark ? const Color(0xFF9AA6B8) : const Color(0xFF737B89);
    final strong = dark ? const Color(0xFFE7EBF2) : const Color(0xFF202632);
    final body = dark ? const Color(0xFFD9E0EA) : const Color(0xFF414B5A);
    final insets = MediaQuery.of(context).viewInsets.bottom;
    final p = widget.pedido;

    return Padding(
      padding: EdgeInsets.only(bottom: insets),
      child: Container(
        decoration: BoxDecoration(
          color: surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: dark
                          ? const Color(0xFF3A4557)
                          : const Color(0xFFD9DEE6),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Pedido #${p.pedidoId}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: muted,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Cobrar a ${p.cliente}',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    color: strong,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: dark
                        ? const Color(0xFF232C3B)
                        : const Color(0xFFF7F8FA),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _ResumenMonto(
                          label: 'Total',
                          valor: money(p.total),
                          color: muted,
                          strong: body,
                        ),
                      ),
                      Expanded(
                        child: _ResumenMonto(
                          label: 'Pagado',
                          valor: money(p.totalPagado),
                          color: muted,
                          strong: body,
                        ),
                      ),
                      Expanded(
                        child: _ResumenMonto(
                          label: 'Saldo',
                          valor: money(p.saldo),
                          color: muted,
                          strong: const Color(0xFFB23A3A),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'MONTO A COBRAR',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: muted,
                  ),
                ),
                const SizedBox(height: 7),
                TextField(
                  controller: _montoCtrl,
                  enabled: !_guardando,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.done,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: strong,
                  ),
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                  decoration: InputDecoration(
                    prefixText: 'S/ ',
                    prefixStyle: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: strong,
                    ),
                    filled: true,
                    fillColor: dark
                        ? const Color(0xFF151B24)
                        : const Color(0xFFFBFCFD),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: line),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: Color(0xFF82B9FF),
                        width: 1.6,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _guardando
                        ? null
                        : () {
                            _montoCtrl.text = p.saldo.toStringAsFixed(2);
                            setState(() => _error = null);
                          },
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 34),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(Icons.done_all_rounded, size: 16),
                    label: const Text(
                      'Usar saldo completo',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'MÉTODO DE PAGO',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: muted,
                  ),
                ),
                const SizedBox(height: 8),
                if (widget.metodos.isEmpty)
                  Text(
                    'No hay métodos de pago configurados.',
                    style: TextStyle(fontSize: 13.5, color: muted),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final m in widget.metodos)
                        ChoiceChip(
                          label: Text(m.nombre),
                          selected: _metodoId == m.id,
                          onSelected: _guardando
                              ? null
                              : (_) => setState(() => _metodoId = m.id),
                          labelStyle: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: _metodoId == m.id
                                ? (dark ? Colors.white : kBrandBrown)
                                : strong,
                          ),
                          selectedColor: dark
                              ? const Color(0xFF3B4A61)
                              : const Color(0xFFF1E1D0),
                          backgroundColor: dark
                              ? const Color(0xFF232C3B)
                              : const Color(0xFFF7F8FA),
                          side: BorderSide(
                            color: _metodoId == m.id
                                ? (dark
                                      ? const Color(0xFF7C93B5)
                                      : const Color(0xFFD9B38F))
                                : line,
                          ),
                          showCheckmark: false,
                        ),
                    ],
                  ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: dark
                          ? const Color(0xFF4A2C33)
                          : const Color(0xFFFFEBEB),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: dark
                            ? const Color(0xFF70404A)
                            : const Color(0xFFF5D5D5),
                      ),
                    ),
                    child: Text(
                      _error!,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: dark
                            ? const Color(0xFFFFC1CA)
                            : const Color(0xFFB23A3A),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: _guardando ? null : _registrar,
                    style: FilledButton.styleFrom(
                      backgroundColor: kBrandGreen,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: kBrandGreen.withValues(
                        alpha: 0.65,
                      ),
                      disabledForegroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: _guardando
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.payments_rounded),
                    label: Text(
                      _guardando ? 'Guardando…' : 'Registrar pago',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: _guardando
                      ? null
                      : () => Navigator.of(context).pop(false),
                  child: const Text('Cancelar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ResumenMonto extends StatelessWidget {
  const _ResumenMonto({
    required this.label,
    required this.valor,
    required this.color,
    required this.strong,
  });

  final String label;
  final String valor;
  final Color color;
  final Color strong;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            valor,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: strong,
            ),
          ),
        ),
      ],
    );
  }
}

/// Hoja inferior para entregar un pedido: elige el método de pago y registra
/// el cobro completo del saldo pendiente en la misma operación.
class _EntregaSheet extends StatefulWidget {
  const _EntregaSheet({
    required this.api,
    required this.pedido,
    required this.metodos,
  });

  final PivalsanApi api;
  final Pedido pedido;
  final List<MetodoPago> metodos;

  @override
  State<_EntregaSheet> createState() => _EntregaSheetState();
}

class _EntregaSheetState extends State<_EntregaSheet> {
  int? _metodoId;
  bool _guardando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.metodos.isNotEmpty) {
      _metodoId = widget.metodos.first.id;
    }
  }

  Future<void> _confirmar() async {
    final p = widget.pedido;
    if (p.tieneSaldo && _metodoId == null) {
      setState(() => _error = 'Selecciona el método de pago.');
      return;
    }
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      await widget.api.entregarPedido(
        pedidoId: p.pedidoId,
        metodoPagoId: p.tieneSaldo ? _metodoId : null,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _guardando = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _guardando = false;
        _error = 'No se pudo registrar la entrega.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final surface = dark ? const Color(0xFF1E2532) : Colors.white;
    final line = dark ? const Color(0xFF2C3647) : const Color(0xFFE2E7EF);
    final muted = dark ? const Color(0xFF9AA6B8) : const Color(0xFF737B89);
    final strong = dark ? const Color(0xFFE7EBF2) : const Color(0xFF202632);
    final body = dark ? const Color(0xFFD9E0EA) : const Color(0xFF414B5A);
    final insets = MediaQuery.of(context).viewInsets.bottom;
    final p = widget.pedido;

    return Padding(
      padding: EdgeInsets.only(bottom: insets),
      child: Container(
        decoration: BoxDecoration(
          color: surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: dark
                          ? const Color(0xFF3A4557)
                          : const Color(0xFFD9DEE6),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Pedido #${p.pedidoId}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: muted,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Entregar a ${p.cliente}',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    color: strong,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: dark
                        ? const Color(0xFF232C3B)
                        : const Color(0xFFF7F8FA),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _ResumenMonto(
                          label: 'Total',
                          valor: money(p.total),
                          color: muted,
                          strong: body,
                        ),
                      ),
                      Expanded(
                        child: _ResumenMonto(
                          label: 'Pagado',
                          valor: money(p.totalPagado),
                          color: muted,
                          strong: body,
                        ),
                      ),
                      Expanded(
                        child: _ResumenMonto(
                          label: 'A cobrar',
                          valor: money(p.saldo),
                          color: muted,
                          strong: const Color(0xFFB23A3A),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                if (!p.tieneSaldo)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: dark
                          ? const Color(0xFF213E33)
                          : const Color(0xFFE7F5EC),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Este pedido no tiene saldo pendiente. Solo se marcará como entregado.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: dark
                            ? const Color(0xFF94D6B1)
                            : const Color(0xFF267347),
                      ),
                    ),
                  )
                else ...[
                  Text(
                    'MÉTODO DE PAGO',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: muted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (widget.metodos.isEmpty)
                    Text(
                      'No hay métodos de pago configurados.',
                      style: TextStyle(fontSize: 13.5, color: muted),
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final m in widget.metodos)
                          ChoiceChip(
                            label: Text(m.nombre),
                            selected: _metodoId == m.id,
                            onSelected: _guardando
                                ? null
                                : (_) => setState(() {
                                      _metodoId = m.id;
                                      _error = null;
                                    }),
                            labelStyle: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: _metodoId == m.id
                                  ? (dark ? Colors.white : kBrandBrown)
                                  : strong,
                            ),
                            selectedColor: dark
                                ? const Color(0xFF3B4A61)
                                : const Color(0xFFF1E1D0),
                            backgroundColor: dark
                                ? const Color(0xFF232C3B)
                                : const Color(0xFFF7F8FA),
                            side: BorderSide(
                              color: _metodoId == m.id
                                  ? (dark
                                        ? const Color(0xFF7C93B5)
                                        : const Color(0xFFD9B38F))
                                  : line,
                            ),
                            showCheckmark: false,
                          ),
                      ],
                    ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: dark
                          ? const Color(0xFF4A2C33)
                          : const Color(0xFFFFEBEB),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: dark
                            ? const Color(0xFF70404A)
                            : const Color(0xFFF5D5D5),
                      ),
                    ),
                    child: Text(
                      _error!,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: dark
                            ? const Color(0xFFFFC1CA)
                            : const Color(0xFFB23A3A),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: _guardando ? null : _confirmar,
                    style: FilledButton.styleFrom(
                      backgroundColor: kBrandGreen,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: kBrandGreen.withValues(
                        alpha: 0.65,
                      ),
                      disabledForegroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: _guardando
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_circle_outline_rounded),
                    label: Text(
                      _guardando
                          ? 'Guardando…'
                          : (p.tieneSaldo
                                ? 'Confirmar entrega y cobro'
                                : 'Confirmar entrega'),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: _guardando
                      ? null
                      : () => Navigator.of(context).pop(false),
                  child: const Text('Cancelar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
