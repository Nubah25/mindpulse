import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/i18n.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';

/// Sign in. Creating an account is the separate SignupScreen.
class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;
  var _live = AutovalidateMode.disabled; // after the first try, a message goes away as soon as its field is right

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _live = AutovalidateMode.onUserInteraction);
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final session = ref.read(sessionProvider.notifier);
    try {
      await session.signIn(_email.text.trim(), _password.text);
      // The router redirects to onboarding or Today once the session updates.
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e, ref.read(tProvider)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _form,
                autovalidateMode: _live,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const CircleAvatar(radius: 30, backgroundColor: MpColors.sage, child: Icon(Icons.spa_outlined, color: Colors.white, size: 30)),
                  const SizedBox(height: 12),
                  Text(t('app.name'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: MpColors.sage, fontWeight: FontWeight.w600)),
                  Text(t('app.tagline'), textAlign: TextAlign.center),
                  const SizedBox(height: 28),
                  Text(t('auth.signIn'), style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _email,
                    decoration: InputDecoration(labelText: t('auth.email')),
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    textInputAction: TextInputAction.next,
                    validator: (v) => (v ?? '').contains('@') ? null : t('signup.errors.email'),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _password,
                    obscureText: true,
                    decoration: InputDecoration(labelText: t('auth.password')),
                    autofillHints: const [AutofillHints.password],
                    validator: (v) => (v ?? '').length >= 8 ? null : t('auth.passwordHint'),
                    onFieldSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: 16),
                  if (_error != null) ...[ErrorBanner(_error!), const SizedBox(height: 12)],
                  FilledButton(onPressed: _busy ? null : _submit, child: Text(t('auth.signIn'))),
                  TextButton(
                    onPressed: () => context.go('/register'),
                    child: Text('${t('auth.noAccount')} ${t('auth.signUp')}'),
                  ),
                  const SizedBox(height: 16),
                  const Disclaimer(),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
