import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../services/entry_session.dart';
import '../services/firebase_auth_service.dart';
import '../services/role_routing.dart';

/// Observer the app registers so a guard that was covered by another
/// route (e.g. welcome under the sign-up form) re-evaluates when it
/// becomes visible again. Wire into `MaterialApp.navigatorObservers`.
final RouteObserver<PageRoute<dynamic>> vetRouteObserver =
    RouteObserver<PageRoute<dynamic>>();

/// Session snapshot the guard decides on: signed in or not, the
/// account role (`owner` / `doctor` / `admin` / …), whether the
/// user explicitly entered in this session flow (login / register /
/// Continue — a merely persisted Firebase session does not count),
/// and a display label for the welcome entry's Continue choice.
typedef GuardSession = ({
  bool signedIn,
  String? role,
  bool entered,
  String? label,
});

const GuardSession signedOutSession = (
  signedIn: false,
  role: null,
  entered: false,
  label: null,
);

/// Exposes the guard's session + explicit-Continue action to the
/// wrapped page. The welcome entry uses it to offer
/// "Continue as …" when a session was restored but the user has
/// not explicitly entered yet.
class GuardSessionScope extends InheritedWidget {
  final GuardSession session;
  final VoidCallback onContinue;

  const GuardSessionScope({
    super.key,
    required this.session,
    required this.onContinue,
    required super.child,
  });

  static GuardSessionScope? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GuardSessionScope>();

  @override
  bool updateShouldNotify(GuardSessionScope oldWidget) =>
      session != oldWidget.session;
}

/// Wraps every named route and enforces [RoleRouting]:
///
/// * signed-out users only ever see the public entry routes — a
///   protected route (direct dashboard URL included) redirects to
///   the welcome screen at `/` without rendering its child;
/// * a fresh visitor with a merely persisted Firebase session also
///   lands on the welcome entry first — no auto-enter into a
///   dashboard. Only an explicit sign-in / register / Continue in
///   this session flow enters the app; after that, refresh and
///   account switching redirect entry routes to the role home
///   (owner `/home`, doctor `/doctor-dashboard`, admin `/admin`);
/// * a dashboard opened by the wrong role redirects to that
///   account's own home, again without rendering the dashboard.
///
/// The guard listens to Firebase auth changes, so signing out or
/// switching accounts while a protected route is on screen
/// re-evaluates immediately. While the role is still being read it
/// shows a neutral loading screen rather than guessing. A guard
/// covered by another route defers its redirect until it is visible
/// again, so e.g. creating an account on top of the welcome screen
/// is never yanked away mid-sign-up; the sign-up handler navigates
/// to the new account's role home itself.
///
/// [sessionListenable] is a test seam: when provided, the guard
/// decides purely from it instead of Firebase, which is how the
/// fresh-visitor and owner/doctor/admin flows are widget-tested.
class RoleGuard extends StatefulWidget {
  final String route;
  final Widget child;
  final ValueNotifier<GuardSession>? sessionListenable;

  const RoleGuard({
    super.key,
    required this.route,
    required this.child,
    this.sessionListenable,
  });

  @override
  State<RoleGuard> createState() => _RoleGuardState();
}

class _RoleGuardState extends State<RoleGuard> with RouteAware {
  GuardSession? _session; // null while the role is being read
  String? _uid;
  int _generation = 0;
  String? _scheduledRedirect;
  StreamSubscription<User?>? _authSubscription;
  PageRoute<dynamic>? _subscribedRoute;

  /// Key the explicit-entry flag is stored under for [session]:
  /// the account uid in production, the role in override tests.
  String _entryKey(GuardSession session) =>
      _uid ?? 'role:${session.role ?? 'owner'}';

  /// Session with the effective entered flag: the snapshot's own
  /// flag, or a Continue/login recorded earlier in this session
  /// flow (EntrySession) for this account.
  GuardSession? get _effectiveSession {
    final session = _session;
    if (session == null || !session.signedIn || session.entered) {
      return session;
    }
    if (!EntrySession.hasEnteredFor(_entryKey(session))) return session;
    return (
      signedIn: true,
      role: session.role,
      entered: true,
      label: session.label,
    );
  }

  GuardSession _signedInSession(String role) => (
    signedIn: true,
    role: role,
    entered: EntrySession.hasEnteredFor(_uid),
    label: FirebaseAuthService.displayName,
  );

