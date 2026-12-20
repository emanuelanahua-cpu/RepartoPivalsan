import 'package:material_ui/material_ui.dart';

import '../api/pivalsan_api.dart';
import '../main.dart' show kBrandBrown, kBrandGreen;
import '../models/pedido.dart';
import '../utils/formato.dart';

/// Pantalla de Producción: agrega cantidades producidas al stock del día.
/// No carga ni muestra nada de pedidos o repartos.
class ProduccionScreen extends StatefulWidget {
  const ProduccionScreen({
    super.key,
    required this.serverUrl,
    required this.pin,
    required this.onCambiarArea,
  });

  final String serverUrl;
  final String pin;
  final VoidCallback onCambiarArea;

  @override
  State<ProduccionScreen> createState() => _ProduccionScreenState();
}

class _ProduccionScreenState extends State<ProduccionScreen> {
  late PivalsanApi _api;
  final Map<int, TextEditingController> _cantidades = {};

  List<Producto> _productos = const [];
  List<RegistroProduccion> _hoy = const [];
  bool _cargando = true;
  bool _guardando = false;
  bool _actualizando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _api = PivalsanApi(widget.serverUrl);
    _cargar();
  }

  @override
  void didUpdateWidget(covariant ProduccionScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.serverUrl != widget.serverUrl || oldWidget.pin != widget.pin) {
      _api = PivalsanApi(widget.serverUrl);
      _cargando = true;
      _error = null;
      _cargar();
    }
  }

  @override
  void dispose() {
    for (final c in _cantidades.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _sincronizarControles(List<Producto> productos) {
    final ids = productos.map((p) => p.id).toSet();
    for (final id in _cantidades.keys.toList()) {
      if (!ids.contains(id)) {
        _cantidades.remove(id)?.dispose();
      }
    }
    for (final p in productos) {
      _cantidades.putIfAbsent(p.id, TextEditingController.new);
    }
  }

  Future<void> _cargar({bool silencioso = false}) async {
    if (!silencioso && mounted) {
      setState(() {
        _cargando = true;
        _error = null;
      });
    }
    try {
      final res = await Future.wait([
        _api.getProduccionProductos(pin: widget.pin),
        _api.getProduccionHoy(pin: widget.pin),
      ]);
      if (!mounted) return;
      final productos = res[0] as List<Producto>;
      _sincronizarControles(productos);
      setState(() {
        _productos = productos;
        _hoy = res[1] as List<RegistroProduccion>;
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
        _error = 'No se pudieron cargar los productos.';
      });
    }
  }

  Future<void> _refrescar() async {
    setState(() => _actualizando = true);
    await _cargar(silencioso: true);
    if (!mounted) return;
    setState(() => _actualizando = false);
  }

  int _valor(int productoId) {
    final texto = _cantidades[productoId]?.text.trim() ?? '';
    final n = int.tryParse(texto) ?? 0;
    return n < 0 ? 0 : n;
  }

  void _ajustar(Producto p, int delta) {
    final nuevo = (_valor(p.id) + delta).clamp(0, 1000000);
    final ctrl = _cantidades[p.id];
    if (ctrl == null) return;
    ctrl.text = nuevo == 0 ? '' : '$nuevo';
    ctrl.selection = TextSelection.collapsed(offset: ctrl.text.length);
    setState(() {});
  }

  List<ItemNuevoPedido> get _itemsPendientes {
    final items = <ItemNuevoPedido>[];
    for (final p in _productos) {
      final n = _valor(p.id);
      if (n > 0) {
        items.add(ItemNuevoPedido(productoId: p.id, cantidad: n));
      }
    }
    return items;
  }

  int get _unidadesPendientes =>
      _itemsPendientes.fold(0, (total, item) => total + item.cantidad);

  Future<void> _guardar() async {
    FocusScope.of(context).unfocus();
    final items = _itemsPendientes;
    if (items.isEmpty || _guardando) return;
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      await _api.agregarProduccion(pin: widget.pin, items: items);
      if (!mounted) return;
      for (final c in _cantidades.values) {
        c.clear();
      }
      await _cargar(silencioso: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: const Color(0xFF2B3440),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            content: const Text('Producción guardada. El stock fue actualizado.'),
          ),
        );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'No se pudo guardar la producción.');
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  Future<void> _salir() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cambiar de área'),
        content: const Text(
          'Se cerrará Producción y volverás a la pantalla de acceso. '
          'Para entrar a Reparto se pedirá su PIN.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Salir'),
          ),
        ],
      ),
    );
    if (ok == true) widget.onCambiarArea();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final topBg = dark ? const Color(0xFF171E29) : kBrandBrown;
    final pageBg = dark ? const Color(0xFF141820) : const Color(0xFFF3F4F7);
    final textStrong = dark ? const Color(0xFFE7EBF2) : const Color(0xFF202632);
    final muted = dark ? const Color(0xFF9AA6B8) : const Color(0xFF737B89);
    final surface = dark ? const Color(0xFF1E2532) : Colors.white;
    final line = dark ? const Color(0xFF2C3647) : const Color(0xFFE4E8EE);
    final compacto = widget.serverUrl.replaceFirst(RegExp(r'^https?://'), '');
    final pendientes = _itemsPendientes.length;
    final unidades = _unidadesPendientes;

    return Scaffold(
      backgroundColor: pageBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _CabeceraProduccion(
              topBg: topBg,
              serverUrl: compacto,
              actualizando: _actualizando,
              onRefrescar: _actualizando ? null : _refrescar,
              onSalir: _salir,
            ),
            Expanded(
              child: _cargando
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null && _productos.isEmpty
                  ? _MensajeError(
                      mensaje: _error!,
                      onReintentar: _cargar,
                      onCambiarArea: _salir,
                      dark: dark,
                    )
                  : RefreshIndicator(
                      onRefresh: _refrescar,
                      color: kBrandBrown,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Producción del día · ${fechaHoyLarga()}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: muted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Escribe cuánto se produjo de cada producto. '
                            'La cantidad se suma al stock actual.',
                            style: TextStyle(fontSize: 12.5, height: 1.35, color: muted),
                          ),
                          const SizedBox(height: 12),
                          for (final p in _productos) ...[
                            _ProductoProduccionCard(
                              producto: p,
                              controller: _cantidades[p.id],
                              dark: dark,
                              surface: surface,
                              line: line,
                              strong: textStrong,
                              muted: muted,
                              onMenos: _guardando ? null : () => _ajustar(p, -1),
                              onMas: _guardando ? null : () => _ajustar(p, 1),
                              onChanged: (_) => setState(() {}),
                            ),
                            const SizedBox(height: 10),
                          ],
                          const SizedBox(height: 8),
                          Text(
                            'AGREGADO HOY',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                              color: muted,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: line),
                            ),
                            child: _hoy.isEmpty
                                ? Text(
                                    'Todavía no se agregó producción hoy.',
                                    style: TextStyle(fontSize: 13.5, color: muted),
                                  )
                                : Column(
                                    children: [
                                      for (var i = 0; i < _hoy.length; i++)
                                        Padding(
                                          padding: EdgeInsets.only(
                                            bottom: i == _hoy.length - 1 ? 0 : 8,
                                          ),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  _hoy[i].producto,
                                                  style: TextStyle(
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w600,
                                                    color: textStrong,
                                                  ),
                                                ),
                                              ),
                                              Text(
                                                '+${_hoy[i].cantidad}',
                                                style: const TextStyle(
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: kBrandGreen,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                    ],
                                  ),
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
                              ),
                              child: Text(
                                _error!,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFFB23A3A),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
            ),
            if (!_cargando && _productos.isNotEmpty)
              Container(
                decoration: BoxDecoration(
                  color: surface,
                  border: Border(top: BorderSide(color: line)),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          pendientes == 0
                              ? 'Escribe las cantidades producidas'
                              : '$pendientes ${pendientes == 1 ? 'producto' : 'productos'} · $unidades ${unidades == 1 ? 'unidad' : 'unidades'}',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: muted,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SizedBox(
                          height: 50,
                          child: FilledButton.icon(
                            onPressed: (_guardando || pendientes == 0)
                                ? null
                                : _guardar,
                            style: FilledButton.styleFrom(
                              backgroundColor: kBrandGreen,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: dark
                                  ? const Color(0xFF2C3A33)
                                  : const Color(0xFFBFD8C8),
                              disabledForegroundColor: dark
                                  ? const Color(0xFF7E9388)
                                  : Colors.white,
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
                                : const Icon(Icons.save_rounded),
                            label: Text(
                              _guardando ? 'Guardando…' : 'Guardar producción',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CabeceraProduccion extends StatelessWidget {
  const _CabeceraProduccion({
    required this.topBg,
    required this.serverUrl,
    required this.actualizando,
    required this.onRefrescar,
    required this.onSalir,
  });

  final Color topBg;
  final String serverUrl;
  final bool actualizando;
  final VoidCallback? onRefrescar;
  final VoidCallback onSalir;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: topBg,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 10, 16),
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
                    Icons.bakery_dining_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 11),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Producción Pivalsan',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 1),
                      Text(
                        'Stock y producción del día',
                        style: TextStyle(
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
                  onPressed: onRefrescar,
                  icon: actualizando
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.refresh_rounded, color: Colors.white),
                ),
                IconButton(
                  tooltip: 'Cambiar de área',
                  onPressed: onSalir,
                  icon: const Icon(Icons.lock_rounded, color: Colors.white),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.circle, color: Color(0xFF7EE3A3), size: 9),
                  const SizedBox(width: 7),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 240),
                    child: Text(
                      serverUrl,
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
          ],
        ),
      ),
    );
  }
}

