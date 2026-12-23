import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../design_system/motion.dart';
import '../services/app_preferences.dart';
import '../services/firebase_auth_service.dart';
import '../services/entry_session.dart';
import '../services/local_store.dart';
import '../services/role_routing.dart';
import '../theme/app_theme.dart';
import '../utils/validators.dart';
import '../widgets/app_button.dart';
import '../widgets/app_text_field.dart';
import '../widgets/vetaware_brand_mark.dart';

typedef SignInFn = Future<void> Function(String email, String password);

/// Resolves the signed-in account's role for the post-login redirect.
/// Test seam; defaults to a fresh Firestore role read.
typedef RoleResolverFn = Future<String> Function();

/// Sign in: photographic header band with the headline set over the photo,
/// and an overlapping ivory form sheet — fields are visible immediately,
/// with a segmented Sign in / Create account toggle at the top of the sheet.
class LoginScreen extends StatefulWidget {
  final SignInFn? onSignIn;
  final RoleResolverFn? resolveRole;
  const LoginScreen({super.key, this.onSignIn, this.resolveRole});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  bool _rememberMe = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Remember-me prefills the email only — never a password.
    AppPreferences.rememberedEmail().then((email) {
      if (!mounted || email == null || email.isEmpty) return;
      setState(() {
        _email.text = email;
        _rememberMe = true;
      });
    });
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (_loading) return; // no double submit
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (widget.onSignIn != null) {
        await widget.onSignIn!(_email.text.trim(), _password.text);
      } else {
        await FirebaseAuthService.signIn(
          email: _email.text,
          password: _password.text,
        );
        await AppPreferences.loadForUser(FirebaseAuthService.uid ?? 'guest');
        // Swap in this account's on-device cart/orders/appointments;
        // the previous account's stay under its own UID namespace.
        await LocalStore.loadForUser(FirebaseAuthService.uid);
      }
      await AppPreferences.setRememberedEmail(_rememberMe ? _email.text : null);
      // Role-aware landing: owner → Home, doctor → doctor dashboard,
      // admin → admin dashboard. Always a fresh role read so an
      // account switch can never inherit the previous role.
      final role = widget.resolveRole != null
          ? await widget.resolveRole!()
          : widget.onSignIn != null
          ? 'owner'
          : await FirebaseAuthService.fetchRoleValue(forceRefresh: true);
      // Explicit sign-in in this session flow: refresh persistence
      // applies from here on (fresh visits show the entry first).
      EntrySession.markEntered(FirebaseAuthService.uid ?? 'role:$role');
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil(
        RoleRouting.homeRouteForRole(role),
        (route) => false,
      );
    } catch (e) {
      if (mounted) {
        setState(() => _error = FirebaseAuthService.friendlyError(e));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _forgotPassword() async {
    final emailError = Validators.email(_email.text);
    if (emailError != null) {
      setState(
        () => _error = 'Enter your email above, then tap Forgot password.',
      );
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await FirebaseAuthService.sendPasswordReset(_email.text);
      if (mounted) {
        setState(
          () => _error = 'If an account exists for that email, a reset link has been sent.',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = FirebaseAuthService.friendlyError(e));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const photoHeight = 308.0;
    const overlap = 34.0;
    return Scaffold(
      body: SingleChildScrollView(
        child: Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: photoHeight,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/images/pet_login.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: context.accentSoft,
                      child: Icon(
                        Icons.pets_rounded,
                        size: 64,
                        color: context.accentDeep,
                      ),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.30),
                          Colors.transparent,
                          context.accentDeep.withValues(alpha: 0.72),
                        ],
                        stops: const [0, 0.38, 1],
                      ),
                    ),
                  ),
                  Positioned(
                    top: MediaQuery.viewPaddingOf(context).top + 14,
                    left: AppTheme.screenPadding,
                    right: AppTheme.screenPadding,
                    child: Row(
                      children: [
                        _FrostedIconButton(
                          tooltip: 'Back',
                          icon: Icons.arrow_back_rounded,
                          onPressed: () => Navigator.maybePop(context),
                        ),
                        const Spacer(),
                        const VetAwareBrandMark(size: 40),
                      ],
                    ),
                  ),
                  Positioned(
                    left: AppTheme.screenPadding,
                    right: AppTheme.screenPadding,
                    bottom: overlap + 20,
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome back',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 36,
                            fontWeight: FontWeight.w800,
                            height: 1.08,
                            letterSpacing: -0.7,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Sign in to see your pets and their care records.',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 14.5,
                            height: 1.4,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: photoHeight - overlap),
              child: Container(
                width: double.infinity,
                constraints: BoxConstraints(
                  minHeight:
                      MediaQuery.sizeOf(context).height -
                      (photoHeight - overlap),
                ),
                decoration: BoxDecoration(
                  color: context.palette.background,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                ),
                padding: const EdgeInsets.fromLTRB(
                  AppTheme.screenPadding,
                  22,
                  AppTheme.screenPadding,
                  28,
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Clean centred logo header above the form.
                      const Center(child: VetAwareBrandMark(size: 58)),
                      const SizedBox(height: 10),
                      Text(
                        'VetAware AI',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Care for every pet, in one place.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 20),
                      _AuthToggle(
                        signInSelected: true,
                        enabled: !_loading,
                        onSignIn: () {},
                        onCreateAccount: () =>
                            Navigator.pushReplacementNamed(context, '/signup'),
                      ),
                      const SizedBox(height: 24),
                      if (_error != null) ...[
                        _ErrorBanner(message: _error!),
                        const SizedBox(height: 16),
                      ],
                      AppTextField(
                        label: 'Email',
                        hint: 'you@example.com',
                        icon: Icons.mail_outline_rounded,
                        controller: _email,
                        validator: Validators.email,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        enabled: !_loading,
                      ),
                      AppTextField(
                        label: 'Password',
                        icon: Icons.lock_outline_rounded,
                        controller: _password,
                        validator: (v) => Validators.password(v),
                        isPassword: true,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: _signIn,
                        autofillHints: const [AutofillHints.password],
                        enabled: !_loading,
                      ),
                      Row(
                        children: [
                          Checkbox(
                            value: _rememberMe,
                            onChanged: _loading
                                ? null
                                : (value) => setState(
                                    () => _rememberMe = value ?? false,
                                  ),
                          ),
                          Expanded(
                            child: GestureDetector(
                              onTap: _loading
                                  ? null
                                  : () => setState(
                                      () => _rememberMe = !_rememberMe,
                                    ),
                              child: const Text(
                                'Remember me',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: _loading ? null : _forgotPassword,
                            style: TextButton.styleFrom(
                              minimumSize: const Size(0, 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 6,
                              ),
                            ),
                            child: const Text('Forgot password?'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      AppButton(
                        label: 'Sign In',
                        icon: Icons.arrow_forward_rounded,
                        isLoading: _loading,
                        onPressed: _signIn,
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 15,
                            color: context.palette.muted,
                          ),
                          SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Your records stay private to your account.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: context.palette.muted,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Segmented Sign in / Create account switcher. The selected side is a
/// burgundy pill; tapping the other side replaces this route with its twin.
class _AuthToggle extends StatelessWidget {
  final bool signInSelected;
  final bool enabled;
  final VoidCallback onSignIn;
  final VoidCallback onCreateAccount;
  const _AuthToggle({
    required this.signInSelected,
    required this.enabled,
    required this.onSignIn,
    required this.onCreateAccount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.palette.chipFill,
        borderRadius: BorderRadius.circular(AppTheme.radiusPill),
      ),
      child: Row(
        children: [
          _segment(
            context,
            label: 'Sign in',
            selected: signInSelected,
            onTap: enabled ? onSignIn : null,
          ),
          _segment(
            context,
            label: 'Create account',
            selected: !signInSelected,
            onTap: enabled ? onCreateAccount : null,
          ),
        ],
      ),
    );
  }

  Widget _segment(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback? onTap,
  }) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radiusPill),
          onTap: onTap,
          child: AnimatedContainer(
            duration: VetMotion.duration(context, VetMotion.fast),
            constraints: const BoxConstraints(minHeight: 46),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
            decoration: BoxDecoration(
              color: selected ? context.accent : Colors.transparent,
              borderRadius: BorderRadius.circular(AppTheme.radiusPill),
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selected ? Colors.white : context.palette.muted,
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FrostedIconButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  const _FrostedIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTheme.radiusPill),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.82),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withValues(alpha: 0.7)),
          ),
          child: IconButton(
            tooltip: tooltip,
            icon: Icon(icon),
            color: context.palette.ink,
            onPressed: onPressed,
          ),
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.palette.dangerSoft,
        borderRadius: BorderRadius.circular(AppTheme.radiusPhoto),
        border: Border.all(
          color: context.palette.danger.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: 19,
            color: context.palette.danger,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: context.palette.danger,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
