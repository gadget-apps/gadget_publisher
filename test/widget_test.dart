import 'package:flutter_test/flutter_test.dart';

import 'package:gadget_publisher/core/app_colors.dart';

void main() {
  test('paleta verde do Publisher', () {
    expect(AppColors.primary.toARGB32(), 0xFF00C853);
    expect(AppColors.text.toARGB32(), 0xFF1B5E20);
  });
}
