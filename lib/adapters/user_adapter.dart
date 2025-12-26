import 'package:hive/hive.dart';
import '../models/user.dart';

class UserAdapter extends TypeAdapter<User> {
  @override
  final int typeId = 0;

  @override
  User read(BinaryReader reader) {
    return User(
      id: reader.readString(),
      email: reader.readString(),
      password: reader.readString(),
      username: reader.readString(),
      createdAt: DateTime.parse(reader.readString()),
    );
  }

  @override
  void write(BinaryWriter writer, User obj) {
    writer.writeString(obj.id);
    writer.writeString(obj.email);
    writer.writeString(obj.password);
    writer.writeString(obj.username);
    writer.writeString(obj.createdAt.toIso8601String());
  }
}

