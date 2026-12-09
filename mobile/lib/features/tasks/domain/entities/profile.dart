import 'package:equatable/equatable.dart';

class Profile extends Equatable {
  const Profile({required this.id, required this.name, required this.roles, this.department});

  final String id;
  final String name;
  final List<String> roles;
  final String? department;

  bool get canManage => roles.contains('admin') || roles.contains('manager');

  @override
  List<Object?> get props => [id, name, roles, department];
}

class Assignee extends Equatable {
  const Assignee({required this.id, required this.name});

  final String id;
  final String name;

  @override
  List<Object?> get props => [id, name];
}
