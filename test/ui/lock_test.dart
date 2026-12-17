import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

Future<void> pin(WidgetTester tester, String digits) async {
  for (final d in digits.split('')) {
    await ketukTeks(tester, d);
  }
}

void main() {
  Future<Harness> berPin(WidgetTester tester) => pumpMinta(tester);

  testWidgets('tanpa PIN beranda langsung terbuka', (tester) async {
    await pumpMinta(tester);
    expect(find.text('Masukkan PIN'), findsNothing);
    expect(find.text('Jatah aman hari ini'), findsOneWidget);
  });

  testWidgets('dengan PIN aplikasi terkunci sampai PIN benar', (tester) async {
    final h = await berPin(tester);
    await h.state.setPin('1234');
    h.state.lock();
    await tester.pumpAndSettle();

    expect(find.text('Masukkan PIN'), findsOneWidget);
    await pin(tester, '0000');
    await ketukTeks(tester, 'Buka');
    expect(find.text('PIN salah'), findsOneWidget);
    expect(find.text('Masukkan PIN'), findsOneWidget);

    await pin(tester, '1234');
    await ketukTeks(tester, 'Buka');
    expect(find.text('Masukkan PIN'), findsNothing);
    expect(find.text('Jatah aman hari ini'), findsOneWidget);
  });

  testWidgets('layar kunci tidak membocorkan saldo di belakangnya', (tester) async {
    final h = await berPin(tester);
    await h.state.setPin('1234');
    h.state.lock();
    await tester.pumpAndSettle();
    expect(find.text('Rp 93.000').hitTestable(), findsNothing);
  });

  testWidgets('aplikasi ke latar belakang mengunci lagi', (tester) async {
    final h = await berPin(tester);
    await h.state.setPin('1234');
    expect(find.text('Masukkan PIN'), findsNothing);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pumpAndSettle();
    expect(find.text('Masukkan PIN'), findsOneWidget);
  });

  testWidgets('tombol hapus menghapus satu angka', (tester) async {
    final h = await berPin(tester);
    await h.state.setPin('1234');
    h.state.lock();
    await tester.pumpAndSettle();
    await pin(tester, '12399');
    await ketukKunci(tester, 'pin-hapus');
    await ketukKunci(tester, 'pin-hapus');
    await pin(tester, '4');
    await ketukTeks(tester, 'Buka');
    expect(find.text('Masukkan PIN'), findsNothing);
  });
}
