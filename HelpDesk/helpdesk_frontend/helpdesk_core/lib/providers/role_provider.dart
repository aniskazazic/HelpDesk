import '../models/role.dart';
import 'base_provider.dart';

class RoleProvider extends BaseProvider<Role> {
  RoleProvider() : super("Role");

  @override
  Role fromJson(dynamic json) => Role.fromJson(json);
}
