/// Universal-entry routing decisions, kept pure (no Flutter/Firebase
/// imports) so the whole owner/doctor/admin matrix is unit-testable.
///
/// Rules:
/// * Signed-out users land on the welcome screen at `/` and may open
///   only the public entry routes. Any protected route (including a
///   directly typed dashboard URL) redirects back to `/`.
/// * A persisted Firebase session alone never auto-enters the app:
///   a fresh visitor who has not explicitly signed in / registered /
///   tapped Continue in this session flow (`explicitEntry == false`)
///   sees the welcome entry first, and protected URLs redirect
///   there too. Only after that explicit choice does refresh
///   persistence apply (see EntrySession).
/// * Signed-in users who have explicitly entered and open `/`,
///   `/welcome` or `/landing` (refresh, or after switching accounts)
///   are redirected to their role's home: owner → `/home`, doctor →
///   `/doctor-dashboard`, admin → `/admin` (clinic/shelter/vendor →
///   their workspace).
/// * `/login` and `/signup` stay reachable while signed in so a
///   different account can be used on the same device; the sign-in /
///   sign-up handlers then redirect by the new account's role.
/// * Dashboards are role-locked: `/doctor-dashboard` and
///   `/doctor-tools` are doctor-only, `/admin` is admin-only, and the
///   clinic/shelter/vendor workspaces belong to that role (admins may
///   open them too). A mismatch redirects to the account's own home —
///   the dashboard itself is never rendered.
/// * Registration can only ever create `owner` or `doctor` accounts.
///   There is no self-service admin: [signupRoleValue] rejects every
///   other value, and admin is granted only by an existing admin or
///   in the Firebase console (enforced again in `firestore.rules`).
abstract final class RoleRouting {
  static const String welcomeRoute = '/';
  static const String loginRoute = '/login';
  static const String signupRoute = '/signup';

  /// Routes a signed-out user may open.
  static const Set<String> publicRoutes = {
    '/',
    '/welcome',
    '/landing',
    '/login',
    '/signup',
  };

  /// Entry routes that bounce a signed-in user to their role home.
  /// (Login/signup are deliberately excluded: account switching.)
  static const Set<String> entryRoutes = {'/', '/welcome', '/landing'};

  /// Every protected route the router knows about. Unknown routes are
  /// not redirected; they show the route-error screen instead.
  static const Set<String> protectedRoutes = {
    '/home',
    '/pets',
    '/discover',
    '/health',
    '/messages',
    '/check',
    '/learn',
    '/profile',
    '/search',
    '/store',
    '/cart',
    '/orders',
    '/appointments',
    '/doctors',
    '/doctor-dashboard',
    '/doctor-tools',
    '/admin',
    '/care-tools',
    '/medications',
    '/family-sharing',
    '/emergency-qr',
    '/lost-found',
    '/reviews',
    '/clinic-workspace',
    '/shelter-workspace',
    '/vendor-workspace',
    '/pet-profile',
    '/notifications',
    '/notification-settings',
    '/theme-settings',
    '/sound-settings',
    '/statistics',
  };

  /// Dashboard route → the only account role allowed to open it.
  /// Admins may additionally open the clinic/shelter/vendor
  /// workspaces, but not the doctor dashboard (that workspace is the
  /// doctor's own patients/appointments) and nobody but an admin may
  /// open `/admin`.
  static const Map<String, String> dashboardRoles = {
    '/doctor-dashboard': 'doctor',
    '/doctor-tools': 'doctor',
    '/admin': 'admin',
    '/clinic-workspace': 'clinic',
    '/shelter-workspace': 'shelter',
    '/vendor-workspace': 'vendor',
  };

  /// Where an account with [role] lands after sign-in, sign-up, a
  /// refresh at the root, or an account switch. Unknown/legacy roles
  /// are treated as pet owners.
  static String homeRouteForRole(String? role) => switch (role) {
    'doctor' => '/doctor-dashboard',
    'admin' => '/admin',
    'clinic' => '/clinic-workspace',
    'shelter' => '/shelter-workspace',
    'vendor' => '/vendor-workspace',
    _ => '/home',
  };

  /// The only roles self-registration may create. Returns null for
  /// anything else (`admin` included) so callers fall back to owner.
  static String? signupRoleValue(Object? argument) => switch (argument) {
    'owner' => 'owner',
    'doctor' => 'doctor',
    _ => null,
  };

  /// Redirect target for opening [route] in the given session, or
  /// null when the route may be shown as-is.
  ///
  /// [explicitEntry] is whether the user explicitly signed in /
  /// registered / continued in this session flow. Without it, a
  /// restored session is treated as a fresh visitor: the welcome
  /// entry is shown and protected routes redirect to it.
  static String? redirectFor({
    required String? route,
    required bool signedIn,
    String? role,
    bool explicitEntry = false,
  }) {
    if (route == null) return null;
    if (publicRoutes.contains(route)) {
      if (signedIn && explicitEntry && entryRoutes.contains(route)) {
        return homeRouteForRole(role);
      }
      return null;
    }
    if (!protectedRoutes.contains(route)) return null; // unknown route
    if (!signedIn || !explicitEntry) return welcomeRoute;
    final requiredRole = dashboardRoles[route];
    if (requiredRole != null && role != requiredRole) {
      final adminMayOpenWorkspace =
          role == 'admin' &&
          requiredRole != 'doctor' &&
          requiredRole != 'admin';
      if (!adminMayOpenWorkspace) return homeRouteForRole(role);
    }
    return null;
  }
}
