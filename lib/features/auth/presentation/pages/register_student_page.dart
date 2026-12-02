import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/utils/validators.dart';
import '../providers/auth_provider.dart';

class RegisterStudentPage extends ConsumerStatefulWidget {
  const RegisterStudentPage({super.key});

  @override
  ConsumerState<RegisterStudentPage> createState() =>
      _RegisterStudentPageState();
}

class _RegisterStudentPageState extends ConsumerState<RegisterStudentPage> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _schoolController = TextEditingController(
    text: 'Ing. Informática y de Sistemas',
  );
  final _passwordController = TextEditingController();
  String _selectedSemester = 'X Semestre';

  static const _semesters = [
    'I Semestre',
    'II Semestre',
    'III Semestre',
    'IV Semestre',
    'V Semestre',
    'VI Semestre',
    'VII Semestre',
    'VIII Semestre',
    'IX Semestre',
    'X Semestre',
  ];

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _schoolController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await ref.read(authProvider.notifier).registerStudent(
          fullName: _nameController.text,
          universityCode: _codeController.text,
          email: _emailController.text,
          school: _schoolController.text,
          semester: _selectedSemester,
          password: _passwordController.text,
        );
    if (ok && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Registro de Estudiante')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Datos del Estudiante de Pregrado',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _codeController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Código Universitario',
                            hintText: 'Ej. 204815',
                            prefixIcon: Icon(Icons.numbers_rounded),
                          ),
                          onChanged: (val) {
                            if (_emailController.text.isEmpty ||
                                _emailController.text.endsWith('@unsaac.edu.pe')) {
                              final clean = val.trim();
                              if (clean.isNotEmpty) {
                                _emailController.text = '$clean@unsaac.edu.pe';
                              }
                            }
                          },
                          validator: Validators.universityCode,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Apellidos y Nombres',
                            hintText: 'Ej. Quispe Mamani, Juan Carlos',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          validator: (v) => Validators.requiredField(
                            v,
                            label: 'El nombre completo',
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Correo Institucional',
                            hintText: 'codigo@unsaac.edu.pe',
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                          validator: Validators.email,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _schoolController,
                          decoration: const InputDecoration(
                            labelText: 'Escuela Profesional',
                            prefixIcon: Icon(Icons.account_balance_outlined),
                          ),
                          validator: (v) => Validators.requiredField(
                            v,
                            label: 'La escuela profesional',
                          ),
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedSemester,
                          decoration: const InputDecoration(
                            labelText: 'Ciclo / Semestre',
                            prefixIcon: Icon(Icons.school_outlined),
                          ),
                          items: _semesters
                              .map(
                                (s) => DropdownMenuItem(
                                  value: s,
                                  child: Text(s),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _selectedSemester = val);
                            }
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: true,
                          decoration: const InputDecoration(
                            labelText: 'Contraseña',
                            prefixIcon: Icon(Icons.lock_outline),
                          ),
                          validator: Validators.password,
                        ),
                        if (authState.errorMessage != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppTheme.dangerRed.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              authState.errorMessage!,
                              style: const TextStyle(
                                color: AppTheme.dangerRed,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        ElevatedButton(
                          onPressed: authState.isLoading ? null : _register,
                          child: authState.isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Crear cuenta e ingresar'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
