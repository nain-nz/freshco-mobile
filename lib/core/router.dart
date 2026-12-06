import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:dashboard/core/app_prefs.dart';
import 'package:dashboard/data/models/product.dart';
import 'package:dashboard/data/repositories/alert_repository.dart';
import 'package:dashboard/data/repositories/auth_repository.dart';
import 'package:dashboard/data/repositories/product_repository.dart';
import 'package:dashboard/data/repositories/sensor_repository.dart';
import 'package:dashboard/data/repositories/setting_repository.dart';
import 'package:dashboard/data/services/api_service.dart';
import 'package:dashboard/data/services/local_storage_service.dart';
import 'package:dashboard/data/services/mqtt_service.dart';
import 'package:dashboard/ui/admin/admin_home_screen.dart';
import 'package:dashboard/ui/admin/admin_product_screen.dart';
import 'package:dashboard/ui/admin/admin_product_view_model.dart';
import 'package:dashboard/ui/admin/admin_products_view_model.dart';
import 'package:dashboard/ui/admin/admin_user_screen.dart';
import 'package:dashboard/ui/admin/admin_user_view_model.dart';
import 'package:dashboard/ui/admin/admin_users_view_model.dart';
import 'package:dashboard/ui/alerts/alerts_screen.dart';
import 'package:dashboard/ui/alerts/alerts_view_model.dart';
import 'package:dashboard/ui/billing/billing_screen.dart';
import 'package:dashboard/ui/billing/billing_view_model.dart';
import 'package:dashboard/ui/charts/charts_screen.dart';
import 'package:dashboard/ui/charts/charts_view_model.dart';
import 'package:dashboard/ui/dashboard/dashboard_screen.dart';
import 'package:dashboard/ui/dashboard/dashboard_view_model.dart';
import 'package:dashboard/ui/forgot_password/forgot_password_screen.dart';
import 'package:dashboard/ui/forgot_password/forgot_password_view_model.dart';
import 'package:dashboard/ui/history/history_screen.dart';
import 'package:dashboard/ui/history/history_view_model.dart';
import 'package:dashboard/ui/login/login_screen.dart';
import 'package:dashboard/ui/login/login_view_model.dart';
import 'package:dashboard/ui/onboarding/onboarding_screen.dart';
import 'package:dashboard/ui/onboarding/onboarding_view_model.dart';
import 'package:dashboard/ui/profile/profile_screen.dart';
import 'package:dashboard/ui/profile/profile_view_model.dart';
import 'package:dashboard/ui/qris/qris_screen.dart';
import 'package:dashboard/ui/qris/qris_view_model.dart';
import 'package:dashboard/ui/register/register_screen.dart';
import 'package:dashboard/ui/register/register_view_model.dart';
import 'package:dashboard/ui/reset_password/reset_password_screen.dart';
import 'package:dashboard/ui/reset_password/reset_password_view_model.dart';
import 'package:dashboard/ui/settings/settings_screen.dart';
import 'package:dashboard/ui/settings/settings_view_model.dart';
import 'package:dashboard/ui/verify_email/verify_email_screen.dart';
import 'package:dashboard/ui/verify_email/verify_email_view_model.dart';
import 'package:dashboard/ui/visual/visual_screen.dart';
import 'package:dashboard/ui/visual/visual_view_model.dart';
import 'package:dashboard/ui/widgets/app_widgets.dart';

// Composition root: semua service dan repository dibuat SEKALI di sini dan
// dipakai bersama. (Di app yang lebih besar bisa diganti get_it / MultiProvider.)
final LocalStorageService _storage = LocalStorageService();
final ApiService _api = ApiService(storage: _storage);
final MqttService _mqtt = MqttService();

final AuthRepository _authRepository =
    AuthRepository(api: _api, storage: _storage);
final SensorRepository _sensorRepository = SensorRepository(
    api: _api, mqtt: _mqtt, storage: _storage, auth: _authRepository);
final ProductRepository _productRepository = ProductRepository(api: _api);
final AlertRepository _alertRepository = AlertRepository(api: _api);
final SettingRepository _settingRepository =
    SettingRepository(api: _api, storage: _storage);

/// Token ditolak server (kedaluwarsa) -> logout dan kembali ke Login.
/// Dipasang di initRouter() setelah appRouter terbentuk.
bool _loggingOut = false;
void _hookUnauthorized() {
  _api.onUnauthorized = () async {
    if (_loggingOut) return;
    _loggingOut = true;
    await _sensorRepository.disconnectRealtime();
    await _authRepository.logout();
    appRouter.go('/login');
    _loggingOut = false;
  };
}

