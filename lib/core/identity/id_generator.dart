import 'package:uuid/uuid.dart';

abstract interface class IdGenerator {
  String next();
}

final class UuidGenerator implements IdGenerator {
  const UuidGenerator();

  @override
  String next() => const Uuid().v4();
}
