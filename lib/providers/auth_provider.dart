import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/api_service.dart';
import '../models/user.dart';

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier();
});

class AuthState {
  final AsyncValue<User?> user;
  final AsyncValue<String?> token;

  const AuthState({required this.user, required this.token});

  factory AuthState.initial() => const AuthState(
        user: AsyncValue.data(null),
        token: AsyncValue.data(null),
      );

  AuthState copyWith({AsyncValue<User?>? user, AsyncValue<String?>? token}) {
    return AuthState(
      user: user ?? this.user,
      token: token ?? this.token,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final ApiService _api;

  AuthNotifier({ApiService? api})
      : _api = api ?? ApiService(),
        super(const AuthState(
          user: AsyncValue.loading(),
          token: AsyncValue.loading(),
        )) {
    _init();
  }

  Future<void> _init() async {
    await _api.init();
    state = AuthState(
      user: AsyncValue.data(_api.currentUser),
      token: AsyncValue.data(_api.token),
    );
  }

  Future<void> login(String email, String password) async {
    final previous = state;
    state = state.copyWith(
      user: const AsyncValue.loading(),
      token: const AsyncValue.loading(),
    );
    try {
      await _api.login(email, password);
      state = AuthState(
        user: AsyncValue.data(_api.currentUser),
        token: AsyncValue.data(_api.token),
      );
    } catch (e) {
      // Conserver l'état précédent pour ne pas casser l'écran de login.
      state = previous.user.valueOrNull == null
          ? AuthState.initial()
          : previous;
      rethrow;
    }
  }

  Future<void> signup(String name, String email, String password,
      {String? phone, String? location}) async {
    final previous = state;
    state = state.copyWith(
      user: const AsyncValue.loading(),
      token: const AsyncValue.loading(),
    );
    try {
      await _api.signup(name, email, password, phone: phone, location: location);
      state = AuthState(
        user: AsyncValue.data(_api.currentUser),
        token: AsyncValue.data(_api.token),
      );
    } catch (e) {
      state = previous.user.valueOrNull == null
          ? AuthState.initial()
          : previous;
      rethrow;
    }
  }

  Future<void> logout() async {
    await _api.logout();
    state = const AuthState(
      user: AsyncValue.data(null),
      token: AsyncValue.data(null),
    );
  }

  Future<void> updateProfile(
      {String? name,
      String? email,
      String? phone,
      String? location,
      String? avatarUrl}) async {
    state = state.copyWith(user: const AsyncValue.loading());
    try {
      await _api.updateProfile(
        name: name,
        email: email,
        phone: phone,
        location: location,
        avatarUrl: avatarUrl,
      );
      state = AuthState(
        user: AsyncValue.data(_api.currentUser),
        token: AsyncValue.data(_api.token),
      );
    } catch (e, st) {
      state = state.copyWith(user: AsyncValue.error(e, st));
      rethrow;
    }
  }

  Future<void> refreshUser() async {
    state = state.copyWith(user: const AsyncValue.loading());
    try {
      await _api.refreshCurrentUser();
      state = AuthState(
        user: AsyncValue.data(_api.currentUser),
        token: AsyncValue.data(_api.token),
      );
    } catch (e, st) {
      state = state.copyWith(user: AsyncValue.error(e, st));
      rethrow;
    }
  }
}
