import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_projek_1/controllers/display_controller.dart';
import 'package:flutter_projek_1/controllers/reading_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  test('penanda baca hanya maju dan hilang dari daftar saat selesai', () async {
    await ReadingController.clear();

    await ReadingController.save('Sel', 0.01); // terlalu sedikit
    expect(ReadingController.get('Sel'), isNull);

    await ReadingController.save('Sel', 0.6);
    await ReadingController.save('Sel', 0.2); // gulir ke atas
    expect(ReadingController.get('Sel')!.percent, 60);
    expect(ReadingController.unfinishedTitles(), ['Sel']);

    await ReadingController.save('Sel', 1);
    expect(ReadingController.get('Sel')!.finished, isTrue);
    expect(ReadingController.unfinishedTitles(), isEmpty);
  });

  test('pengaturan tampilan tersimpan', () async {
    await DisplayController.setTextScale(1.15);
    DisplayController.textScale.value = 1.0;
    await DisplayController.init();
    expect(DisplayController.textScale.value, 1.15);
  });
}
