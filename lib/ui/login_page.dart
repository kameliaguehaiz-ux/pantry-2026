import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:pantry/blocs/auth_cubit.dart';
import 'package:pantry/ui/widgets/login_form.dart';


class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Connexion')),
      body: BlocConsumer<AuthCubit, AuthState>(
        // Une fois connecté, on quitte l'écran.
        listenWhen: (previous, current) =>
            !previous.isSignedIn && current.isSignedIn,
        listener: (context, state) => context.go('/'),
        builder: (context, state) => Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: LoginForm(
                busy: state.busy,
                errorText: state.error,
                onSubmit: (username, password) => unawaited(
                  context.read<AuthCubit>().signIn(username, password),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}