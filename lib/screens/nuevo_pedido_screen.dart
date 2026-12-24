import 'package:material_ui/material_ui.dart';

import '../api/pivalsan_api.dart';
import '../main.dart' show kBrandBrown, kBrandGreen;
import '../models/pedido.dart';
import '../utils/formato.dart';

/// Pantalla para registrar un pedido desde el celular: cliente, productos y
/// fecha de entrega (hoy, mañana o cualquier fecha futura).
class NuevoPedidoScreen extends StatefulWidget {
  const NuevoPedidoScreen({
    super.key,
    required this.api,
    this.fechaInicial,
    this.repartidorActual,
  });

  final PivalsanApi api;
  final DateTime? fechaInicial;
  final Repartidor? repartidorActual;

  @override
  State<NuevoPedidoScreen> createState() => _NuevoPedidoScreenState();
}

class _NuevoPedidoScreenState extends State<NuevoPedidoScreen> {
  List<Cliente> _clientes = const [];
  List<Producto> _productos = const [];
  List<MetodoPago> _metodos = const [];
  List<Repartidor> _repartidores = const [];
  bool _cargando = true;
  String? _errorCarga;

  Cliente? _cliente;
  Repartidor? _repartidor;
  late DateTime _fecha;
  final Map<int, int> _cantidades = <int, int>{};
  final TextEditingController _obsCtrl = TextEditingController();
  bool _guardando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final hoy = _hoy;
    // Por defecto el pedido es para mañana (lo normal al cerrar el día).
    final base = widget.fechaInicial ?? DateTime(hoy.year, hoy.month, hoy.day + 1);
    _fecha = DateTime(base.year, base.month, base.day);
    _cargar();
  }

  @override
  void dispose() {
    _obsCtrl.dispose();
    super.dispose();
  }

  static DateTime get _hoy {
    final h = DateTime.now();
    return DateTime(h.year, h.month, h.day);
  }

  static DateTime get _manana {
    final h = _hoy;
    return DateTime(h.year, h.month, h.day + 1);
  }

  bool get _esHoy => _fecha == _hoy;
  bool get _esManana => _fecha == _manana;

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _errorCarga = null;
    });
    try {
      final res = await Future.wait([
        widget.api.getClientes(),
        widget.api.getProductos(),
        widget.api.getMetodosPago(),
        widget.api.getRepartidores(),
      ]);
      if (!mounted) return;
      final repartidores = res[3] as List<Repartidor>;
      Repartidor? inicial;
      final actual = widget.repartidorActual;
      if (actual != null) {
        for (final r in repartidores) {
          if (r.id == actual.id) {
            inicial = r;
            break;
          }
        }
        inicial ??= actual;
      }
      setState(() {
        _clientes = res[0] as List<Cliente>;
        _productos = res[1] as List<Producto>;
        _metodos = res[2] as List<MetodoPago>;
        _repartidores = repartidores;
        _repartidor = inicial;
        _cargando = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _errorCarga = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _errorCarga = 'No se pudieron cargar los clientes y productos.';
      });
    }
  }

  Future<void> _elegirFecha() async {
    final hoy = _hoy;
    final elegida = await showDatePicker(
      context: context,
      initialDate: _fecha.isBefore(hoy) ? hoy : _fecha,
      firstDate: hoy,
      lastDate: DateTime(hoy.year + 1, hoy.month, hoy.day),
      helpText: 'Fecha de entrega',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
    );
    if (elegida != null && mounted) {
      setState(() {
        _fecha = DateTime(elegida.year, elegida.month, elegida.day);
        _error = null;
      });
    }
  }

  Future<void> _elegirCliente() async {
    final elegido = await showModalBottomSheet<Cliente>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => _SelectorCliente(
        clientes: _clientes,
        seleccionado: _cliente,
      ),
    );
    if (elegido != null && mounted) {
      setState(() {
        _cliente = elegido;
        _error = null;
      });
    }
  }

  Future<void> _elegirRepartidor() async {
    final elegido = await showModalBottomSheet<Repartidor>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => _SelectorRepartidor(
        repartidores: _repartidores,
        seleccionado: _repartidor,
      ),
    );
    if (elegido != null && mounted) {
      setState(() {
        _repartidor = elegido;
        _error = null;
      });
    }
  }

  void _cambiarCantidad(int productoId, int delta) {
    setState(() {
      final actual = _cantidades[productoId] ?? 0;
      final nueva = actual + delta;
      if (nueva <= 0) {
        _cantidades.remove(productoId);
      } else {
        _cantidades[productoId] = nueva;
      }
      _error = null;
    });
  }

  int get _unidades => _cantidades.values.fold(0, (a, b) => a + b);

  double get _total {
    var total = 0.0;
    for (final p in _productos) {
      final c = _cantidades[p.id] ?? 0;
      if (c > 0) total += p.precio * c;
    }
    return total;
  }

  Future<void> _guardar() async {
    FocusScope.of(context).unfocus();
    if (_cliente == null) {
      setState(() => _error = 'Elige el cliente del pedido.');
      return;
    }
    if (_repartidor == null) {
      setState(() => _error = 'Elige el repartidor responsable.');
      return;
    }
    final items = <ItemNuevoPedido>[];
    for (final p in _productos) {
      final c = _cantidades[p.id] ?? 0;
      if (c > 0) items.add(ItemNuevoPedido(productoId: p.id, cantidad: c));
    }
    if (items.isEmpty) {
      setState(() => _error = 'Agrega al menos un producto al pedido.');
      return;
    }
    final pago = await showModalBottomSheet<_PagoPedido>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => _PagoPedidoSheet(
        total: _total,
        metodos: _metodos,
      ),
    );
    if (pago == null || !mounted) return;
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      final obs = _obsCtrl.text.trim();
      final id = await widget.api.crearPedido(
        clienteId: _cliente!.id,
        repartidorId: _repartidor!.id,
        fechaEntrega: fechaIso(_fecha),
        observaciones: obs.isEmpty ? null : obs,
        items: items,
        metodoPagoId: pago.metodoPagoId,
        montoPago: pago.monto > 0 ? pago.monto : null,
      );
      if (!mounted) return;
      Navigator.of(context).pop(id);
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
        _error = 'No se pudo guardar el pedido. Revisa la conexión e inténtalo otra vez.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final pageBg = dark ? const Color(0xFF141820) : const Color(0xFFF3F4F7);
    final surface = dark ? const Color(0xFF1E2532) : Colors.white;
    final textStrong = dark ? const Color(0xFFE7EBF2) : const Color(0xFF202632);
    final muted = dark ? const Color(0xFF9AA6B8) : const Color(0xFF737B89);
    final line = dark ? const Color(0xFF2C3647) : const Color(0xFFE4E8EE);

    return Scaffold(
      backgroundColor: pageBg,
      appBar: AppBar(
        title: const Text(
          'Nuevo pedido',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        backgroundColor: dark ? const Color(0xFF171E29) : kBrandBrown,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _errorCarga != null
          ? _ErrorCarga(
              mensaje: _errorCarga!,
              onReintentar: _cargar,
              dark: dark,
              muted: muted,
              textStrong: textStrong,
            )
          : SafeArea(
              top: false,
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  16,
                  16,
                  24 + MediaQuery.of(context).viewInsets.bottom,
                ),
                children: [
                  _Seccion(
                    titulo: 'Cliente',
                    surface: surface,
                    line: line,
                    textStrong: textStrong,
                    child: _Selector(
                      icono: Icons.person_rounded,
                      texto: _cliente?.nombre ?? 'Elegir cliente',
                      esPlaceholder: _cliente == null,
                      onTap: _guardando || _clientes.isEmpty
                          ? null
                          : _elegirCliente,
                      dark: dark,
                      muted: muted,
                      textStrong: textStrong,
                      line: line,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _Seccion(
                    titulo: 'Repartidor responsable',
                    surface: surface,
                    line: line,
                    textStrong: textStrong,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Selector(
                          icono: Icons.local_shipping_rounded,
                          texto: _repartidor?.nombre ??
                              'Elegir repartidor responsable',
                          esPlaceholder: _repartidor == null,
                          onTap: _guardando || _repartidores.isEmpty
                              ? null
                              : _elegirRepartidor,
                          dark: dark,
                          muted: muted,
                          textStrong: textStrong,
                          line: line,
                        ),
                        if (_repartidores.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              'Este repartidor será el responsable de entregar y cobrar el pedido.',
                              style: TextStyle(fontSize: 12, color: muted),
                            ),
                          )
                        else
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              'No hay repartidores activos. Regístralos en Trabajadores con su clave de acceso.',
                              style: TextStyle(fontSize: 12, color: muted),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _Seccion(
                    titulo: 'Fecha de entrega',
                    surface: surface,
                    line: line,
                    textStrong: textStrong,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ChoiceChip(
                              label: const Text('Hoy'),
                              selected: _esHoy,
                              onSelected: _guardando
                                  ? null
                                  : (_) => setState(() {
                                      _fecha = _hoy;
                                      _error = null;
                                    }),
                            ),
                            ChoiceChip(
                              label: const Text('Mañana'),
                              selected: _esManana,
                              onSelected: _guardando
                                  ? null
                                  : (_) => setState(() {
                                      _fecha = _manana;
                                      _error = null;
                                    }),
                            ),
                            ActionChip(
                              avatar: const Icon(
                                Icons.calendar_month_rounded,
                                size: 18,
                              ),
                              label: Text(
                                _esHoy || _esManana
                                    ? 'Elegir fecha'
                                    : fechaCorta(_fecha),
                              ),
                              onPressed: _guardando ? null : _elegirFecha,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Icon(
                              Icons.local_shipping_rounded,
                              size: 18,
                              color: kBrandBrown,
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                'Entrega: ${etiquetaEntrega(_fecha)} · '
                                '${fechaLarga(_fecha, conAnio: true)}',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: textStrong,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _Seccion(
                    titulo: 'Productos',
                    surface: surface,
                    line: line,
                    textStrong: textStrong,
                    child: Column(
                      children: [
                        if (_productos.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Text(
                              'No hay productos activos.',
                              style: TextStyle(fontSize: 13, color: muted),
                            ),
                          ),
                        for (var i = 0; i < _productos.length; i++) ...[
                          if (i > 0) Divider(height: 18, color: line),
                          _FilaProducto(
                            producto: _productos[i],
                            cantidad: _cantidades[_productos[i].id] ?? 0,
                            onMenos: _guardando
                                ? null
                                : () => _cambiarCantidad(_productos[i].id, -1),
                            onMas: _guardando
                                ? null
                                : () => _cambiarCantidad(_productos[i].id, 1),
                            dark: dark,
                            muted: muted,
                            textStrong: textStrong,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _Seccion(
                    titulo: 'Observaciones (opcional)',
                    surface: surface,
                    line: line,
                    textStrong: textStrong,
                    child: TextField(
                      controller: _obsCtrl,
                      enabled: !_guardando,
                      maxLines: 2,
                      maxLength: 250,
                      textCapitalization: TextCapitalization.sentences,
                      style: TextStyle(fontSize: 15, color: textStrong),
                      decoration: InputDecoration(
                        hintText: 'Ej.: entregar por la tarde, sin bolsa…',
                        hintStyle: TextStyle(color: muted),
                        counterText: '',
                        filled: true,
                        fillColor: dark
                            ? const Color(0xFF151B24)
                            : const Color(0xFFFBFCFD),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 13,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(13),
                          borderSide: BorderSide(color: line),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(13),
                          borderSide: const BorderSide(
                            color: Color(0xFF82B9FF),
                            width: 1.6,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
      bottomNavigationBar: (_cargando || _errorCarga != null)
          ? null
          : SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                decoration: BoxDecoration(
                  color: surface,
                  border: Border(top: BorderSide(color: line)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_error != null) ...[
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(11),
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
                            color: dark
                                ? const Color(0xFFFFC1CA)
                                : const Color(0xFFB23A3A),
                          ),
                        ),
                      ),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '$_unidades ${_unidades == 1 ? 'producto' : 'productos'}',
                                style: TextStyle(fontSize: 12, color: muted),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                money(_total),
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: textStrong,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        FilledButton.icon(
                          onPressed: _guardando ? null : _guardar,
                          style: FilledButton.styleFrom(
                            backgroundColor: kBrandGreen,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 50),
                            padding: const EdgeInsets.symmetric(horizontal: 20),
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
                            _guardando
                                ? 'Guardando…'
                                : 'Confirmar pedido',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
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

class _Seccion extends StatelessWidget {
  const _Seccion({
    required this.titulo,
    required this.surface,
    required this.line,
    required this.textStrong,
    required this.child,
  });

  final String titulo;
  final Color surface;
  final Color line;
  final Color textStrong;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            titulo.toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: const Color(0xFF9A622F),
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _Selector extends StatelessWidget {
  const _Selector({
    required this.icono,
    required this.texto,
    required this.esPlaceholder,
    required this.onTap,
    required this.dark,
    required this.muted,
    required this.textStrong,
    required this.line,
  });

  final IconData icono;
  final String texto;
  final bool esPlaceholder;
  final VoidCallback? onTap;
  final bool dark;
  final Color muted;
  final Color textStrong;
  final Color line;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF151B24) : const Color(0xFFFBFCFD),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: line),
        ),
        child: Row(
          children: [
            Icon(icono, size: 21, color: muted),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                texto,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: esPlaceholder ? FontWeight.w500 : FontWeight.w700,
                  color: esPlaceholder ? muted : textStrong,
                ),
              ),
            ),
            Icon(Icons.expand_more_rounded, color: muted),
          ],
        ),
      ),
    );
  }
}

class _FilaProducto extends StatelessWidget {
  const _FilaProducto({
    required this.producto,
    required this.cantidad,
    required this.onMenos,
    required this.onMas,
    required this.dark,
    required this.muted,
    required this.textStrong,
  });

  final Producto producto;
  final int cantidad;
  final VoidCallback? onMenos;
  final VoidCallback? onMas;
  final bool dark;
  final Color muted;
  final Color textStrong;

  @override
  Widget build(BuildContext context) {
    final activo = cantidad > 0;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                producto.nombre,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: activo ? FontWeight.w800 : FontWeight.w600,
                  color: textStrong,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                money(producto.precio),
                style: TextStyle(fontSize: 12.5, color: muted),
              ),
            ],
          ),
        ),
        if (!activo)
          TextButton.icon(
            onPressed: onMas,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Agregar'),
          )
        else
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: onMenos,
                tooltip: 'Quitar uno',
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints.tightFor(
                  width: 36,
                  height: 36,
                ),
                padding: EdgeInsets.zero,
                style: IconButton.styleFrom(
                  backgroundColor: dark
                      ? const Color(0xFF2A3443)
                      : const Color(0xFFF1E5D8),
                  foregroundColor: const Color(0xFF9A622F),
                ),
                icon: const Icon(Icons.remove_rounded, size: 19),
              ),
              SizedBox(
                width: 34,
                child: Text(
                  '$cantidad',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: textStrong,
                  ),
                ),
              ),
              IconButton(
                onPressed: onMas,
                tooltip: 'Agregar uno',
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints.tightFor(
                  width: 36,
                  height: 36,
                ),
                padding: EdgeInsets.zero,
                style: IconButton.styleFrom(
                  backgroundColor: kBrandGreen,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.add_rounded, size: 19),
              ),
            ],
          ),
      ],
    );
  }
}

