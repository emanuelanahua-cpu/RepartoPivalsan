import 'package:material_ui/material_ui.dart';

import '../api/pivalsan_api.dart';
import '../main.dart' show kBrandBrown, kBrandGreen;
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
  final Future<void> Function(String area, String pin) onAcceso;
  final Future<void> Function(String url) onServerChanged;

  @override
  State<AccesoScreen> createState() => _AccesoScreenState();
}

class _AccesoScreenState extends State<AccesoScreen> {
  Future<void> _entrar(String area) async {
    final pin = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PinSheet(
        api: PivalsanApi(widget.serverUrl),
        area: area,
      ),
    );
    if (pin == null || pin.isEmpty || !mounted) return;
    await widget.onAcceso(area, pin);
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
                    descripcion: 'Pedidos, entregas y cobros',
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
