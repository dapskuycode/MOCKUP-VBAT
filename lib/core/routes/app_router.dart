import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

// Pages Import
import 'package:vbat_ponsel/features/admin/presentation/pages/admin_users_page.dart';
import 'package:vbat_ponsel/features/onboarding/presentation/pages/splash_page.dart';
import 'package:vbat_ponsel/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:vbat_ponsel/features/auth/presentation/pages/login_page.dart';
import 'package:vbat_ponsel/features/auth/presentation/pages/register_page.dart';
import 'package:vbat_ponsel/features/auth/presentation/pages/forgot_password_page.dart';
import 'package:vbat_ponsel/features/auth/presentation/pages/otp_verification_page.dart';
import 'package:vbat_ponsel/features/auth/presentation/pages/reset_password_page.dart';
import 'package:vbat_ponsel/features/main_navigation/presentation/pages/main_scaffold.dart';
import 'package:vbat_ponsel/features/home/presentation/pages/global_search_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/course_detail_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/course_syllabus_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/pricelist_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/checkout_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/payment_status_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/hardware_solution_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/video_player_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/learning_dashboard_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/certificate_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/certificate_verification_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/course_completed_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/ebook_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/ebook_list_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/free_course_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/learning_search_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/offline_downloads_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/quiz_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/assignment_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/learning_results_page.dart';
import 'package:vbat_ponsel/features/forum/presentation/pages/alumni_directory_page.dart';
import 'package:vbat_ponsel/features/forum/presentation/pages/forum_page.dart';
import 'package:vbat_ponsel/features/forum/presentation/pages/forum_detail_page.dart';
import 'package:vbat_ponsel/features/forum/presentation/pages/create_thread_page.dart';
import 'package:vbat_ponsel/features/notifikasi/presentation/pages/notification_page.dart';
import 'package:vbat_ponsel/features/shop/presentation/pages/brand_detail_page.dart';
import 'package:vbat_ponsel/features/shop/presentation/pages/brand_page.dart';
import 'package:vbat_ponsel/features/shop/presentation/pages/product_detail_page.dart';
import 'package:vbat_ponsel/features/shop/presentation/pages/wishlist_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/settings_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/subscription_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/learning_history_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/transaction_history_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/help_center_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/about_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/alumni_shop_form_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/badges_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/language_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/theme_settings_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/edit_profile_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/membership_verification_page.dart';
import 'package:vbat_ponsel/features/forum/presentation/pages/forum_search_page.dart';
import 'package:vbat_ponsel/features/shop/presentation/pages/sponsor_detail_page.dart';
import 'package:vbat_ponsel/features/shop/presentation/pages/discount_event_page.dart';
import 'package:vbat_ponsel/features/shop/presentation/pages/best_deals_page.dart';
import 'package:vbat_ponsel/features/shop/presentation/pages/official_store_page.dart';
import 'package:vbat_ponsel/core/utils/app_config_store.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/core/presentation/pages/update_required_page.dart';

