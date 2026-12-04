import '../../models/api_models.dart';
import '../data.dart';

export '../data.dart' show indianDigits;

/// "₹1,178.82": rupees with Indian grouping and paise.
/// "₹499" for whole rupees, "₹588.82" with paise: the app said "₹499.00"
/// where the plans and the website say "₹499" (QA 4 Dec 2026).
String money(dynamic value) {
  final fixed = asDouble(value).toStringAsFixed(2);
  final dot = fixed.indexOf('.');
  final paise = fixed.substring(dot);
  return '₹${indianDigits(int.parse(fixed.substring(0, dot)))}${paise == '.00' ? '' : paise}';
}

String percent(dynamic value) =>
    asDouble(value).toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');

/// Tax values come from the server; never recalculate the payable amount.
List<({String label, double amount})> taxLines(
  Json values, {
  bool invoice = false,
}) {
  final suffix = invoice ? '_amount' : '';
  final gst = asDouble(values[invoice ? 'gst_amount' : 'gst']);
  if (gst <= 0) return [];
  final rate = asDouble(values['gst_percent']);
  final cgst = values['cgst$suffix'];
  final sgst = values['sgst$suffix'];
  final igst = values['igst$suffix'];
  if (asDouble(cgst) > 0) {
    return [
      (label: 'CGST (${percent(rate / 2)}%)', amount: asDouble(cgst)),
      (label: 'SGST (${percent(rate / 2)}%)', amount: asDouble(sgst)),
    ];
  }
  if (asDouble(igst) > 0) {
    return [(label: 'IGST (${percent(rate)}%)', amount: asDouble(igst))];
  }
  return [(label: 'GST (${percent(rate)}%)', amount: gst)];
}
