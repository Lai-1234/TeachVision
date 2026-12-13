import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'theme/app_theme.dart';
import 'features/teaching/teaching_workspace.dart';
import 'features/teaching/teaching_widgets.dart';
import 'features/teaching/cloud_workspace.dart';
import 'features/teaching/teaching_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TeachVisionApp());
}

Future<FirebaseApp> initializeAccount() async {
  if (Firebase.apps.isNotEmpty) return Firebase.app();
  return Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  ).timeout(const Duration(seconds: 25));
}

class TeachVisionApp extends StatelessWidget {
  const TeachVisionApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'TeachVision',
    debugShowCheckedModeBanner: false,
    theme: TeachVisionTheme.light,
    builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
      value: TeachVisionTheme.systemOverlay,
      child: child!,
    ),
    home: const AuthGate(),
  );
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});
  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late Future<FirebaseApp?> _account = _initialize();
  TeachingStore? _store;
  String? _uid;
  TeachingStore _storeFor(User user) {
    if (_uid != user.uid) {
      _store?.dispose();
      _uid = user.uid;
      _store = CloudWorkspace(user.uid).createStore();
    }
    return _store!;
  }

  @override
  void dispose() {
    _store?.dispose();
    super.dispose();
  }

  Future<FirebaseApp?> _initialize() async {
    try {
      return await initializeAccount();
    } catch (_) {
      return null;
    }
  }

  Future<void> _openAccount() async {
    final signedIn = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const TeacherAccountPage()),
    );
    if (signedIn == true && mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const AuthGate()),
      );
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<FirebaseApp?>(
    future: _account,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TeachVisionLogo(size: 32),
                SizedBox(height: 24),
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Opening TeachVision...'),
              ],
            ),
          ),
        );
      }
      if (snapshot.data == null) {
        return Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const TeachVisionLogo(),
                  const SizedBox(height: 16),
                  const Text(
                    'Could not connect to teacher accounts. Your local records are preserved.',
                  ),
                  TextButton(
                    onPressed: () => setState(() => _account = _initialize()),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
        );
      }
      return StreamBuilder<User?>(
        stream: FirebaseAuth.instance.userChanges(),
        builder: (context, auth) {
          final user = auth.data ?? FirebaseAuth.instance.currentUser;
          if (user == null || user.isAnonymous) {
            return Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const TeachVisionLogo(size: 28),
                      const SizedBox(height: 16),
                      const Text(
                        'Sign in to open your classes and assessments.',
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _openAccount,
                        child: const Text('Teacher sign in'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
          return TeachingWorkspace(
            store: _storeFor(user),
            key: ValueKey(user.uid),
            scope: user.uid,
            displayName: user.displayName?.isNotEmpty == true
                ? user.displayName!
                : user.email?.split('@').first ?? 'Teacher',
            email: user.email,
            onAccount: null,
            onSignOut: () => FirebaseAuth.instance.signOut(),
          );
        },
      );
    },
  );
}

class TeacherAccountPage extends StatefulWidget {
  const TeacherAccountPage({super.key});
  @override
  State<TeacherAccountPage> createState() => _TeacherAccountPageState();
}

class _TeacherAccountPageState extends State<TeacherAccountPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(),
      _email = TextEditingController(),
      _password = TextEditingController();
  bool _create = false, _busy = false, _hidden = true;
  String? _error;
  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  String friendly(FirebaseAuthException e) => switch (e.code) {
    'email-already-in-use' =>
      'This email already has an account. Choose Sign in.',
    'invalid-email' => 'Enter a valid email address.',
    'weak-password' => 'Choose a password with at least six characters.',
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' => 'The email or password is incorrect.',
    'network-request-failed' => 'Check your internet connection and try again.',
    'too-many-requests' => 'Please wait a moment before trying again.',
    'operation-not-allowed' =>
      'Email accounts are not enabled for this prototype yet.',
    _ => 'Your account could not be opened. Please try again.',
  };
  Future<void> submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await initializeAccount();
      if (_create) {
        final result = await FirebaseAuth.instance
            .createUserWithEmailAndPassword(
              email: _email.text.trim(),
              password: _password.text,
            );
        await result.user?.updateDisplayName(_name.text.trim());
      } else {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: _email.text.trim(),
          password: _password.text,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => _error = friendly(e));
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Could not connect to accounts. Your saved local work remains available.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> reset() async {
    if (_busy) return;
    if (!_email.text.contains('@')) {
      setState(
        () => _error = 'Enter your email first, then choose Reset password.',
      );
      return;
    }
    setState(() => _busy = true);
    try {
      await initializeAccount();
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: _email.text.trim(),
      );
      if (mounted) {
        teachingMessage(
          context,
          'If an account exists, a reset link will be sent to this email.',
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => _error = friendly(e));
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Could not send the reset email. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const TeachVisionLogo()),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _create ? 'Create your teacher account' : 'Welcome back',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Sign in to open your private classes, assessments and pupil work. A local recovery copy is kept if an online save fails.',
                  style: TextStyle(color: AppColors.muted, height: 1.5),
                ),
                const SizedBox(height: 20),
                if (_create) ...[
                  TextFormField(
                    controller: _name,
                    decoration: const InputDecoration(
                      labelText: 'Teacher name',
                    ),
                    validator: (v) =>
                        v!.trim().isEmpty ? 'Enter your name' : null,
                  ),
                  const SizedBox(height: 16),
                ],
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  decoration: const InputDecoration(labelText: 'Email'),
                  validator: (v) =>
                      v != null &&
                          RegExp(
                            r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                          ).hasMatch(v.trim())
                      ? null
                      : 'Enter a valid email',
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _password,
                  obscureText: _hidden,
                  autofillHints: [
                    _create
                        ? AutofillHints.newPassword
                        : AutofillHints.password,
                  ],
                  decoration: InputDecoration(
                    labelText: 'Password',
                    suffixIcon: IconButton(
                      tooltip: _hidden ? 'Show password' : 'Hide password',
                      onPressed: () => setState(() => _hidden = !_hidden),
                      icon: Icon(
                        _hidden
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  validator: (v) => v == null || v.length < 6
                      ? 'Use at least six characters'
                      : null,
                  onFieldSubmitted: (_) => submit(),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      _error!,
                      style: const TextStyle(color: AppColors.dangerInk),
                    ),
                  ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _busy ? null : submit,
                  child: Text(
                    _busy
                        ? 'Connecting…'
                        : _create
                        ? 'Sign up'
                        : 'Sign in',
                  ),
                ),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                          _create = !_create;
                          _error = null;
                        }),
                  child: Text(
                    _create
                        ? 'Already registered? Sign in'
                        : 'New to TeachVision? Sign up',
                  ),
                ),
                if (!_create)
                  TextButton(
                    onPressed: _busy ? null : reset,
                    child: const Text('Reset password'),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
