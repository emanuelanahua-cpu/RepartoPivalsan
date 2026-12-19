// Utilidades de formato para Reparto Pivalsan.
// Se mantienen sin dependencias externas para que la app funcione igual en
// Android, iOS y Linux.

String dosDigitos(int n) => n.toString().padLeft(2, '0');

/// Formato de moneda en soles: S/ 1,234.50
String money(num? valor) {
  final numero = (valor ?? 0).toDouble();
  final negativo = numero < 0;
  final partes = numero.abs().toStringAsFixed(2).split('.');
  final entero = partes[0].replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
    (m) => '${m[1]},',
  );
  return '${negativo ? '-' : ''}S/ $entero.${partes[1]}';
}

String estadoLabel(String estado) {
  switch (estado) {
    case 'reservado':
      return 'Reservado';
    case 'en_preparacion':
      return 'En preparación';
    case 'entregado':
      return 'Entregado';
    case 'cancelado':
      return 'Cancelado';
    default:
      return estado;
  }
}

String estadoPagoLabel(String estadoPago) {
  switch (estadoPago) {
    case 'reservado_sin_pago':
      return 'Sin pago';
    case 'adelanto_parcial':
      return 'Adelanto parcial';
    case 'pagado_completo':
      return 'Pagado completo';
    default:
      return estadoPago.isEmpty ? 'Sin pago' : estadoPago;
  }
}

/// Da formato a las fechas que devuelve la API ("2026-12-17 22:45:19.123").
/// Las fechas de entrega guardadas a medianoche se muestran solo como día.
String fechaBonita(String? valor, {bool soloFechaSiMedianoche = false}) {
  if (valor == null || valor.trim().isEmpty) return '';
  final texto = valor.trim();
  final m = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})(?:[ T](\d{2}):(\d{2})(?::(\d{2}))?(?:\.\d+)?)?',
  ).firstMatch(texto);
  if (m == null) return texto;
  final anio = m[1]!;
  final mes = m[2]!;
  final dia = m[3]!;
  final hora = m[4];
  final minuto = m[5];
  if (hora == null) return '$dia/$mes/$anio';
  if (soloFechaSiMedianoche && hora == '00' && (minuto ?? '00') == '00') {
    return '$dia/$mes/$anio';
  }
  return '$dia/$mes ${hora.padLeft(2, '0')}:${(minuto ?? '00').padLeft(2, '0')}';
}

bool esDeHoy(String? fechaEntrega, String? fechaPedido, [DateTime? ahora]) {
  final hoy = ahora ?? DateTime.now();
  final prefijo = '${hoy.year}-${dosDigitos(hoy.month)}-${dosDigitos(hoy.day)}';
  final fecha = (fechaEntrega != null && fechaEntrega.isNotEmpty)
      ? fechaEntrega
      : (fechaPedido ?? '');
  return fecha.length >= 10 && fecha.substring(0, 10) == prefijo;
}

String fechaHoyLarga([DateTime? ahora]) {
  const dias = [
    'lunes',
    'martes',
    'miércoles',
    'jueves',
    'viernes',
    'sábado',
    'domingo',
  ];
  const meses = [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];
  final d = ahora ?? DateTime.now();
  return '${dias[d.weekday - 1]}, ${d.day} de ${meses[d.month - 1]}';
}

/// Minúsculas y sin tildes para que la búsqueda sea tolerante.
String normalizarBusqueda(String texto) {
  final minus = texto.toLowerCase();
  const cambios = {
    'á': 'a',
    'é': 'e',
    'í': 'i',
    'ó': 'o',
    'ú': 'u',
    'ü': 'u',
    'ñ': 'n',
  };
  var salida = minus;
  cambios.forEach((k, v) => salida = salida.replaceAll(k, v));
  return salida;
}

String soloDigitos(String? texto) =>
    (texto ?? '').replaceAll(RegExp(r'[^0-9]'), '');

/// Número listo para wa.me: si es un celular peruano de 9 dígitos antepone 51.
String telefonoWhatsapp(String? telefono) {
  final digitos = soloDigitos(telefono);
  if (digitos.isEmpty) return '';
  return digitos.length == 9 ? '51$digitos' : digitos;
}

const List<String> _diasSemana = [
  'lunes',
  'martes',
  'miércoles',
  'jueves',
  'viernes',
  'sábado',
  'domingo',
];
const List<String> _mesesAnio = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];

/// Fecha 'AAAA-MM-DD' para enviar a la API.
String fechaIso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${dosDigitos(d.month)}-${dosDigitos(d.day)}';

/// Fecha en palabras: "sábado, 19 de diciembre" (o con el año).
String fechaLarga(DateTime d, {bool conAnio = false}) {
  final base =
      '${_diasSemana[d.weekday - 1]}, ${d.day} de ${_mesesAnio[d.month - 1]}';
  return conAnio ? '$base de ${d.year}' : base;
}

/// Fecha corta: "19/12" (o "19/12/2026" si es de otro año).
String fechaCorta(DateTime d, [DateTime? ahora]) {
  final hoy = ahora ?? DateTime.now();
  final base = '${dosDigitos(d.day)}/${dosDigitos(d.month)}';
  return d.year == hoy.year ? base : '$base/${d.year}';
}

/// "Hoy", "Mañana" o la fecha en palabras, para la entrega de un pedido.
String etiquetaEntrega(DateTime fecha, [DateTime? ahora]) {
  final h = ahora ?? DateTime.now();
  final hoy = DateTime(h.year, h.month, h.day);
  final manana = DateTime(h.year, h.month, h.day + 1);
  final f = DateTime(fecha.year, fecha.month, fecha.day);
  if (f == hoy) return 'Hoy';
  if (f == manana) return 'Mañana';
  return fechaLarga(f);
}
