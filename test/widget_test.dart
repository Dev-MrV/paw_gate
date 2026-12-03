import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:paws_gate/core/data/product_catalog.dart';
import 'package:paws_gate/core/providers/app_provider.dart';
import 'package:paws_gate/core/providers/map_provider.dart';
import 'package:paws_gate/core/services/notification_service.dart';
import 'package:paws_gate/features/maps/presentation/widgets/map_search_bar.dart';
import 'package:paws_gate/features/shop/presentation/product_detail_screen.dart';
import 'package:paws_gate/features/skin_care/data/breed_classifier.dart';
import 'package:paws_gate/features/skin_care/presentation/skin_care_screen.dart';
import 'package:paws_gate/main.dart';

class _SpyNotificationClient implements PhoneNotificationClient {
  final List<({String title, String body, AlertCategory category, String? payload})>
  shown = [];
  final List<({int id, String title, String body, AlertCategory category})>
  scheduled = [];
  final List<int> cancelled = [];

  @override
  bool get notificationsEnabled => true;

  @override
  Future<void> init({void Function(String? payload)? onTap}) async {}

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> showNow({
    required String title,
    required String body,
    required AlertCategory category,
    int? id,
    String? payload,
    String? summaryText,
  }) async {
    shown.add((title: title, body: body, category: category, payload: payload));
  }

  @override
  Future<void> scheduleAlert({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledAt,
    required AlertCategory category,
    String? payload,
    String? summaryText,
  }) async {
    scheduled.add((id: id, title: title, body: body, category: category));
  }

  @override
  Future<void> cancel(int id) async {
    cancelled.add(id);
  }
}

class _FakeBreedClassifier implements BreedClassifier {
  _FakeBreedClassifier(this.result);

  final List<BreedMatch> result;
  int calls = 0;

  @override
  Future<List<BreedMatch>> classify(
    Uint8List imageBytes, {
    required String filename,
  }) async {
    calls++;
    return result;
  }

  @override
  void dispose() {}
}

