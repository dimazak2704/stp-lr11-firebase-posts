import 'package:firebase_posts_app/data/image_storage.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Snapshot extends Mock implements TaskSnapshot {}

void main() {
  TaskSnapshot snap(int done, int total) {
    final s = _Snapshot();
    when(() => s.bytesTransferred).thenReturn(done);
    when(() => s.totalBytes).thenReturn(total);
    return s;
  }

  test('uploadProgress рахує частку завантаженого', () {
    expect(uploadProgress(snap(0, 400)), 0);
    expect(uploadProgress(snap(100, 400)), 0.25);
    expect(uploadProgress(snap(400, 400)), 1);
  });

  test('uploadProgress не ділить на нуль, поки розмір невідомий', () {
    expect(uploadProgress(snap(0, 0)), 0);
    expect(uploadProgress(snap(0, -1)), 0);
  });
}