/// Produk terkunci di server (belum lunas / ditangguhkan): muat ulang status lalu
/// arahkan ke halaman Tagihan.
bool _lockHandling = false;
void _hookProductLocked() {
  _api.onProductLocked = () async {
    if (_lockHandling) return;
    _lockHandling = true;
    try {
      await _authRepository.refreshUser();
    } catch (_) {}
    appRouter.go(_authRepository.homeRoute);
    _lockHandling = false;
  };
}

/// Dipanggil SEKALI di main() sebelum runApp, selagi splash native masih
/// ditahan. Menentukan halaman pertama (Dashboard atau Login), lalu membuat
/// router. Server lambat/tidak terjangkau: setelah 5 detik anggap masih login
/// kalau token ada (sama seperti perilaku splash lama).
Future<void> initRouter() async {
  final loggedIn = await _authRepository
      .hasValidSession()
      .timeout(const Duration(seconds: 5), onTimeout: () async {
    final token = await _storage.getToken();
    final ok = token != null && token.isNotEmpty;
    if (ok) _authRepository.assumeLoggedIn();
    return ok;
  });
  // Halaman pertama sesuai kondisi: admin, belum punya produk, belum bayar, atau Dashboard.
  appRouter = _buildRouter(loggedIn ? _authRepository.homeRoute : '/login');
  // Hook 401 dipasang setelah router ada (hasValidSession menangani 401 sendiri).
  _hookUnauthorized();
  _hookProductLocked();
}

/// Alur: (splash native) -> Login <-> Register, lalu sesuai kondisi akun:
///   admin                -> /admin (tab Produk dan Pengguna, detail, konfirmasi cash)
///   belum punya produk   -> /onboarding (klaim produk dengan kode dari stiker box)
///   produk belum lunas   -> /billing (bayar Rp500.000 lewat QRIS) -> /qris
///   produk aktif         -> (shell) Dashboard | Visual | Grafik | Riwayat | Setting
/// Daftar Alert dibuka dari lonceng di Dashboard; Tagihan dari Setting;
/// Profil (tab Profil | Edit | Password) dari menu akun di Dashboard dan Setting.
late final GoRouter appRouter;

const Set<String> _openPaths = {
  '/login',
  '/register',
  '/verify-email',
  '/forgot-password',
  '/reset-password',
};
const Set<String> _dataPaths = {
  '/dashboard',
  '/visual',
  '/charts',
  '/history',
  '/settings',
  '/alerts',
  '/profile',
};

/// Penjaga halaman: tiap tujuan dicocokkan dengan kondisi akun, jadi halaman yang
/// belum boleh dibuka (mis. Dashboard saat pembayaran belum lunas) dialihkan ke halaman
/// yang seharusnya. Server tetap menjadi penjaga sebenarnya (403).
String? _guard(BuildContext context, GoRouterState state) {
  final loc = state.matchedLocation;
  if (_openPaths.contains(loc)) return null;
  if (!_authRepository.isLoggedIn) return '/login';

  final home = _authRepository.homeRoute;
  if (loc == home) return null;

  final admin = _authRepository.currentUser?.isAdmin ?? false;
  if (admin) return loc.startsWith('/admin') ? null : home;
  if (loc.startsWith('/admin')) return home;

  final p = _authRepository.currentProduct;
  if (_dataPaths.contains(loc)) return home == '/dashboard' ? null : home;
  switch (loc) {
    case '/billing':
    case '/qris':
      return p != null ? null : home;
    default:
      return home; // /onboarding hanya bila sesuai kondisi
  }
}

