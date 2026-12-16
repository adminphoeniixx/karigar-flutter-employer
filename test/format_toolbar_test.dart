import 'package:employer_kariger_app/widgets/format_toolbar.dart';
import 'package:employer_kariger_app/widgets/formatted_text.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// Bold and bullet points in a job's description and note (16 Dec 2026),
// the same **bold** and "• " format the website writes.
TextEditingValue _at(String text, int start, [int? end]) => TextEditingValue(
  text: text,
  selection: TextSelection(baseOffset: start, extentOffset: end ?? start),
);

void main() {
  test('Bold wraps the selection and takes the marks off again', () {
    final bold = TextFormat.bold(_at('Need a tailor', 7, 13));
    expect(bold.text, 'Need a **tailor**');
    expect(TextFormat.bold(bold).text, 'Need a tailor');
  });

  test('Bold with nothing picked leaves the cursor between the marks', () {
    final value = TextFormat.bold(_at('Pay ', 4));
    expect(value.text, 'Pay ****');
    expect(value.selection.baseOffset, 6);
  });

  test('Bullets mark every picked line, and a second tap removes them', () {
    final on = TextFormat.bullets(_at('Intro\nOwn machine\n2 years', 6, 23));
    expect(on.text, 'Intro\n• Own machine\n• 2 years');
    final off = TextFormat.bullets(
      on.copyWith(
        selection: const TextSelection(baseOffset: 6, extentOffset: 29),
      ),
    );
    expect(off.text, 'Intro\nOwn machine\n2 years');
  });

  test('Bullets on an empty line start a list', () {
    final value = TextFormat.bullets(_at('Intro\n', 6));
    expect(value.text, 'Intro\n• ');
    expect(value.selection.baseOffset, 8);
  });

  test('Enter continues a bullet list and an empty bullet ends it', () {
    final formatter = BulletListFormatter();
    final old = _at('• Own machine', 13);
    final next = formatter.formatEditUpdate(old, _at('• Own machine\n', 14));
    expect(next.text, '• Own machine\n• ');
    final ended = formatter.formatEditUpdate(
      next,
      _at('• Own machine\n• \n', 17),
    );
    expect(ended.text, '• Own machine\n');
  });

  test('the preview shows the note without its marks', () {
    expect(
      FormattedTextParser.plain('**Bring** scissors\n- Aadhaar'),
      'Bring scissors\n• Aadhaar',
    );
  });
}
