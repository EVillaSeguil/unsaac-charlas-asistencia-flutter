/// Validadores reutilizables para formularios de autenticación y charlas.
class Validators {
  Validators._();

  static String? requiredField(String? value, {String label = 'Este campo'}) {
    if (value == null || value.trim().isEmpty) {
      return '$label es obligatorio';
    }
    return null;
  }

  static String? universityCode(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Ingresa tu código universitario';
    }
    final cleaned = value.trim();
    if (!RegExp(r'^[0-9]{6,8}$').hasMatch(cleaned)) {
      return 'El código debe tener entre 6 y 8 dígitos';
    }
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Ingresa un correo electrónico';
    }
    final cleaned = value.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(cleaned)) {
      return 'Formato de correo inválido';
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.length < 6) {
      return 'La contraseña debe tener al menos 6 caracteres';
    }
    return null;
  }

  static String? positiveNumber(String? value, {String label = 'Valor'}) {
    if (value == null || value.trim().isEmpty) {
      return '$label es obligatorio';
    }
    final parsed = double.tryParse(value.trim().replaceAll(',', '.'));
    if (parsed == null || parsed <= 0) {
      return '$label debe ser mayor a 0';
    }
    return null;
  }
}
