import 'package:flutter_application_1/models/property.dart';
import 'package:flutter_application_1/providers/compare_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Property _property(String id) => Property(
  id: id,
  ownerId: 'owner-1',
  title: 'Test flat $id',
  city: 'Bengaluru',
  pricePerMonth: 25000,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('compare selection is persisted and restored', () async {
    final first = ProviderContainer();
    addTearDown(first.dispose);
    final notifier = first.read(compareProvider.notifier);

    expect(await notifier.toggle(_property('a')), isTrue);
    expect(await notifier.toggle(_property('b')), isTrue);
    expect((first.read(compareProvider).value ?? const []).length, 2);

    final restored = await SharedPreferences.getInstance();
    expect(restored.getStringList('compare_properties'), hasLength(2));

    final second = ProviderContainer();
    addTearDown(second.dispose);
    final items = await second.read(compareProvider.future);
    expect(items.map((p) => p.id), ['a', 'b']);
  });

  test('compare basket is capped at three and can be cleared', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(compareProvider.notifier);

    expect(await notifier.toggle(_property('a')), isTrue);
    expect(await notifier.toggle(_property('b')), isTrue);
    expect(await notifier.toggle(_property('c')), isTrue);
    expect(await notifier.toggle(_property('d')), isNull);
    expect(await notifier.toggle(_property('a')), isFalse);
    expect((container.read(compareProvider).value ?? const []).length, 2);

    await notifier.clear();
    expect(container.read(compareProvider).value, isEmpty);
  });
}