void main() {
  test('formatBreedName and parseBreedLabels match backend labels', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    expect(formatBreedName('n02099601-golden_retriever'), 'Golden Retriever');
    expect(
      formatBreedName('n02095314-wire-haired_fox_terrier'),
      'Wire Haired Fox Terrier',
    );

    final classesTxt = await rootBundle.loadString('assets/model/classes.txt');
    final labels = parseBreedLabels(classesTxt);
    expect(labels.length, 120);
    expect(labels, contains('Golden Retriever'));
  });

  test('topBreedMatches sorts descending and rounds to one decimal place', () {
    final matches = topBreedMatches(
      [0.0114, 0.9264, 0.0132, 0.049],
      ['Labrador Retriever', 'Golden Retriever', 'Saluki', 'Pug'],
      topK: 3,
    );
    expect(matches.map((m) => m.breed), [
      'Golden Retriever',
      'Pug',
      'Saluki',
    ]);
    expect(matches.map((m) => m.confidence), [92.6, 4.9, 1.3]);
  });

  for (final size in [const Size(375, 700), const Size(1120, 740)]) {
    testWidgets('scanner lays out its photo and controls at ${size.width}px', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const MaterialApp(home: BreedScannerScreen()));
      await tester.pumpAndSettle();

      final photo = find.bySemanticsLabel(
        'Example photo of a golden retriever',
      );
      final action = find.text('Choose photo');
      expect(photo, findsOneWidget);
      expect(action, findsOneWidget);
      expect(find.text('Try the example photo'), findsOneWidget);

      final image = tester.getRect(photo);
      final button = tester.getRect(action);
      if (size.width < 690) {
        expect(button.top, greaterThan(image.bottom));
      } else {
        expect(button.left, greaterThan(image.right));
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('scanner displays matches from classifier on example photo', (
    tester,
  ) async {
    final fake = _FakeBreedClassifier(const [
      BreedMatch(breed: 'Golden Retriever', confidence: 92.6),
      BreedMatch(breed: 'Saluki', confidence: 1.3),
      BreedMatch(breed: 'Labrador Retriever', confidence: 1.1),
    ]);

    await tester.pumpWidget(
      MaterialApp(home: BreedScannerScreen(classifier: fake)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Try the example photo'));
    await tester.pumpAndSettle();

    expect(fake.calls, 1);
    expect(find.text('Breed matches'), findsOneWidget);
    expect(find.text('Golden Retriever'), findsOneWidget);
    expect(find.text('92.6%'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('map search bar renders without Container assertion errors', (
    tester,
  ) async {
    final controller = TextEditingController();
    final focusNode = FocusNode();
    addTearDown(() {
      controller.dispose();
      focusNode.dispose();
    });
    GoogleFonts.config.allowRuntimeFetching = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MapSearchBar(
            controller: controller,
            focusNode: focusNode,
            onChanged: (_) {},
            onClear: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('product detail screen renders without Container assertion errors', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    GoogleFonts.config.allowRuntimeFetching = false;

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppProvider(),
        child: MaterialApp(
          home: ProductDetailScreen(product: rawProductCatalog.first),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(rawProductCatalog.first.name), findsOneWidget);
    expect(find.text('Add to Cart'), findsOneWidget);
    expect(find.text('Buy Now'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('main shell back button and system back navigate tabs and subviews', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    GoogleFonts.config.allowRuntimeFetching = false;

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AppProvider()),
          ChangeNotifierProvider(create: (_) => MapProvider()),
        ],
        child: const MaterialApp(home: MainShell()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('PawMart Pet Shop'), findsOneWidget);

    // Open Orders History sub-view inside Shop and return via UI back button.
    await tester.tap(find.byTooltip('Show Orders'));
    await tester.pumpAndSettle();
    expect(find.text('Orders History'), findsOneWidget);
    await tester.tap(find.byTooltip('Back to Shop'));
    await tester.pumpAndSettle();
    expect(find.text('PawMart Pet Shop'), findsOneWidget);

    // Re-open Orders History and return via system back button.
    await tester.tap(find.byTooltip('Show Orders'));
    await tester.pumpAndSettle();
    expect(find.text('Orders History'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('PawMart Pet Shop'), findsOneWidget);

    // Navigate Shop -> Tele-Vet -> AI Scan, then step back with UI back arrow and system back.
    await tester.tap(find.text('Tele-Vet'));
    await tester.pumpAndSettle();
    expect(find.text('Tele-Vet & Health Hub'), findsOneWidget);

    await tester.tap(find.text('AI Scan'));
    await tester.pumpAndSettle();
    expect(find.text('AI Breed Scanner'), findsOneWidget);

    // UI back button goes AI Scan -> Tele-Vet.
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Tele-Vet & Health Hub'), findsOneWidget);

    // System back goes Tele-Vet -> Shop.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('PawMart Pet Shop'), findsOneWidget);

    // First system back on Shop shows exit confirmation instead of closing.
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('Press back again to exit'), findsOneWidget);
    expect(find.text('PawMart Pet Shop'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  test('AppProvider dispatches phone notifications for orders, vaccines, and consultations', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    final spy = _SpyNotificationClient();
    final provider = AppProvider(notificationClient: spy);
    addTearDown(provider.dispose);

    // Wait for async initialization and startup vaccine reminder.
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(
      spy.shown.any((n) => n.category == AlertCategory.vaccine && n.title.contains('Vaccination Due')),
      isTrue,
    );

    // Order placed + order cancelled notifications.
    provider.addToCart(rawProductCatalog.first, 2);
    final order = provider.placeOrder(
      cardBrand: 'Visa',
      last4: '4444',
      address: '425 Mission St, SF',
    );
    expect(
      spy.shown.any((n) => n.category == AlertCategory.order && n.title.contains(order.id)),
      isTrue,
    );
    provider.cancelOrder(order.id);
    expect(
      spy.shown.any((n) => n.category == AlertCategory.order && n.title.contains('Cancelled')),
      isTrue,
    );

    // Logging Bordetella vaccine triggers alert, schedules booster, and marks vaccine active.
    expect(provider.hasVaccineRecord('bordetella'), isFalse);
    provider.addHealthRecord('vaccine', 'Bordetella Annual Shot', 'Given at clinic', '1 Dose');
    expect(provider.hasVaccineRecord('bordetella'), isTrue);
    expect(
      spy.shown.any((n) => n.category == AlertCategory.vaccine && n.title.contains('Vaccine Logged')),
      isTrue,
    );
    expect(
      spy.scheduled.any((n) => n.category == AlertCategory.vaccine && n.title.contains('Annual Booster')),
      isTrue,
    );

    // Booking and cancelling a vet consultation triggers immediate + scheduled reminder + cancel.
    provider.bookAppointment('doc_1', '2026-12-10T10:00 AM', 'Annual checkup');
    expect(
      spy.shown.any((n) => n.category == AlertCategory.consultation && n.title.contains('Booked')),
      isTrue,
    );
    expect(
      spy.scheduled.any((n) => n.category == AlertCategory.consultation && n.title.contains('Reminder')),
      isTrue,
    );
    final apptId = provider.appointments.first.id;
    provider.cancelAppointment(apptId);
    expect(spy.cancelled, contains(apptId.hashCode & 0x7fffffff));
  });
}
