import 'package:material_ui/material_ui.dart';

import '../api/pivalsan_api.dart';
import '../main.dart' show kBrandBrown, kBrandGreen;
import '../models/pedido.dart';
import 'config_screen.dart';

/// Pantalla inicial para elegir el área de trabajo dentro de la app.
/// Cada área pide su PIN: así quien trabaja en Producción no ve Reparto
/// y viceversa.
class AccesoScreen extends StatefulWidget {
  const AccesoScreen({
    super.key,
    required this.serverUrl,
    required this.onAcceso,
    required this.onServerChanged,
  });

  final String serverUrl;
  final Future<void> Function(String area, String pin, Repartidor? repartidor) onAcceso;
  final Future<void> Function(String url) onServerChanged;

  @override
  State<AccesoScreen> createState() => _AccesoScreenState();
}

class _AccesoScreenState extends State<AccesoScreen> {
  Future<void> _entrar(String area) async {
    final api = PivalsanApi(widget.serverUrl);
    if (area == 'reparto') {
      final datos = await showModalBottomSheet<_AccesoResultado>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _RepartidorSheet(api: api),
      );
      if (datos == null || !mounted) return;
      await widget.onAcceso('reparto', datos.pin, datos.repartidor);
      return;
    }
    final pin = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PinSheet(api: api, area: area),
    );
    if (pin == null || pin.isEmpty || !mounted) return;
    await widget.onAcceso(area, pin, null);
  }

  Future<void> _cambiarServidor() async {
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

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final pageBg = dark ? const Color(0xFF141820) : const Color(0xFFF3F4F7);
    final surface = dark ? const Color(0xFF1E2532) : Colors.white;
    final line = dark ? const Color(0xFF2C3647) : const Color(0xFFE4E8EE);
    final strong = dark ? const Color(0xFFE7EBF2) : const Color(0xFF202632);
    final muted = dark ? const Color(0xFF9AA6B8) : const Color(0xFF737B89);
    final compacto = widget.serverUrl.replaceFirst(RegExp(r'^https?://'), '');

    return Scaffold(
      backgroundColor: pageBg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 26, 20, 26),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          color: kBrandBrown,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x222B1A0D),
                              blurRadius: 14,
                              offset: Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.bakery_dining_rounded,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pivalsan',
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                                color: strong,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Elige tu área de trabajo',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  _TarjetaArea(
                    icono: Icons.local_shipping_rounded,
                    titulo: 'Reparto',
                    descripcion: 'Entra con tu nombre y clave personal',
                    color: kBrandGreen,
                    surface: surface,
                    line: line,
                    strong: strong,
                    muted: muted,
                    onTap: () => _entrar('reparto'),
                  ),
                  const SizedBox(height: 14),
                  _TarjetaArea(
                    icono: Icons.bakery_dining_rounded,
                    titulo: 'Producción',
                    descripcion: 'Agregar lo producido del día y actualizar el stock',
                    color: kBrandBrown,
                    surface: surface,
                    line: line,
                    strong: strong,
                    muted: muted,
                    onTap: () => _entrar('produccion'),
                  ),
                  const SizedBox(height: 26),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: line),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.circle,
                          color: Color(0xFF2F9E5B),
                          size: 9,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            compacto,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: strong,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextButton.icon(
                    onPressed: _cambiarServidor,
                    icon: const Icon(Icons.dns_rounded, size: 18),
                    label: const Text('Cambiar dirección del servidor'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TarjetaArea extends StatelessWidget {
  const _TarjetaArea({
    required this.icono,
    required this.titulo,
    required this.descripcion,
    required this.color,
    required this.surface,
    required this.line,
    required this.strong,
    required this.muted,
    required this.onTap,
  });

  final IconData icono;
  final String titulo;
  final String descripcion;
  final Color color;
  final Color surface;
  final Color line;
  final Color strong;
  final Color muted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 16, 14, 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: line),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(icono, color: color, size: 27),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        color: strong,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      descripcion,
                      style: TextStyle(fontSize: 13.2, height: 1.35, color: muted),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: muted, size: 26),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccesoResultado {
  const _AccesoResultado({required this.pin, this.repartidor});

  final String pin;
  final Repartidor? repartidor;
}

/// Hoja de acceso para Reparto: cada repartidor entra con su nombre/usuario y
/// su clave personal. También permite el acceso de encargado con el PIN.
class _RepartidorSheet extends StatefulWidget {
  const _RepartidorSheet({required this.api});

  final PivalsanApi api;

  @override
  State<_RepartidorSheet> createState() => _RepartidorSheetState();
}

class _RepartidorSheetState extends State<_RepartidorSheet> {
  final TextEditingController _usuarioCtrl = TextEditingController();
  final TextEditingController _claveCtrl = TextEditingController();
  final TextEditingController _pinCtrl = TextEditingController();
  bool _modoPin = false;
  bool _validando = false;
  String? _error;

  @override
  void dispose() {
    _usuarioCtrl.dispose();
    _claveCtrl.dispose();
    _pinCtrl.dispose();
    super.dispose();
  }

  Future<void> _ingresar() async {
    if (_modoPin) {
      final pin = _pinCtrl.text.trim();
      if (pin.isEmpty) {
        setState(() => _error = 'Escribe el PIN.');
        return;
      }
      setState(() {
        _validando = true;
        _error = null;
      });
      try {
        await widget.api.validarAcceso(area: 'reparto', pin: pin);
        if (!mounted) return;
        Navigator.of(context).pop(_AccesoResultado(pin: pin));
      } on ApiException catch (e) {
        if (!mounted) return;
        setState(() {
          _validando = false;
          _error = e.message;
        });
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _validando = false;
          _error = 'No se pudo validar el PIN. Intenta de nuevo.';
        });
      }
      return;
    }
    final usuario = _usuarioCtrl.text.trim();
    final clave = _claveCtrl.text.trim();
    if (usuario.isEmpty || clave.isEmpty) {
      setState(() => _error = 'Escribe tu nombre y tu clave.');
      return;
    }
    setState(() {
      _validando = true;
      _error = null;
    });
    try {
      final rep = await widget.api.validarRepartidor(
        nombre: usuario,
        clave: clave,
      );
      if (!mounted) return;
      Navigator.of(context).pop(_AccesoResultado(pin: '', repartidor: rep));
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _validando = false;
        _error = e.message;
        _claveCtrl.clear();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _validando = false;
        _error = 'No se pudo validar el acceso. Intenta de nuevo.';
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
    final insets = MediaQuery.of(context).viewInsets.bottom;
    final inputFill = dark ? const Color(0xFF151B24) : const Color(0xFFFBFCFD);

    InputDecoration deco(String hint, {IconData? icono}) => InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: muted),
      prefixIcon: icono == null ? null : Icon(icono, color: muted),
      filled: true,
      fillColor: inputFill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: dark ? const Color(0xFF82B9FF) : kBrandBrown,
          width: 1.6,
        ),
      ),
    );

    return Padding(
      padding: EdgeInsets.only(bottom: insets),
      child: Container(
        decoration: BoxDecoration(
          color: surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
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
                  _modoPin ? 'Ingresar a Reparto' : 'Ingresar como repartidor',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    color: strong,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  _modoPin
                      ? 'Escribe el PIN de reparto'
                      : 'Entra con tu nombre y tu clave personal',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13.5, color: muted),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: dark
                        ? const Color(0xFF151B24)
                        : const Color(0xFFEEF1F5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _BotonModo(
                          texto: 'Repartidor',
                          activo: !_modoPin,
                          dark: dark,
                          onTap: _validando
                              ? null
                              : () => setState(() {
                                  _modoPin = false;
                                  _error = null;
                                }),
                        ),
                      ),
                      Expanded(
                        child: _BotonModo(
                          texto: 'Encargado (PIN)',
                          activo: _modoPin,
                          dark: dark,
                          onTap: _validando
                              ? null
                              : () => setState(() {
                                  _modoPin = true;
                                  _error = null;
                                }),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (_modoPin)
                  TextField(
                    controller: _pinCtrl,
                    autofocus: true,
                    enabled: !_validando,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 6,
                      color: strong,
                    ),
                    onSubmitted: (_) => _ingresar(),
                    onChanged: (_) {
                      if (_error != null) setState(() => _error = null);
                    },
                    decoration: deco('••••'),
                  )
                else ...[
                  TextField(
                    controller: _usuarioCtrl,
                    autofocus: true,
                    enabled: !_validando,
                    textInputAction: TextInputAction.next,
                    style: TextStyle(fontSize: 15, color: strong),
                    onChanged: (_) {
                      if (_error != null) setState(() => _error = null);
                    },
                    decoration: deco(
                      'Tu nombre o usuario',
                      icono: Icons.person_rounded,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _claveCtrl,
                    enabled: !_validando,
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    style: TextStyle(fontSize: 15, color: strong),
                    onSubmitted: (_) => _ingresar(),
                    onChanged: (_) {
                      if (_error != null) setState(() => _error = null);
                    },
                    decoration: deco(
                      'Tu clave',
                      icono: Icons.lock_rounded,
                    ),
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFB23A3A),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  height: 50,
                  child: FilledButton.icon(
                    onPressed: _validando ? null : _ingresar,
                    style: FilledButton.styleFrom(
                      backgroundColor: kBrandBrown,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: _validando
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.login_rounded),
                    label: Text(
                      _validando ? 'Validando…' : 'Ingresar',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                TextButton(
                  onPressed: _validando
                      ? null
                      : () => Navigator.of(context).pop(),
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

class _BotonModo extends StatelessWidget {
  const _BotonModo({
    required this.texto,
    required this.activo,
    required this.dark,
    required this.onTap,
  });

  final String texto;
  final bool activo;
  final bool dark;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: activo
              ? (dark ? const Color(0xFF2A3443) : Colors.white)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          boxShadow: activo && !dark
              ? const [
                  BoxShadow(
                    color: Color(0x141E2A3D),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          texto,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: activo
                ? (dark ? Colors.white : const Color(0xFF202632))
                : (dark ? const Color(0xFF9AA6B8) : const Color(0xFF556070)),
          ),
        ),
      ),
    );
  }
}

class _PinSheet extends StatefulWidget {
  const _PinSheet({required this.api, required this.area});

  final PivalsanApi api;
  final String area;

  @override
  State<_PinSheet> createState() => _PinSheetState();
}

class _PinSheetState extends State<_PinSheet> {
  final TextEditingController _pinCtrl = TextEditingController();
  bool _validando = false;
  String? _error;

  @override
  void dispose() {
    _pinCtrl.dispose();
    super.dispose();
  }

  Future<void> _ingresar() async {
    final pin = _pinCtrl.text.trim();
    if (pin.isEmpty) {
      setState(() => _error = 'Escribe el PIN.');
      return;
    }
    setState(() {
      _validando = true;
      _error = null;
    });
    try {
      await widget.api.validarAcceso(area: widget.area, pin: pin);
      if (!mounted) return;
      Navigator.of(context).pop(pin);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _validando = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _validando = false;
        _error = 'No se pudo validar el PIN. Intenta de nuevo.';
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
    final esReparto = widget.area == 'reparto';
    final insets = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: insets),
      child: Container(
        decoration: BoxDecoration(
          color: surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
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
                  esReparto ? 'Ingresar a Reparto' : 'Ingresar a Producción',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    color: strong,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  esReparto
                      ? 'Escribe el PIN de reparto'
                      : 'Escribe el PIN de producción',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13.5, color: muted),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: _pinCtrl,
                  autofocus: true,
                  enabled: !_validando,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 6,
                    color: strong,
                  ),
                  onSubmitted: (_) => _ingresar(),
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                  decoration: InputDecoration(
                    hintText: '••••',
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
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFB23A3A),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  height: 50,
                  child: FilledButton.icon(
                    onPressed: _validando ? null : _ingresar,
                    style: FilledButton.styleFrom(
                      backgroundColor: kBrandBrown,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: _validando
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.lock_open_rounded),
                    label: Text(
                      _validando ? 'Validando…' : 'Ingresar',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                TextButton(
                  onPressed: _validando
                      ? null
                      : () => Navigator.of(context).pop(),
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