  @override
  void initState() {
    super.initState();
    final listenable = widget.sessionListenable;
    if (listenable != null) {
      _session = listenable.value;
      listenable.addListener(_onSessionOverride);
    } else {
      // main() awaits the first auth event before runApp, so a
      // signed-out reading here is a restored session, not a guess.
      if (!FirebaseAuthService.isSignedIn) {
        _session = signedOutSession;
        EntrySession.clear();
      } else {
        _uid = FirebaseAuthService.uid;
        final cached = FirebaseAuthService.cachedRoleValue;
        if (cached != null) _session = _signedInSession(cached);
      }
      _authSubscription = FirebaseAuthService.authStateChanges.listen(
        _onAuthChanged,
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute<dynamic> && route != _subscribedRoute) {
      if (_subscribedRoute != null) vetRouteObserver.unsubscribe(this);
      _subscribedRoute = route;
      vetRouteObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    _generation++;
    widget.sessionListenable?.removeListener(_onSessionOverride);
    _authSubscription?.cancel();
    if (_subscribedRoute != null) vetRouteObserver.unsubscribe(this);
    super.dispose();
  }

  /// Became visible again after the route above was popped: a
  /// redirect deferred while covered must fire now.
  @override
  void didPopNext() => _evaluate();

  void _onSessionOverride() {
    if (!mounted) return;
    final session = widget.sessionListenable!.value;
    if (!session.signedIn) EntrySession.clear();
    setState(() => _session = session);
    _evaluate();
  }

  void _onAuthChanged(User? user) {
    if (!mounted) return;
    if (user == null) {
      _generation++;
      _uid = null;
      EntrySession.clear();
      setState(() => _session = signedOutSession);
      _evaluate();
      return;
    }
    final accountSwitched = user.uid != _uid;
    _uid = user.uid;
    if (accountSwitched) {
      // Never decide a new account with the previous account's role
      // or explicit-entry flag.
      final cached = FirebaseAuthService.cachedRoleValue;
      setState(
        () => _session = cached == null ? null : _signedInSession(cached),
      );
      _evaluate();
    }
    _refreshRole(user.uid);
  }

  Future<void> _refreshRole(String uid) async {
    final generation = ++_generation;
    final role = await FirebaseAuthService.fetchRoleValue(forceRefresh: true);
    // Ignore stale reads: signed out, switched account, or disposed
    // while Firestore was answering.
    if (!mounted || generation != _generation || _uid != uid) return;
    final next = _signedInSession(role);
    if (_session != next) setState(() => _session = next);
    _evaluate();
  }

  /// Explicit Continue from the welcome entry: record the choice
  /// (so refresh persistence applies from now on) and enter the
  /// role home — or the originally requested route when a fresh
  /// deep link was redirected here and this role may open it.
  void _continue() {
    final session = _effectiveSession;
    if (session == null || !session.signedIn) return;
    EntrySession.markEntered(_entryKey(session));
    setState(
      () => _session = (
        signedIn: true,
        role: session.role,
        entered: true,
        label: session.label,
      ),
    );
    final intended = ModalRoute.of(context)?.settings.arguments;
    final target =
        intended is String &&
            RoleRouting.redirectFor(
                  route: intended,
                  signedIn: true,
                  role: session.role,
                  explicitEntry: true,
                ) ==
                null
        ? intended
        : RoleRouting.homeRouteForRole(session.role);
    Navigator.of(context).pushNamedAndRemoveUntil(target, (route) => false);
  }

  String? get _redirect {
    final session = _effectiveSession;
    if (session == null) return null;
    return RoleRouting.redirectFor(
      route: widget.route,
      signedIn: session.signedIn,
      role: session.role,
      explicitEntry: session.entered,
    );
  }

  bool get _isCurrentRoute {
    final route = ModalRoute.of(context);
    return route == null || route.isCurrent;
  }

  /// Schedules the redirect if one is needed and this route is the
  /// visible one. Safe to call repeatedly; the same target is only
  /// scheduled once until the decision changes.
  void _evaluate() {
    final redirect = _redirect;
    if (redirect == null) {
      _scheduledRedirect = null;
      return;
    }
    if (!_isCurrentRoute || _scheduledRedirect == redirect) return;
    _scheduledRedirect = redirect;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_isCurrentRoute) {
        _scheduledRedirect = null;
        return;
      }
      // Redirecting a fresh deep link to the welcome entry keeps
      // the intended route, so Continue can still land there.
      Navigator.of(context).pushNamedAndRemoveUntil(
        redirect,
        (route) => false,
        arguments:
            redirect == RoleRouting.welcomeRoute &&
                widget.route != RoleRouting.welcomeRoute
            ? widget.route
            : null,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    // Decide during build as well as on session changes: this covers
    // the first frame of a directly opened URL and a route revealed
    // by a pop that did not rebuild through didPopNext.
    _evaluate();
    final session = _effectiveSession;
    if (session == null || _redirect != null) {
      // Loading, or about to redirect: never render the child, so a
      // protected dashboard cannot flash for the wrong account or
      // for a fresh visitor who has not explicitly entered.
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return GuardSessionScope(
      session: session,
      onContinue: _continue,
      child: widget.child,
    );
  }
}
