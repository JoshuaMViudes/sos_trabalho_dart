import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sos_trabalho/screens/signup_screen.dart';

void main() {
  group('CustomMaskFormatter', () {
    final cpf = CustomMaskFormatter(mask: '###.###.###-##');

    test('formats digits typed progressively', () {
      final formatted = cpf.formatEditUpdate(
        const TextEditingValue(text: '123'),
        const TextEditingValue(
          text: '1234',
          selection: TextSelection.collapsed(offset: 4),
        ),
      );

      expect(formatted.text, '123.4');
      expect(formatted.selection, const TextSelection.collapsed(offset: 5));
    });

    test('formats pasted CPF and limits it to the mask length', () {
      final formatted = cpf.formatEditUpdate(
        const TextEditingValue(),
        const TextEditingValue(
          text: '123456789012345',
          selection: TextSelection.collapsed(offset: 15),
        ),
      );

      expect(formatted.text, '123.456.789-01');
      expect(formatted.selection, const TextSelection.collapsed(offset: 14));
    });

    test('keeps formatting after deleting a digit', () {
      final formatted = cpf.formatEditUpdate(
        const TextEditingValue(
          text: '123.456',
          selection: TextSelection.collapsed(offset: 7),
        ),
        const TextEditingValue(
          text: '123.45',
          selection: TextSelection.collapsed(offset: 6),
        ),
      );

      expect(formatted.text, '123.45');
      expect(formatted.selection, const TextSelection.collapsed(offset: 6));
    });

    test('supports CNPJ and phone masks', () {
      final cnpj = CustomMaskFormatter(mask: '##.###.###/####-##');
      final phone = CustomMaskFormatter(mask: '(##) #####-####');

      expect(
        cnpj
            .formatEditUpdate(
              const TextEditingValue(),
              const TextEditingValue(text: '12345678000199'),
            )
            .text,
        '12.345.678/0001-99',
      );
      expect(
        phone
            .formatEditUpdate(
              const TextEditingValue(),
              const TextEditingValue(text: '11987654321'),
            )
            .text,
        '(11) 98765-4321',
      );
    });
  });
}