class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: '/',
    refreshListenable: Listenable.merge([
      SessionManager.isLoggedIn,
      AppConfigStore.updateRequired,
    ]),
    redirect: (context, state) {
      final bool isLoggedIn = SessionManager.isLoggedIn.value;
      final String path = state.matchedLocation;

      if (AppConfigStore.updateRequired.value) {
        return path == '/update-required' ? null : '/update-required';
      }
      if (path == '/update-required') return '/';

      // Halaman khusus Super Admin
      final List<String> superAdminRoutes = [
        '/admin/users',
        '/create-thread',
      ];
      final bool isSuperAdminRoute = superAdminRoutes.any(
        (route) => path == route || path.startsWith('$route/'),
      );
      if (isSuperAdminRoute) {
        if (!isLoggedIn) return '/login';
        if (!SessionManager.isSuperAdmin) return '/main';
      }

      // Halaman yang berkaitan dengan identitas pengguna
      final List<String> identityRoutes = [
        '/edit-profile',
        '/alumni-shop-form',
        '/badges',
        '/settings',
        '/subscription',
        '/certificate',
        '/transaction-history',
        '/learning-history',
        '/learning-dashboard',
        // '/offline-downloads' stays open: it shows only the library of the
        // stored session, which must be readable when the server is unreachable.
        '/wishlist',
        '/ebooks',
      ];

      final bool isIdentityRoute = identityRoutes.any(
        (route) => path == route || path.startsWith('$route/'),
      );

      // Jika mencoba membuka halaman identitas dan belum login -> langsung arahkan ke /login
      if (isIdentityRoute && !isLoggedIn) {
        return '/login';
      }

      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (context, state) => const SplashPage()),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingPage(),
      ),
      GoRoute(
        path: '/update-required',
        builder: (context, state) => const UpdateRequiredPage(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => LoginPage(
          expired: state.uri.queryParameters.containsKey('expired'),
          email: state.extra is String ? state.extra as String : null,
        ),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterPage(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordPage(),
      ),
      GoRoute(
        path: '/otp-verification',
        // Email travels in `extra`; without it (deep link, restore) restart the flow.
        redirect: (context, state) =>
            state.extra is String ? null : '/forgot-password',
        builder: (context, state) =>
            OtpVerificationPage(email: state.extra as String),
      ),
      GoRoute(
        path: '/reset-password',
        redirect: (context, state) =>
            state.extra is ({String email, String code})
            ? null
            : '/forgot-password',
        builder: (context, state) {
          final args = state.extra as ({String email, String code});
          return ResetPasswordPage(email: args.email, code: args.code);
        },
      ),
      GoRoute(path: '/main', builder: (context, state) => const MainScaffold()),
      GoRoute(
        path: '/global-search',
        builder: (context, state) => const GlobalSearchPage(),
      ),
      GoRoute(
        path: '/pricelist',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return PricelistPage(
            highlightPackage: extra?['highlightPackage'] ?? extra?['highlight'],
            replacePending: extra?['replacePending'] == true,
          );
        },
      ),
      GoRoute(
        path: '/checkout',
        // The package travels in `extra`; without it, choose one first.
        redirect: (context, state) =>
            _intExtra(state, 'packageId') == null ? '/pricelist' : null,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return CheckoutPage(
            packageId: extra['packageId'] as int,
            packageTitle: extra['title'] as String,
            packagePrice: extra['price'] as String,
            packageSummary: extra['summary'] as String?,
            replacePending: extra['replacePending'] == true,
          );
        },
      ),
      GoRoute(
        path: '/payment-status',
        redirect: (context, state) =>
            _intExtra(state, 'transactionId') == null
            ? '/transaction-history'
            : null,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return PaymentStatusPage(
            transactionId: extra['transactionId'] as int,
            redirectUrl: extra['redirectUrl'] as String?,
            packageTitle: extra['packageTitle'] as String?,
            referenceNumber: extra['referenceNumber'] as String?,
            paymentMethod: extra['paymentMethod'] as String?,
            totalPrice: extra['totalPrice'] as String?,
            fromCheckout: extra['fromCheckout'] == true,
          );
        },
      ),
      GoRoute(
        path: '/courses/:courseId',
        builder: (context, state) => CourseSyllabusPage(
          key: ValueKey(state.uri),
          courseId:
              (int.tryParse(state.pathParameters['courseId'] ?? '') ?? -1),
          materialId: _intQuery(state, 'materialId'),
        ),
      ),
      GoRoute(
        path: '/courses/:courseId/modules/:moduleId',
        builder: (context, state) => CourseSyllabusPage(
          courseId:
              (int.tryParse(state.pathParameters['courseId'] ?? '') ?? -1),
          moduleId:
              (int.tryParse(state.pathParameters['moduleId'] ?? '') ?? -1),
        ),
      ),
      GoRoute(
        path: '/courses/:courseId/modules/:moduleId/materials/:materialId',
        builder: (context, state) => CourseSyllabusPage(
          courseId:
              (int.tryParse(state.pathParameters['courseId'] ?? '') ?? -1),
          moduleId:
              (int.tryParse(state.pathParameters['moduleId'] ?? '') ?? -1),
          materialId:
              (int.tryParse(state.pathParameters['materialId'] ?? '') ?? -1),
        ),
      ),
      GoRoute(
        path: '/courses/:courseId/modules/:moduleId/quizzes/:quizId',
        builder: (context, state) => CourseSyllabusPage(
          courseId: int.tryParse(state.pathParameters['courseId'] ?? '') ?? -1,
          moduleId: int.tryParse(state.pathParameters['moduleId'] ?? '') ?? -1,
          quizId: int.tryParse(state.pathParameters['quizId'] ?? '') ?? -1,
        ),
      ),
      GoRoute(
        path: '/courses/:courseId/modules/:moduleId/assignments/:assignmentId',
        builder: (context, state) => CourseSyllabusPage(
          courseId: int.tryParse(state.pathParameters['courseId'] ?? '') ?? -1,
          moduleId: int.tryParse(state.pathParameters['moduleId'] ?? '') ?? -1,
          assignmentId:
              int.tryParse(state.pathParameters['assignmentId'] ?? '') ?? -1,
        ),
      ),
      GoRoute(
        path: '/course-syllabus',
        builder: (context, state) {
          final extra = state.extra is Map<String, dynamic>
              ? state.extra as Map<String, dynamic>
              : null;
          return CourseSyllabusPage(
            key: ValueKey(state.uri),
            courseId: extra?['courseId'] is int
                ? extra!['courseId'] as int
                : _intQuery(state, 'courseId') ?? _intQuery(state, 'id'),
          );
        },
      ),
      GoRoute(
        path: '/hardware-solution',
        builder: (context, state) => HardwareSolutionPage(
          courseId: int.tryParse(state.uri.queryParameters['courseId'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/course-detail',
        builder: (context, state) {
          final extra = state.extra is Map<String, dynamic>
              ? state.extra as Map<String, dynamic>
              : null;
          return CourseDetailPage(
            lessonId: (extra?['lessonId'] is int
                ? extra!['lessonId'] as int
                : null),
            courseId: (extra?['courseId'] is int
                ? extra!['courseId'] as int
                : null),
          );
        },
      ),
      GoRoute(
        path: '/video-player',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final title =
              extra?['title'] ?? extra?['name'] ?? "Video pembelajaran";
          final playlist =
              extra?['playlist'] as List<Map<String, dynamic>>? ?? const [];
          final currentIndex = extra?['currentIndex'] as int? ?? 0;
          final isPreview = extra?['isPreview'] as bool? ?? false;
          final isFreeClass = extra?['isFreeClass'] as bool? ?? false;
          final materialId = extra?['materialId'] as int?;
          final videoUrl = extra?['videoUrl'] as String?;
          final courseName = extra?['courseName'] as String?;
          final courseId = extra?['courseId'] as int?;
          final initialPreviewEnded =
              extra?['initialPreviewEnded'] as bool? ?? false;
          return VideoPlayerPage(
            title: title.toString(),
            playlist: playlist,
            currentIndex: currentIndex,
            isPreview: isPreview,
            isFreeClass: isFreeClass,
            materialId: materialId,
            videoUrl: videoUrl,
            courseName: courseName,
            courseId: courseId,
            initialPreviewEnded: initialPreviewEnded,
          );
        },
      ),
      GoRoute(
        path: '/learning-dashboard',
        builder: (context, state) => const LearningDashboardPage(),
      ),
      GoRoute(
        path: '/certificate',
        builder: (context, state) => const CertificatePage(),
      ),
      GoRoute(
        path: '/course-completed',
        // The certificate travels in `extra`; without it, show the saved ones.
        redirect: (context, state) {
          final extra = state.extra;
          return extra is Map<String, dynamic> &&
                  extra['certificate'] is Map<String, dynamic>
              ? null
              : '/certificate';
        },
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return CourseCompletedPage(
            certificate: extra['certificate'] as Map<String, dynamic>,
            courseId: extra['courseId'] as int?,
            hardwareUnlocked: extra['hardwareUnlocked'] == true,
          );
        },
      ),
      GoRoute(
        path: '/verify/:code',
        builder: (context, state) {
          final code = state.pathParameters['code'] ?? '';
          return CertificateVerificationPage(key: ValueKey(code), code: code);
        },
      ),
      // The QR on a KTA; also opened from the web link by Android app links.
      GoRoute(
        path: '/membership/verify/:number',
        builder: (context, state) {
          final number = state.pathParameters['number'] ?? '';
          return MembershipVerificationPage(
            key: ValueKey(number),
            number: number,
          );
        },
      ),
      GoRoute(
        path: '/quiz',
        builder: (context, state) => QuizPage(
          key: ValueKey(state.uri),
          quizId: _intQuery(state, 'id'),
        ),
      ),
      GoRoute(
        path: '/assignment',
        builder: (context, state) => AssignmentPage(
          key: ValueKey(state.uri),
          assignmentId: _intQuery(state, 'id'),
          courseId: _intQuery(state, 'courseId'),
        ),
      ),
      GoRoute(
        path: '/learning-results',
        builder: (context, state) =>
            LearningResultsPage(
              key: ValueKey(state.uri),
              courseId: _intQuery(state, 'courseId'),
            ),
      ),
      GoRoute(
        path: '/free-course',
        builder: (context, state) => const FreeCoursePage(),
      ),
      GoRoute(
        path: '/learning-search',
        builder: (context, state) {
          final String query =
              state.uri.queryParameters['q'] ??
              (state.extra is String ? state.extra as String : '');
          return LearningSearchPage(initialQuery: query);
        },
      ),
      GoRoute(
        path: '/ebooks',
        builder: (context, state) {
          final id = _intQuery(state, 'id');
          if (id == null) return const EbookListPage();
          final extra = _mapExtra(state);
          return EbookPage(
            key: ValueKey(state.uri),
            materialId: id,
            title: extra?['title'] as String?,
            isFreeClass: extra?['isFreeClass'] == true,
          );
        },
      ),
      GoRoute(
        path: '/offline-downloads',
        builder: (context, state) => const OfflineDownloadsPage(),
      ),
      GoRoute(path: '/forum', builder: (context, state) => const ForumPage()),
      GoRoute(
        path: '/alumni-directory',
        builder: (context, state) => const AlumniDirectoryPage(),
      ),
      GoRoute(
        path: '/forum-detail',
        builder: (context, state) {
          return ForumDetailPage(data: _mapExtra(state));
        },
      ),
      GoRoute(
        path: '/info/:slug',
        builder: (context, state) => ForumDetailPage(
          key: ValueKey(state.uri),
          slug: state.pathParameters['slug'],
        ),
      ),
      GoRoute(
        path: '/admin/users',
        builder: (context, state) => const AdminUsersPage(),
      ),
      GoRoute(
        path: '/create-thread',
        builder: (context, state) => const CreateThreadPage(),
      ),
      GoRoute(
        path: '/notification',
        builder: (context, state) => const NotificationPage(),
      ),
      GoRoute(path: '/brands', builder: (context, state) => const BrandPage()),
      GoRoute(
        path: '/brand-detail/:brandName',
        builder: (context, state) {
          final brandName = state.pathParameters['brandName'] ?? 'Detail Brand';
          return BrandDetailPage(brandName: brandName);
        },
      ),
      GoRoute(
        path: '/product-detail',
        builder: (context, state) {
          return ProductDetailPage(
            key: ValueKey(state.uri),
            productId: _intQuery(state, 'id'),
            productData: _mapExtra(state),
          );
        },
      ),
      GoRoute(
        path: '/sponsor-detail',
        builder: (context, state) {
          return SponsorDetailPage(
            key: ValueKey(state.uri),
            sponsorId: _intQuery(state, 'id'),
            sponsorData: _mapExtra(state),
          );
        },
      ),
      GoRoute(
        path: '/wishlist',
        builder: (context, state) => const WishlistPage(),
      ),
      GoRoute(
        path: '/discount-event',
        builder: (context, state) {
          return DiscountEventPage(
            key: ValueKey(state.uri),
            eventId: _intQuery(state, 'id'),
            initialEventData: _mapExtra(state),
          );
        },
      ),
      GoRoute(
        path: '/best-deals',
        builder: (context, state) => const BestDealsPage(),
      ),
      GoRoute(
        path: '/shop/best-deals',
        builder: (context, state) => const BestDealsPage(),
      ),
      GoRoute(
        path: '/official-store',
        builder: (context, state) => const OfficialStorePage(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsPage(),
      ),
      GoRoute(
        path: '/subscription',
        builder: (context, state) => const SubscriptionPage(),
      ),
      GoRoute(
        path: '/learning-history',
        builder: (context, state) => const LearningHistoryPage(),
      ),
      GoRoute(
        path: '/transaction-history',
        builder: (context, state) => const TransactionHistoryPage(),
      ),
      GoRoute(
        path: '/help-center',
        builder: (context, state) => const HelpCenterPage(),
      ),
      GoRoute(path: '/about', builder: (context, state) => const AboutPage()),
      GoRoute(
        path: '/language',
        builder: (context, state) => const LanguagePage(),
      ),
      GoRoute(
        path: '/theme-settings',
        builder: (context, state) => const ThemeSettingsPage(),
      ),
      GoRoute(
        path: '/forum-search',
        builder: (context, state) => const ForumSearchPage(),
      ),
      GoRoute(
        path: '/edit-profile',
        builder: (context, state) => const EditProfilePage(),
      ),
      GoRoute(
        path: '/alumni-shop-form',
        builder: (context, state) => const AlumniShopFormPage(),
      ),
      GoRoute(
        path: '/badges',
        builder: (context, state) => const BadgesPage(),
      ),
    ],
  );

  static Map<String, dynamic>? _mapExtra(GoRouterState state) {
    final extra = state.extra;
    return extra is Map<String, dynamic> ? extra : null;
  }

  static int? _intQuery(GoRouterState state, String key) =>
      int.tryParse(state.uri.queryParameters[key] ?? '');

  static int? _intExtra(GoRouterState state, String key) {
    final extra = state.extra;
    final value = extra is Map<String, dynamic> ? extra[key] : null;
    return value is int ? value : null;
  }

}
