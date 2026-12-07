import 'package:evora/core/theme.dart';
import 'package:evora/data/models.dart';
import 'package:evora/features/admin/event_form_page.dart';
import 'package:evora/widgets/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  final dummyOrg = Org.fromMap({
    'id': 'org-1',
    'name': 'HMIF',
    'faculty': 'Teknik',
    'leader_name': 'Wakhid',
    'contact_phone': '08123456789',
    'is_active': true,
  });

  Widget buildSubject() => MaterialApp(
        theme: buildEvoraTheme(),
        home: EventFormPage(org: dummyOrg),
      );

  Future<void> tapDateField(WidgetTester tester, String label) async {
    final labelFinder = find.text(label);
    await tester.scrollUntilVisible(labelFinder, 150, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    final inkWell = find.ancestor(of: labelFinder, matching: find.byType(InkWell)).first;
    await tester.ensureVisible(inkWell);
    await tester.pumpAndSettle();
    await tester.tap(inkWell);
    await tester.pumpAndSettle();
  }

  testWidgets('Waktu mulai & Waktu selesai pick date and time independently without layout errors',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 860);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();

    // 1. Open Waktu mulai (WIB)
    await tapDateField(tester, 'Waktu mulai (WIB)');

    // DatePicker should appear; confirm today's date (OK button)
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    // Custom _TimeInputDialog should appear without BoxConstraints errors
    expect(find.text('Pilih Waktu (WIB)'), findsOneWidget);
    final timeFields = find.descendant(of: find.byType(Dialog), matching: find.byType(TextField));
    expect(timeFields, findsNWidgets(2));
    await tester.enterText(timeFields.at(0), '09');
    await tester.enterText(timeFields.at(1), '30');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.textContaining('09.30 WIB'), findsOneWidget);

    // 2. Open Waktu selesai (WIB)
    await tapDateField(tester, 'Waktu selesai (WIB)');

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.text('Pilih Waktu (WIB)'), findsOneWidget);
    final endFields = find.descendant(of: find.byType(Dialog), matching: find.byType(TextField));
    await tester.enterText(endFields.at(0), '14');
    await tester.enterText(endFields.at(1), '45');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    // Both fields retain their own independent values
    expect(find.textContaining('09.30 WIB'), findsOneWidget);
    expect(find.textContaining('14.45 WIB'), findsOneWidget);

    // 3. Re-open and cancel repeatedly
    for (var i = 0; i < 3; i++) {
      await tapDateField(tester, 'Waktu mulai (WIB)');
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
    }

    expect(find.textContaining('09.30 WIB'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Time picker handles small mobile screen with tall keyboard (height < 201.6) without BoxConstraints error',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();

    await tapDateField(tester, 'Waktu mulai (WIB)');

    // Confirm date
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    // Simulate tall Android keyboard reducing available height below 201.6px!
    tester.view.viewInsets = const FakeViewPadding(bottom: 450);
    await tester.pumpAndSettle();

    expect(find.text('Pilih Waktu (WIB)'), findsOneWidget);
    // Validate invalid input inline first
    final timeFields = find.descendant(of: find.byType(Dialog), matching: find.byType(TextField));
    await tester.enterText(timeFields.at(0), '25');
    final okButton = find.text('OK');
    await tester.ensureVisible(okButton);
    await tester.tap(okButton);
    await tester.pumpAndSettle();
    expect(find.text('Jam harus antara 00 sampai 23'), findsOneWidget);

    // Enter valid time and confirm
    await tester.enterText(timeFields.at(0), '18');
    await tester.enterText(timeFields.at(1), '15');
    await tester.ensureVisible(okButton);
    await tester.tap(okButton);
    await tester.pumpAndSettle();

    expect(find.textContaining('18.15 WIB'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('EventFormPage rejects whitespace-only Judul and Deskripsi Kegiatan with Wajib diisi',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 860);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();

    final titleField = find.widgetWithText(TextFormField, 'Nama kegiatan');
    final descField = find.widgetWithText(TextFormField, 'Deskripsi kegiatan');
    await tester.enterText(titleField, '    ');
    await tester.enterText(descField, '   \n  ');

    final submitBtn = find.text('Simpan & Ajukan ke Super Admin');
    await tester.scrollUntilVisible(submitBtn, 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(titleField, -200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    // Both title & desc (plus Lokasi) should show "Wajib diisi"
    expect(find.text('Wajib diisi'), findsAtLeastNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('EventCard renders Event Umum location + Terdaftar badge and Donasi target + deadline',
      (WidgetTester tester) async {
    var bookmarked = false;
    final infoEvent = EventItem.fromMap({
      'id': 'ev-1',
      'organization_id': 'org-1',
      'title': 'Seminar Teknologi Kampus',
      'pic_name': 'Wakhid',
      'pic_phone': '0812345',
      'description': 'Deskripsi',
      'event_type': 'info',
      'location_type': 'offline',
      'location': 'Auditorium FT Unsoed',
      'approval': 'approved',
      'org_name': 'HMIF',
      'org_faculty': 'Teknik',
      'start_at': '2026-12-20T02:00:00Z',
      'end_at': '2026-12-20T05:00:00Z',
    });

    final donEvent = EventItem.fromMap({
      'id': 'ev-2',
      'organization_id': 'org-1',
      'title': 'Donasi Bencana Alam',
      'pic_name': 'Wakhid',
      'pic_phone': '0812345',
      'description': 'Deskripsi donasi',
      'event_type': 'donation',
      'location_type': 'offline',
      'approval': 'approved',
      'org_name': 'HMIF',
      'org_faculty': 'Teknik',
      'start_at': '2026-12-10T02:00:00Z',
      'end_at': '2026-12-25T05:00:00Z',
    });

    final donationDetail = DonationDetail.fromMap({
      'recipient_name': 'Korban Bencana',
      'target_amount': 5000000,
      'deadline': '2026-12-25T16:59:00Z',
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: buildEvoraTheme(),
        home: Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              EventCard(
                e: infoEvent,
                isBookmarked: bookmarked,
                onBookmarkTap: () => bookmarked = !bookmarked,
                isJoined: true,
                onTap: () {},
              ),
              const SizedBox(height: 12),
              EventCard(
                e: donEvent,
                donation: donationDetail,
                onTap: () {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Terdaftar'), findsOneWidget);
    expect(find.text('Auditorium FT Unsoed'), findsOneWidget);
    expect(find.byIcon(Icons.bookmark_border_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.bookmark_border_rounded));
    expect(bookmarked, isTrue);

    expect(find.textContaining('Target dana: Rp 5.000.000'), findsOneWidget);
    expect(find.textContaining('Batas donasi:'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
