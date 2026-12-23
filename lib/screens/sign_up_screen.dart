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

typedef SignUpFn = Future<void> Function(
  String name,
  String email,
  String password,
  UserRole role,
);

/// Create account: photographic header band with the headline set over the
/// photo, and an overlapping ivory form sheet — fields are visible
/// immediately, with a segmented Sign in / Create account toggle at the
/// top of the sheet.
class SignUpScreen extends StatefulWidget {
  final SignUpFn? onSignUp;

  /// Role preselected from the welcome screen's owner/doctor choice.
  /// Still changeable on this screen; only owner/doctor exist here,
  /// so registration can never create an admin account.
  final UserRole initialRole;
  const SignUpScreen({
    super.key,
    this.onSignUp,
    this.initialRole = UserRole.owner,
  });
  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;
  String? _error;
  late UserRole _role = widget.initialRole;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _createAccount() async {
    if (_loading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (widget.onSignUp != null) {
        await widget.onSignUp!(
          _name.text.trim(),
          _email.text.trim(),
          _password.text,
          _role,
        );
      } else {
        await FirebaseAuthService.createAccount(
          displayName: _name.text,
          email: _email.text,
          password: _password.text,
          role: _role,
        );
        await AppPreferences.loadForUser(FirebaseAuthService.uid ?? 'guest');
        // New account starts with its own (empty) local namespace.
        await LocalStore.loadForUser(FirebaseAuthService.uid);
      }
      // Explicit registration in this session flow.
      EntrySession.markEntered(
        FirebaseAuthService.uid ?? 'role:${_role.value}',
      );
      if (!mounted) return;
      // Land in the new account's own workspace: doctors go straight
      // to the doctor dashboard, owners to Home.
      Navigator.of(context).pushNamedAndRemoveUntil(
        RoleRouting.homeRouteForRole(_role.value),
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

  @override
  Widget build(BuildContext context) {
    const photoHeight = 272.0;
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
                    'assets/images/pet_signup.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: context.accentSoft,
                      child: Icon(
                        Icons.pets_rounded,
                        size: 56,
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
                          'Create your account',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 34,
                            fontWeight: FontWeight.w800,
                            height: 1.08,
                            letterSpacing: -0.7,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Your pets and records stay private to your account.',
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
                        signInSelected: false,
                        enabled: !_loading,
                        onSignIn: () =>
                            Navigator.pushReplacementNamed(context, '/login'),
                        onCreateAccount: () {},
                      ),
                      const SizedBox(height: 24),
                      if (_error != null) ...[
                        _ErrorBanner(message: _error!),
                        const SizedBox(height: 16),
                      ],
                      AppTextField(
                        label: 'Full name',
                        icon: Icons.person_outline_rounded,
                        controller: _name,
                        validator: Validators.fullName,
                        maxLength: Validators.maxNameLength,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.name],
                        enabled: !_loading,
                      ),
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
                        hint: 'At least 8 characters',
                        icon: Icons.lock_outline_rounded,
                        controller: _password,
                        validator: (v) =>
                            Validators.password(v, isSignUp: true),
                        isPassword: true,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.newPassword],
                        enabled: !_loading,
                      ),
                      AppTextField(
                        label: 'Confirm password',
                        icon: Icons.lock_outline_rounded,
                        controller: _confirm,
                        validator: (v) =>
                            Validators.confirmPassword(v, _password.text),
                        isPassword: true,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: _createAccount,
                        enabled: !_loading,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'I AM JOINING AS',
                        style: TextStyle(
                          color: context.palette.muted,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.4,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          for (final role in UserRole.values) ...[
                            Expanded(
                              child: _RoleCard(
                                role: role,
                                selected: _role == role,
                                enabled: !_loading,
                                onTap: () => setState(() => _role = role),
                              ),
                            ),
                            if (role != UserRole.values.last)
                              const SizedBox(width: 12),
                          ],
                        ],
                      ),
                      const SizedBox(height: 18),
                      AppButton(
                        label: 'Sign Up',
                        icon: Icons.arrow_forward_rounded,
                        isLoading: _loading,
                        onPressed: _createAccount,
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
                              'Only you can see your pets and records.',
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

/// Owner / Doctor role picker card (role is stored in Firestore
/// `users/{uid}.role` at sign-up).
class _RoleCard extends StatelessWidget {
  final UserRole role;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;
  const _RoleCard({
    required this.role,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: 'Join as ${role.label}',
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: enabled ? onTap : null,
        child: AnimatedContainer(
          duration: VetMotion.duration(context, VetMotion.fast),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: selected ? p.primarySoft : p.fieldFill,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? p.primary : p.border,
              width: selected ? 2 : 1.2,
            ),
          ),
          child: Column(
            children: [
              Icon(
                role == UserRole.doctor
                    ? Icons.medical_services_rounded
                    : Icons.pets_rounded,
                color: p.primary,
                size: 26,
              ),
              const SizedBox(height: 8),
              Text(
                role.label,
                style: TextStyle(
                  color: p.ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
              Text(
                role == UserRole.doctor
                    ? 'Care for patients'
                    : 'Care for my pets',
                style: TextStyle(color: p.muted, fontSize: 11.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
