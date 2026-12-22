import 'dart:io';

import 'package:aedify/core/storage/local_file_store.dart';
import 'package:aedify/features/exercise_library/data/custom_exercise_media_store.dart';
import 'package:aedify/features/exercise_library/domain/custom_exercise_demo_media.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory root;
  late Directory picked;
  late LocalFileStore files;
  late Set<String> referenced;
  late LocalCustomExerciseMediaStore store;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('demo_media_store_');
    picked = await Directory.systemTemp.createTemp('demo_media_picked_');
    files = LocalFileStore(basePath: root.path);
    referenced = {};
    store = LocalCustomExerciseMediaStore(
      files,
      referencedPaths: () async => referenced,
    );
  });

  tearDown(() async {
    await root.delete(recursive: true);
    await picked.delete(recursive: true);
  });

  Future<String> pickedFile(String name, int bytes) async {
    final file = File(p.join(picked.path, name));
    await file.writeAsBytes(List<int>.filled(bytes, 7));
    return file.path;
  }

  test('copies a picked photo into the private media folder', () async {
    final source = await pickedFile('IMG_1.JPG', 64);
    final path = await store.importDemo(
      sourcePath: source,
      type: DemoMediaType.photo,
    );
    expect(p.isWithin(LocalCustomExerciseMediaStore.folder, path), isTrue);
    expect(p.extension(path), '.jpg');
    expect(await File(p.join(root.path, path)).length(), 64);
    // The picked original is left for the platform picker to manage.
    expect(await File(source).exists(), isTrue);
  });

  test('rejects files over the size limit without copying', () async {
    final source = await pickedFile('big.jpg', 16);
    final small = LocalCustomExerciseMediaStore(
      _TinyLimitFiles(root.path),
      referencedPaths: () async => {},
    );
    expect(CustomExerciseMediaLimits.maxPhotoBytes, 25 * 1024 * 1024);
    expect(
      await store.importDemo(sourcePath: source, type: DemoMediaType.photo),
      isNotEmpty,
    );
    await expectLater(
      small.importDemo(sourcePath: source, type: DemoMediaType.photo),
      throwsA(CustomExerciseMediaFailure.tooLarge),
    );
  });

  test('a missing picked file is unreadable', () async {
    await expectLater(
      store.importDemo(
        sourcePath: p.join(picked.path, 'gone.mp4'),
        type: DemoMediaType.video,
      ),
      throwsA(CustomExerciseMediaFailure.unreadable),
    );
  });

  test('deletes only files inside its own folder', () async {
    final kept = File(p.join(root.path, 'media', 'other.jpg'));
    await kept.create(recursive: true);
    final path = await store.importDemo(
      sourcePath: await pickedFile('a.jpg', 8),
      type: DemoMediaType.photo,
    );
    await store.deleteDemo(p.join('media', 'other.jpg'));
    await store.deleteDemo(path);
    expect(await kept.exists(), isTrue);
    expect(await File(p.join(root.path, path)).exists(), isFalse);
  });

  test('sweeps copies no exercise refers to', () async {
    final keep = await store.importDemo(
      sourcePath: await pickedFile('keep.jpg', 8),
      type: DemoMediaType.photo,
    );
    final orphan = await store.importDemo(
      sourcePath: await pickedFile('orphan.mp4', 8),
      type: DemoMediaType.video,
    );
    referenced = {keep};
    await store.removeUnreferenced();
    expect(await File(p.join(root.path, keep)).exists(), isTrue);
    expect(await File(p.join(root.path, orphan)).exists(), isFalse);
  });
}

/// Forces the streaming size check to fail, as a file larger than the limit.
class _TinyLimitFiles extends LocalFileStore {
  _TinyLimitFiles(String basePath) : super(basePath: basePath);

  @override
  Future<void> writeManagedStream(
    String relativePath,
    Stream<List<int>> stream, {
    required int maxBytes,
  }) => super.writeManagedStream(relativePath, stream, maxBytes: 1);
}