GoRouter _buildRouter(String initialLocation) => GoRouter(
  initialLocation: initialLocation,
  redirect: _guard,
  routes: <RouteBase>[
    // ---------------- di luar bottom menu ----------------
    GoRoute(
      path: '/login',
      builder: (context, state) => ChangeNotifierProvider(
        create: (_) => LoginViewModel(authRepository: _authRepository),
        child: const LoginScreen(),
      ),
    ),
    GoRoute(
      path: '/register',
      builder: (context, state) => ChangeNotifierProvider(
        create: (_) => RegisterViewModel(authRepository: _authRepository),
        child: const RegisterScreen(),
      ),
    ),
    GoRoute(
      path: '/profile',
      builder: (context, state) => ChangeNotifierProvider(
        create: (_) => ProfileViewModel(authRepository: _authRepository),
        child: const ProfileScreen(),
      ),
    ),
    GoRoute(
      path: '/alerts',
      builder: (context, state) => ChangeNotifierProvider(
        create: (_) => AlertsViewModel(alertRepository: _alertRepository),
        child: const AlertsScreen(),
      ),
    ),

    GoRoute(
      path: '/verify-email',
      builder: (context, state) => ChangeNotifierProvider(
        create: (_) => VerifyEmailViewModel(
          authRepository: _authRepository,
          email: state.uri.queryParameters['email'] ?? '',
        ),
        child: const VerifyEmailScreen(),
      ),
    ),
    GoRoute(
      path: '/forgot-password',
      builder: (context, state) => ChangeNotifierProvider(
        create: (_) => ForgotPasswordViewModel(authRepository: _authRepository),
        child: const ForgotPasswordScreen(),
      ),
    ),
    GoRoute(
      path: '/reset-password',
      builder: (context, state) => ChangeNotifierProvider(
        create: (_) => ResetPasswordViewModel(
          authRepository: _authRepository,
          email: state.uri.queryParameters['email'] ?? '',
        ),
        child: const ResetPasswordScreen(),
      ),
    ),

    // ---------------- produk dan pembayaran ----------------
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => ChangeNotifierProvider(
        create: (_) => OnboardingViewModel(authRepository: _authRepository),
        child: const OnboardingScreen(),
      ),
    ),
    GoRoute(
      path: '/billing',
      builder: (context, state) => ChangeNotifierProvider(
        create: (_) => BillingViewModel(
          productRepository: _productRepository,
          authRepository: _authRepository,
        ),
        child: const BillingScreen(),
      ),
    ),
    GoRoute(
      path: '/qris',
      // Tagihan dikirim lewat extra; tanpa itu (mis. setelah hot restart) kembali ke Tagihan.
      redirect: (context, state) => state.extra is PaymentItem ? null : '/billing',
      builder: (context, state) => ChangeNotifierProvider(
        create: (_) => QrisViewModel(
          productRepository: _productRepository,
          item: state.extra! as PaymentItem,
        ),
        child: const QrisScreen(),
      ),
    ),

    // ---------------- admin ----------------
    GoRoute(
      path: '/admin',
      builder: (context, state) => MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) => AdminProductsViewModel(
              productRepository: _productRepository,
              authRepository: _authRepository,
            ),
          ),
          ChangeNotifierProvider(
            create: (_) => AdminUsersViewModel(productRepository: _productRepository),
          ),
        ],
        child: const AdminHomeScreen(),
      ),
    ),
    GoRoute(
      path: '/admin/user/:id',
      builder: (context, state) => ChangeNotifierProvider(
        create: (_) => AdminUserViewModel(
          productRepository: _productRepository,
          userId: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
        ),
        child: const AdminUserScreen(),
      ),
    ),
    GoRoute(
      path: '/admin/product/:id',
      builder: (context, state) => ChangeNotifierProvider(
        create: (_) => AdminProductViewModel(
          productRepository: _productRepository,
          productId: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
        ),
        child: const AdminProductScreen(),
      ),
    ),

    // bottom menu (5 tab, state tiap tab dipertahankan)
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          AppShell(navigationShell: navigationShell),
      branches: <StatefulShellBranch>[
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(
              path: '/dashboard',
              builder: (context, state) => ChangeNotifierProvider(
                create: (_) => DashboardViewModel(
                  sensorRepository: _sensorRepository,
                  alertRepository: _alertRepository,
                  settingRepository: _settingRepository,
                  authRepository: _authRepository,
                ),
                child: const DashboardScreen(),
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(
              path: '/visual',
              builder: (context, state) => ChangeNotifierProvider(
                create: (_) =>
                    VisualViewModel(sensorRepository: _sensorRepository),
                child: const VisualScreen(),
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(
              path: '/charts',
              builder: (context, state) => ChangeNotifierProvider(
                create: (_) =>
                    ChartsViewModel(
                  sensorRepository: _sensorRepository,
                  settingRepository: _settingRepository,
                ),
                child: const ChartsScreen(),
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(
              path: '/history',
              builder: (context, state) => ChangeNotifierProvider(
                create: (_) =>
                    HistoryViewModel(sensorRepository: _sensorRepository),
                child: const HistoryScreen(),
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(
              path: '/settings',
              builder: (context, state) => ChangeNotifierProvider(
                create: (_) => SettingsViewModel(
                  settingRepository: _settingRepository,
                  authRepository: _authRepository,
                  sensorRepository: _sensorRepository,
                  alertRepository: _alertRepository,
                ),
                child: const SettingsScreen(),
              ),
            ),
          ],
        ),
      ],
    ),
  ],
);