class _ErrorCarga extends StatelessWidget {
  const _ErrorCarga({
    required this.mensaje,
    required this.onReintentar,
    required this.dark,
    required this.muted,
    required this.textStrong,
  });

  final String mensaje;
  final VoidCallback onReintentar;
  final bool dark;
  final Color muted;
  final Color textStrong;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 46, color: muted),
            const SizedBox(height: 12),
            Text(
              'No se pudo cargar el formulario',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: textStrong,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              mensaje,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, height: 1.45, color: muted),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onReintentar,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectorCliente extends StatefulWidget {
  const _SelectorCliente({required this.clientes, this.seleccionado});

  final List<Cliente> clientes;
  final Cliente? seleccionado;

  @override
  State<_SelectorCliente> createState() => _SelectorClienteState();
}

class _SelectorClienteState extends State<_SelectorCliente> {
  final TextEditingController _busquedaCtrl = TextEditingController();
  String _consulta = '';

  @override
  void dispose() {
    _busquedaCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final surface = dark ? const Color(0xFF1E2532) : Colors.white;
    final textStrong = dark ? const Color(0xFFE7EBF2) : const Color(0xFF202632);
    final muted = dark ? const Color(0xFF9AA6B8) : const Color(0xFF737B89);
    final line = dark ? const Color(0xFF2C3647) : const Color(0xFFE4E8EE);
    final q = normalizarBusqueda(_consulta.trim());
    final filtrados = q.isEmpty
        ? widget.clientes
        : widget.clientes
              .where(
                (c) => normalizarBusqueda(
                  '${c.nombre} ${c.telefono ?? ''}',
                ).contains(q),
              )
              .toList();

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.75,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: line,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Elegir cliente',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: textStrong,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cerrar',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, color: muted),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: TextField(
                controller: _busquedaCtrl,
                autofocus: false,
                onChanged: (v) => setState(() => _consulta = v),
                style: TextStyle(fontSize: 15, color: textStrong),
                decoration: InputDecoration(
                  hintText: 'Buscar cliente por nombre o teléfono…',
                  hintStyle: TextStyle(color: muted),
                  prefixIcon: Icon(Icons.search_rounded, color: muted),
                  filled: true,
                  fillColor: surface,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: BorderSide(color: line),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: BorderSide(color: line),
                  ),
                ),
              ),
            ),
            Expanded(
              child: filtrados.isEmpty
                  ? Center(
                      child: Text(
                        'Ningún cliente coincide.',
                        style: TextStyle(fontSize: 13.5, color: muted),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
                      itemCount: filtrados.length,
                      separatorBuilder: (_, _) => Divider(height: 1, color: line),
                      itemBuilder: (context, i) {
                        final c = filtrados[i];
                        final sel = widget.seleccionado?.id == c.id;
                        return ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          leading: CircleAvatar(
                            backgroundColor: sel
                                ? kBrandGreen
                                : (dark
                                      ? const Color(0xFF2A3443)
                                      : const Color(0xFFF1E5D8)),
                            foregroundColor: sel
                                ? Colors.white
                                : const Color(0xFF9A622F),
                            child: Text(
                              c.nombre.isEmpty
                                  ? '?'
                                  : c.nombre.characters.first.toUpperCase(),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          title: Text(
                            c.nombre,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: textStrong,
                            ),
                          ),
                          subtitle: c.telefono == null
                              ? null
                              : Text(
                                  c.telefono!,
                                  style: TextStyle(fontSize: 12.5, color: muted),
                                ),
                          trailing: sel
                              ? const Icon(
                                  Icons.check_circle_rounded,
                                  color: kBrandGreen,
                                )
                              : null,
                          onTap: () => Navigator.of(context).pop(c),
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

class _SelectorRepartidor extends StatelessWidget {
  const _SelectorRepartidor({
    required this.repartidores,
    this.seleccionado,
  });

  final List<Repartidor> repartidores;
  final Repartidor? seleccionado;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final textStrong = dark ? const Color(0xFFE7EBF2) : const Color(0xFF202632);
    final muted = dark ? const Color(0xFF9AA6B8) : const Color(0xFF737B89);
    final line = dark ? const Color(0xFF2C3647) : const Color(0xFFE4E8EE);

    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: line,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Elegir repartidor responsable',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: textStrong,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Cerrar',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close_rounded, color: muted),
                ),
              ],
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.5,
            ),
            child: repartidores.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'No hay repartidores activos.',
                      style: TextStyle(fontSize: 13.5, color: muted),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
                    itemCount: repartidores.length,
                    separatorBuilder: (_, _) => Divider(height: 1, color: line),
                    itemBuilder: (context, i) {
                      final r = repartidores[i];
                      final sel = seleccionado?.id == r.id;
                      return ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        leading: CircleAvatar(
                          backgroundColor: sel
                              ? kBrandGreen
                              : (dark
                                    ? const Color(0xFF2A3443)
                                    : const Color(0xFFF1E5D8)),
                          foregroundColor: sel
                              ? Colors.white
                              : const Color(0xFF9A622F),
                          child: Icon(
                            Icons.local_shipping_rounded,
                            size: 20,
                            color: sel
                                ? Colors.white
                                : const Color(0xFF9A622F),
                          ),
                        ),
                        title: Text(
                          r.nombre,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: textStrong,
                          ),
                        ),
                        subtitle: r.usuario == null
                            ? null
                            : Text(
                                r.usuario!,
                                style: TextStyle(fontSize: 12.5, color: muted),
                              ),
                        trailing: sel
                            ? const Icon(
                                Icons.check_circle_rounded,
                                color: kBrandGreen,
                              )
                            : null,
                        onTap: () => Navigator.of(context).pop(r),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// Resultado de la hoja de pago del pedido.
class _PagoPedido {
  const _PagoPedido({this.metodoPagoId, this.monto = 0});

  final int? metodoPagoId;
  final double monto;
}

enum _ModoPago { completo, adelanto, sinPago }

/// Hoja inferior que aparece antes de confirmar el pedido: método de pago y
/// forma de pago (completo, adelanto o dejar el saldo para la entrega).
class _PagoPedidoSheet extends StatefulWidget {
  const _PagoPedidoSheet({required this.total, required this.metodos});

  final double total;
  final List<MetodoPago> metodos;

  @override
  State<_PagoPedidoSheet> createState() => _PagoPedidoSheetState();
}

class _PagoPedidoSheetState extends State<_PagoPedidoSheet> {
  late _ModoPago _modo;
  int? _metodoId;
  final TextEditingController _montoCtrl = TextEditingController();
  String? _error;

  bool get _sinMonto => widget.total <= 0.009;
  bool get _puedePagar => widget.metodos.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _modo = _sinMonto || !_puedePagar ? _ModoPago.sinPago : _ModoPago.completo;
    if (widget.metodos.isNotEmpty) {
      _metodoId = widget.metodos.first.id;
    }
  }

  @override
  void dispose() {
    _montoCtrl.dispose();
    super.dispose();
  }

  double? get _montoAdelanto {
    final valor = double.tryParse(_montoCtrl.text.trim().replaceAll(',', '.'));
    return valor;
  }

  void _confirmar() {
    if (_sinMonto || _modo == _ModoPago.sinPago) {
      Navigator.of(context).pop(const _PagoPedido());
      return;
    }
    if (_metodoId == null) {
      setState(() => _error = 'Selecciona el método de pago.');
      return;
    }
    if (_modo == _ModoPago.completo) {
      Navigator.of(context).pop(
        _PagoPedido(metodoPagoId: _metodoId, monto: widget.total),
      );
      return;
    }
    final monto = _montoAdelanto;
    if (monto == null || monto <= 0) {
      setState(() => _error = 'Escribe el monto del adelanto.');
      return;
    }
    if (monto > widget.total + 0.001) {
      setState(() => _error = 'El adelanto no puede ser mayor que el total.');
      return;
    }
    Navigator.of(context).pop(_PagoPedido(metodoPagoId: _metodoId, monto: monto));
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
    final restante = widget.total - (_montoAdelanto ?? 0);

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
                      color: dark ? const Color(0xFF3A4557) : const Color(0xFFD9DEE6),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'PAGO DEL PEDIDO',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: muted,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  money(widget.total),
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    color: strong,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Elige cómo paga el cliente antes de confirmar.',
                  style: TextStyle(fontSize: 13, color: muted),
                ),
                const SizedBox(height: 16),
                if (_sinMonto) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: dark ? const Color(0xFF213E33) : const Color(0xFFE7F5EC),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'El pedido no tiene monto a cobrar. Se guardará sin pago.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: dark ? const Color(0xFF94D6B1) : const Color(0xFF267347),
                      ),
                    ),
                  ),
                ] else if (!_puedePagar) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: dark ? const Color(0xFF4A3A23) : const Color(0xFFFFF6E8),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'No hay métodos de pago configurados. El pedido se guardará con saldo pendiente.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: dark ? const Color(0xFFE8C48D) : const Color(0xFF8C5F19),
                      ),
                    ),
                  ),
                ] else ...[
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
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final m in widget.metodos)
                        ChoiceChip(
                          label: Text(m.nombre),
                          selected: _metodoId == m.id,
                          onSelected: (_) => setState(() {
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
                  const SizedBox(height: 16),
                  Text(
                    'FORMA DE PAGO',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: muted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _OpcionPago(
                        etiqueta: 'Pago completo',
                        seleccionada: _modo == _ModoPago.completo,
                        dark: dark,
                        onTap: () => setState(() {
                          _modo = _ModoPago.completo;
                          _error = null;
                        }),
                      ),
                      _OpcionPago(
                        etiqueta: 'Adelanto',
                        seleccionada: _modo == _ModoPago.adelanto,
                        dark: dark,
                        onTap: () => setState(() {
                          _modo = _ModoPago.adelanto;
                          _error = null;
                        }),
                      ),
                      _OpcionPago(
                        etiqueta: 'Sin pago ahora',
                        seleccionada: _modo == _ModoPago.sinPago,
                        dark: dark,
                        onTap: () => setState(() {
                          _modo = _ModoPago.sinPago;
                          _error = null;
                        }),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (_modo == _ModoPago.completo)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: dark ? const Color(0xFF213E33) : const Color(0xFFE7F5EC),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Se registrará el pago completo de ${money(widget.total)}. El pedido quedará pagado.',
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: dark ? const Color(0xFF94D6B1) : const Color(0xFF267347),
                        ),
                      ),
                    )
                  else if (_modo == _ModoPago.adelanto) ...[
                    TextField(
                      controller: _montoCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() => _error = null),
                      decoration: InputDecoration(
                        labelText: 'Monto del adelanto',
                        prefixText: 'S/ ',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      restante > 0
                          ? 'Saldo pendiente: ${money(restante)}'
                          : 'El adelanto cubre todo el pedido.',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: restante > 0 ? const Color(0xFFB23A3A) : kBrandGreen,
                      ),
                    ),
                  ] else
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: dark ? const Color(0xFF232C3B) : const Color(0xFFF7F8FA),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'El pedido quedará con saldo pendiente para cobrarlo en la entrega.',
                        style: TextStyle(fontSize: 13, height: 1.4, color: body),
                      ),
                    ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: dark ? const Color(0xFF4A2C33) : const Color(0xFFFFEBEB),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: dark ? const Color(0xFF70404A) : const Color(0xFFF5D5D5),
                      ),
                    ),
                    child: Text(
                      _error!,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: dark ? const Color(0xFFFFC1CA) : const Color(0xFFB23A3A),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: _confirmar,
                    style: FilledButton.styleFrom(
                      backgroundColor: kBrandGreen,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.check_circle_outline_rounded),
                    label: Text(
                      _sinMonto || _modo == _ModoPago.sinPago
                          ? 'Confirmar pedido'
                          : 'Confirmar pedido y pago',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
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

class _OpcionPago extends StatelessWidget {
  const _OpcionPago({
    required this.etiqueta,
    required this.seleccionada,
    required this.dark,
    required this.onTap,
  });

  final String etiqueta;
  final bool seleccionada;
  final bool dark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(etiqueta),
      selected: seleccionada,
      onSelected: (_) => onTap(),
      labelStyle: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: seleccionada
            ? (dark ? Colors.white : kBrandBrown)
            : (dark ? const Color(0xFFE7EBF2) : const Color(0xFF202632)),
      ),
      selectedColor: dark ? const Color(0xFF3B4A61) : const Color(0xFFF1E1D0),
      backgroundColor: dark ? const Color(0xFF232C3B) : const Color(0xFFF7F8FA),
      side: BorderSide(
        color: seleccionada
            ? (dark ? const Color(0xFF7C93B5) : const Color(0xFFD9B38F))
            : (dark ? const Color(0xFF2C3647) : const Color(0xFFE2E7EF)),
      ),
      showCheckmark: false,
    );
  }
}
