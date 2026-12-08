import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rs_sta_admin_app/core/files/data/download_store_impl.dart';

void main() {
  late Directory root;
  setUp(() async => root = await Directory.systemTemp.createTemp('store'));
  tearDown(() async {
    if (await root.exists()) await root.delete(recursive: true);
  });

  DownloadStoreImpl store({DateTime? now}) => DownloadStoreImpl(
    baseDirectory: () async => root,
    now: () => now ?? DateTime.now(),
  );

  test('saves under downloads/ with a safe name and replaces it', () async {
    final s = store();
    final path = await s.save(Uint8List.fromList([1, 2]), 'a/b:c.pdf');
    expect(path, '${root.path}/downloads/a_b_c.pdf');
    await s.save(Uint8List.fromList([3]), 'a/b:c.pdf');
    expect(await File(path).readAsBytes(), [3]);
  });

  test('prune removes only files older than the limit', () async {
    final s = store();
    final old = File(await s.save(Uint8List(1), 'old.pdf'));
    final fresh = File(await s.save(Uint8List(1), 'new.pdf'));
    await old.setLastModified(DateTime.now().subtract(const Duration(days: 2)));
    await s.prune();
    expect(await old.exists(), isFalse);
    expect(await fresh.exists(), isTrue);
  });

  test('clear removes the folder; prune and clear cope with none', () async {
    final s = store();
    await s.prune();
    await s.save(Uint8List(1), 'x.pdf');
    await s.clear();
    expect(await Directory('${root.path}/downloads').exists(), isFalse);
    await s.clear();
  });
}
