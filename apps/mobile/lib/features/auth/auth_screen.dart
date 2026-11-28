import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/i18n.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key, required this.register});
  final bool register;

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final session = ref.read(sessionProvider.notifier);
    try {
      if (widget.register) {
        await session.signUp(_email.text.trim(), _password.text, _name.text.trim().isEmpty ? null : _name.text.trim());
      } else {
        await session.signIn(_email.text.trim(), _password.text);
      }
      // The router redirects to onboarding or Today once the session updates.
    } catch (e) {
      setState(() => _error = friendlyError(e, ref.read(tProvider)('common.error')));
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
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const CircleAvatar(radius: 30, backgroundColor: MpColors.sage, child: Icon(Icons.spa_outlined, color: Colors.white, size: 30)),
                  const SizedBox(height: 12),
                  Text(t('app.name'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: MpColors.sage, fontWeight: FontWeight.w600)),
                  Text(t('app.tagline'), textAlign: TextAlign.center),
                  const SizedBox(height: 28),
                  Text(widget.register ? t('auth.signUp') : t('auth.signIn'), style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 16),
                  if (widget.register) ...[
                    TextFormField(controller: _name, decoration: InputDecoration(labelText: t('auth.displayName')), textInputAction: TextInputAction.next),
                    const SizedBox(height: 14),
                  ],
                  TextFormField(
                    controller: _email,
                    decoration: InputDecoration(labelText: t('auth.email')),
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    textInputAction: TextInputAction.next,
                    validator: (v) => (v ?? '').contains('@') ? null : 'Enter a valid email',
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _password,
                    obscureText: true,
                    decoration: InputDecoration(labelText: t('auth.password'), helperText: widget.register ? t('auth.passwordHint') : null),
                    autofillHints: [widget.register ? AutofillHints.newPassword : AutofillHints.password],
                    validator: (v) => (v ?? '').length >= 8 ? null : t('auth.passwordHint'),
                    onFieldSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: 16),
                  if (_error != null) ...[ErrorBanner(_error!), const SizedBox(height: 12)],
                  FilledButton(onPressed: _busy ? null : _submit, child: Text(widget.register ? t('auth.signUp') : t('auth.signIn'))),
                  TextButton(
                    onPressed: () => context.go(widget.register ? '/login' : '/register'),
                    child: Text('${widget.register ? t('auth.haveAccount') : t('auth.noAccount')} ${widget.register ? t('auth.signIn') : t('auth.signUp')}'),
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
