import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/app_providers.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/usecases/auth_usecases.dart';

class AuthState {
  const AuthState({
    this.user,
    this.isLoading = false,
    this.isInitialized = false,
    this.errorMessage,
  });

  final UserEntity? user;
  final bool isLoading;
  final bool isInitialized;
  final String? errorMessage;

  AuthState copyWith({
    UserEntity? user,
    bool clearUser = false,
    bool? isLoading,
    bool? isInitialized,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      isLoading: isLoading ?? this.isLoading,
      isInitialized: isInitialized ?? this.isInitialized,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  late final LoginUseCase _loginUseCase;
  late final RegisterStudentUseCase _registerUseCase;
  late final GetCurrentUserUseCase _getCurrentUserUseCase;
  late final LogoutUseCase _logoutUseCase;

  @override
  AuthState build() {
    final repo = ref.watch(authRepositoryProvider);
    _loginUseCase = LoginUseCase(repo);
    _registerUseCase = RegisterStudentUseCase(repo);
    _getCurrentUserUseCase = GetCurrentUserUseCase(repo);
    _logoutUseCase = LogoutUseCase(repo);

    Future.microtask(restoreSession);
    return const AuthState();
  }

  Future<void> restoreSession() async {
    try {
      final user = await _getCurrentUserUseCase();
      state = state.copyWith(
        user: user,
        clearUser: user == null,
        isInitialized: true,
        clearError: true,
      );
    } catch (_) {
      state = state.copyWith(isInitialized: true);
    }
  }

  Future<bool> login({
    required String identifier,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final user = await _loginUseCase(
        identifier: identifier,
        password: password,
      );
      state = state.copyWith(
        user: user,
        isLoading: false,
        isInitialized: true,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
      return false;
    }
  }

  Future<bool> registerStudent({
    required String fullName,
    required String universityCode,
    required String email,
    required String school,
    required String semester,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final user = await _registerUseCase(
        fullName: fullName,
        universityCode: universityCode,
        email: email,
        school: school,
        semester: semester,
        password: password,
      );
      state = state.copyWith(
        user: user,
        isLoading: false,
        isInitialized: true,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
      return false;
    }
  }

  Future<void> logout() async {
    await _logoutUseCase();
    state = state.copyWith(clearUser: true, clearError: true);
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);