class _ProductoProduccionCard extends StatelessWidget {
  const _ProductoProduccionCard({
    required this.producto,
    required this.controller,
    required this.dark,
    required this.surface,
    required this.line,
    required this.strong,
    required this.muted,
    required this.onMenos,
    required this.onMas,
    required this.onChanged,
  });

  final Producto producto;
  final TextEditingController? controller;
  final bool dark;
  final Color surface;
  final Color line;
  final Color strong;
  final Color muted;
  final VoidCallback? onMenos;
  final VoidCallback? onMas;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final fieldBg = dark ? const Color(0xFF151B24) : const Color(0xFFFBFCFD);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  producto.nombre,
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                    color: strong,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: dark
                      ? const Color(0xFF232C3B)
                      : const Color(0xFFF1E5D8),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  'Stock: ${producto.stock}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: dark ? const Color(0xFFEBD9C8) : kBrandBrown,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _BotonPaso(
                icono: Icons.remove_rounded,
                dark: dark,
                onTap: onMenos,
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 82,
                child: TextField(
                  controller: controller,
                  enabled: onMas != null,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: strong,
                  ),
                  onChanged: onChanged,
                  decoration: InputDecoration(
                    hintText: '0',
                    hintStyle: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: muted,
                    ),
                    filled: true,
                    fillColor: fieldBg,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: line),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Color(0xFF82B9FF),
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              _BotonPaso(
                icono: Icons.add_rounded,
                dark: dark,
                onTap: onMas,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'unidades producidas',
                  style: TextStyle(fontSize: 12.5, color: muted),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BotonPaso extends StatelessWidget {
  const _BotonPaso({
    required this.icono,
    required this.dark,
    required this.onTap,
  });

  final IconData icono;
  final bool dark;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 42,
      height: 42,
      child: IconButton(
        onPressed: onTap,
        padding: EdgeInsets.zero,
        style: IconButton.styleFrom(
          backgroundColor: dark
              ? const Color(0xFF232C3B)
              : const Color(0xFFF1E5D8),
          foregroundColor: dark ? const Color(0xFFEBD9C8) : kBrandBrown,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        icon: Icon(icono, size: 22),
      ),
    );
  }
}

class _MensajeError extends StatelessWidget {
  const _MensajeError({
    required this.mensaje,
    required this.onReintentar,
    required this.onCambiarArea,
    required this.dark,
  });

  final String mensaje;
  final VoidCallback onReintentar;
  final VoidCallback onCambiarArea;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final strong = dark ? const Color(0xFFE7EBF2) : const Color(0xFF202632);
    final muted = dark ? const Color(0xFF9AA6B8) : const Color(0xFF737B89);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 46, color: Color(0xFF9A622F)),
            const SizedBox(height: 12),
            Text(
              'No se pudo cargar Producción',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: strong,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              mensaje,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, color: muted),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onReintentar,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Reintentar'),
            ),
            TextButton(
              onPressed: onCambiarArea,
              child: const Text('Cambiar de área'),
            ),
          ],
        ),
      ),
    );
  }
}
