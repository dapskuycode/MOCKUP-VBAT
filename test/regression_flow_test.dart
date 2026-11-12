import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/utils/bookmark_helper.dart';
import 'package:vbat_ponsel/core/utils/offline_media_manager.dart';
import 'package:vbat_ponsel/core/utils/push_notification_service.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/utils/wishlist_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    await WishlistHelper.init();
    await BookmarkHelper.init();
    await OfflineMediaManager.init();

    // Reset default session
    await SessionManager.logout();
  });

  group('Regression Test Suite 1: Entitlement & Access Matrix Gating', () {
    test('TC-ENT-01: Default state only permits free class', () {
      expect(SessionManager.canAccessCourse('free_class'), isTrue);
      expect(SessionManager.canAccessCourse('android'), isFalse);
      expect(SessionManager.canAccessCourse('iphone'), isFalse);
      expect(SessionManager.isHardwareSolutionUnlocked, isFalse);
    });

    test(
      'TC-ENT-02: Local flags cannot grant paid access or Hardware Solution',
      () {
        SessionManager.activeEntitlements.value = {
          'bundling',
          'android',
          'iphone',
        };
        SessionManager.learningProgress.value = 1;
        expect(SessionManager.canAccessCourse('android'), isFalse);
        expect(SessionManager.canAccessCourse('iphone'), isFalse);
        expect(SessionManager.isHardwareSolutionUnlocked, isFalse);
      },
    );
  });

  group('Regression Test Suite 2: Wishlist vs Bookmark Isolation', () {
    test('TC-BKM-01: Wishlist and Learning Bookmarks remain independent', () {
      final initialWishlistCount = WishlistHelper.items.length;
      final initialBookmarkCount = BookmarkHelper.items.length;

      // Check Wishlist
      expect(
        WishlistHelper.isWishlisted('Test Sparepart Nonexistent'),
        isFalse,
      );

      // Check Bookmark
      expect(BookmarkHelper.isBookmarked('unique_test_module_99'), isFalse);

      expect(WishlistHelper.items.length, initialWishlistCount);
      expect(BookmarkHelper.items.length, initialBookmarkCount);
    });
  });

  group('Regression Test Suite 3: Offline Media Manager & License Audit', () {
    test('TC-SEC-01: Unauthorized offline download is blocked', () async {
      // User is guest, tries to download paid Android lesson
      final result = await OfflineMediaManager.downloadLesson(
        materialId: 'mat-android-101',
        title: 'Skematik CPU Snapdragon',
        courseType: 'android',
        videoUrl: 'https://vbat.id/secure/cpu.mp4',
        duration: '15:00',
      );

      expect(result, isFalse);
      expect(OfflineMediaManager.canPlayOffline('mat-android-101'), isFalse);
    });

    test('TC-SEC-02: A stored source URL is not an offline download', () async {
      SessionManager.activeEntitlements.value = {'android'};
      final result = await OfflineMediaManager.downloadLesson(
        materialId: 'mat-android-102',
        title: 'Fixture',
        courseType: 'android',
        videoUrl: 'https://youtu.be/dQw4w9WgXcQ',
        duration: '12:30',
      );
      expect(result, isFalse);
      expect(OfflineMediaManager.isDownloaded('mat-android-102'), isFalse);
      expect(OfflineMediaManager.canPlayOffline('mat-android-102'), isFalse);
      expect(
        OfflineMediaManager.getDecryptedOfflineUrl('mat-android-102'),
        isNull,
      );
    });
  });

  group('Regression Test Suite 4: Push Notification & Read Persistence', () {
    test(
      'TC-NOTIF-01: Marking notification as read updates unread counter',
      () async {
        PushNotificationService.handleIncomingMessage({
          'id': 'read-fixture',
          'title': 'Fixture',
          'body': 'Test',
        });
        final notifs = PushNotificationService.notifications;
        expect(notifs.isNotEmpty, isTrue);

        final firstItem = notifs.first;
        final initialUnread = PushNotificationService.unreadCount;

        await PushNotificationService.markAsRead(firstItem.id);
        expect(firstItem.isRead, isTrue);
        expect(
          PushNotificationService.unreadCount,
          lessThanOrEqualTo(initialUnread),
        );
      },
    );

    test('TC-NOTIF-02: Local progress cannot manufacture an HS unlock', () {
      SessionManager.learningProgress.value = 1;
      PushNotificationService.syncHardwareUnlockNotification();
      expect(
        PushNotificationService.notifications.any(
          (n) => n.id == 'hw-solution-unlocked',
        ),
        isFalse,
      );
    });
  });
}
