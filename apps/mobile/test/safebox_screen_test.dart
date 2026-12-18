// The Safe Box on screen: adding, opening, changing and removing, and what it says when something goes wrong.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mindpulse/core/i18n.dart';
import 'package:mindpulse/features/safebox/safebox_item.dart';
import 'package:mindpulse/features/safebox/safebox_screen.dart';
import 'package:mindpulse/features/safebox/safebox_store.dart';

import 'phase4_test.dart' as h;

/// Fails to save or list when told to.
class _Moody extends MemorySafeboxStore {
  Object? saveError;
  bool listFails = false;
  Duration slow = Duration.zero;
  int puts = 0;
  List<SafeboxEntry> extra = const [];

  @override
  Future<void> put(SafeboxEntry e, {Uint8List? thumbnail}) async {
    puts++;
    if (slow > Duration.zero) await Future<void>.delayed(slow);
    if (saveError != null) throw saveError!;
    await super.put(e, thumbnail: thumbnail);
  }

  @override
  Future<List<SafeboxEntry>> list() async => listFails ? throw const FileSystemException('x') : [...await super.list(), ...extra];
}

class _Bangla extends LocaleNotifier {
  @override
  String build() => 'bn';
}

SafeboxEntry _note(String title, String text) => SafeboxEntry(id: SafeboxEntry.newId(), kind: 'note', title: title, createdAt: DateTime(2026, 12, 17), text: text);

void main() {
  setUpAll(() => h.i18n = h.loadI18n());

  Future<_Moody> open(WidgetTester tester, {_Moody? store, String tab = 'note', bool bangla = false}) async {
    final s = store ?? _Moody();
    final fake = h.FakeApi(); // every request fails: the phone must not care
    await h.pumpScreen(tester, fake, SafeBoxScreen(initialTab: tab), store: s, size: const Size(393, 852), overrides: [if (bangla) localeProvider.overrideWith(_Bangla.new)]);
    return s;
  }

  Future<void> add(WidgetTester tester, {String title = 'Good day', String text = 'You did it.'}) async {
    await tester.tap(find.text('+ Add something comforting'));
    await tester.pumpAndSettle();
    if (title.isNotEmpty) await tester.enterText(find.widgetWithText(TextField, 'Title'), title);
    if (text.isNotEmpty) await tester.enterText(find.widgetWithText(TextField, 'Note'), text);
    await tester.pump();
  }

  testWidgets('add a note with the server down: saved on the phone, marked not synced, and it opens in full', (tester) async {
    await open(tester);
    await add(tester, text: 'You did it.\n${'A long note. ' * 40}The end.');
    await tester.tap(find.text('Save to Safe Box'));
    await tester.pumpAndSettle();
    expect(find.text("Saved on this phone, will sync when you're online."), findsOneWidget);
    expect(find.text('Saved to your Safe Box'), findsNothing, reason: 'only once the server has it');
    expect(find.text('Good day'), findsOneWidget);
    expect(find.text('Not synced yet'), findsOneWidget);

    await tester.tap(find.text('Good day'));
    await tester.pumpAndSettle();
    expect(find.byType(SafeboxItemScreen), findsOneWidget);
    expect(find.textContaining('The end.'), findsOneWidget);
  });

  testWidgets("with the phone's navigation bar, the sheet's last button stays above it", (tester) async {
    tester.view.padding = const FakeViewPadding(bottom: 48);
    tester.view.viewPadding = const FakeViewPadding(bottom: 48);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    await open(tester);
    await add(tester);
    final cancel = tester.getRect(find.text('Cancel'));
    expect(cancel.bottom, lessThanOrEqualTo(852 - 48));
  });

  testWidgets('a save that fails says so, keeps what was typed, and Try again works', (tester) async {
    final store = await open(tester, store: _Moody()..saveError = const FileSystemException('full', null, OSError('No space left', 28)));
    await add(tester);
    await tester.tap(find.text('Save to Safe Box'));
    await tester.pumpAndSettle();
    expect(find.textContaining('out of space'), findsOneWidget);
    expect(find.text('Saved to your Safe Box'), findsNothing);
    expect(find.text('You did it.'), findsOneWidget);

    store.saveError = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text("Saved on this phone, will sync when you're online."), findsOneWidget);
  });

  testWidgets('what is missing is said next to the field, and nothing is saved', (tester) async {
    final store = await open(tester);
    await add(tester, title: '', text: '');
    await tester.tap(find.text('Save to Safe Box'));
    await tester.pump();
    expect(find.text('Give it a title first.'), findsOneWidget);
    expect(find.text('Write your note first.'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Playlist'));
    await tester.pump();
    await tester.enterText(find.widgetWithText(TextField, 'Link'), 'my songs');
    await tester.tap(find.text('Save to Safe Box'));
    await tester.pump();
    expect(find.textContaining('Add a link'), findsOneWidget);
    expect(store.puts, 0);
  });

  testWidgets('tapping Save twice saves once', (tester) async {
    final store = await open(tester, store: _Moody()..slow = const Duration(seconds: 1));
    await add(tester);
    await tester.tap(find.text('Save to Safe Box'));
    await tester.pump();
    await tester.tap(find.text('Saving…'), warnIfMissed: false);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(store.puts, 1);
  });

  testWidgets('leaving with something typed asks first; leaving an empty form does not', (tester) async {
    await open(tester);
    await add(tester);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Leave without saving?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.text('You did it.'), findsOneWidget);
    await tester.tapAt(const Offset(20, 5)); // outside the sheet
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leave'));
    await tester.pumpAndSettle();
    expect(find.text('Save to Safe Box'), findsNothing);

    await add(tester, title: '', text: '');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Leave without saving?'), findsNothing);
    expect(find.text('Save to Safe Box'), findsNothing);
  });

  testWidgets('edit, then delete with one confirmation', (tester) async {
    final store = _Moody();
    await store.put(_note('Good day', 'You did it.'));
    await open(tester, store: store);
    await tester.tap(find.text('Good day'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Note'), 'You did it again.');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(find.text('You did it again.'), findsOneWidget);
    expect((await store.list()).single.text, 'You did it again.');

    await tester.tap(find.byTooltip('Remove from Safe Box'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.byType(SafeboxItemScreen), findsNothing);
    expect(await store.list(), isEmpty);
    expect(find.text('Nothing here yet. Add something that makes you smile.'), findsOneWidget);
  });

  testWidgets('an item that can\'t be opened says so, and the others still show', (tester) async {
    final store = _Moody()..extra = [SafeboxEntry(id: 'x', kind: 'note', title: '', createdAt: DateTime(2026), locked: true)];
    await store.put(_note('Good day', 'You did it.'));
    await open(tester, store: store);
    expect(find.text('This item can\'t be opened right now'), findsOneWidget);
    expect(find.text('You did it.'), findsOneWidget);
  });

  testWidgets('a Safe Box that can\'t be read offers Try again', (tester) async {
    final store = _Moody()..listFails = true;
    await store.put(_note('Good day', 'You did it.'));
    await open(tester, store: store);
    expect(find.textContaining('Nothing has been lost'), findsOneWidget);
    store.listFails = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Good day'), findsOneWidget);
  });

  testWidgets('empty photos say something kind too', (tester) async {
    await open(tester, tab: 'photo');
    expect(find.text('Nothing here yet. Add something that makes you smile.'), findsOneWidget);
  });

  testWidgets('in Bangla', (tester) async {
    final store = _Moody()..extra = [SafeboxEntry(id: 'x', kind: 'note', title: '', createdAt: DateTime(2026), locked: true)];
    await open(tester, store: store, bangla: true);
    expect(find.text('এটি এখন খোলা যাচ্ছে না'), findsOneWidget);
  });

  group('"Something from your Safe Box" (Companion and Emergency Support)', () {
    Future<void> card(WidgetTester tester, SafeboxStore store, {String? kind}) => h.pumpScreen(
          tester, h.FakeApi(), SafeboxSuggestionCard(kind: kind, emptyTitle: 'Open my Safe Box'), store: store,
          routes: [GoRoute(path: '/safebox', builder: (_, s) => Scaffold(body: Text('SAFE BOX ${s.uri.queryParameters['tab']}')))],
        );

    testWidgets('opens the newest item of the suggested kind', (tester) async {
      final store = MemorySafeboxStore();
      await store.put(SafeboxEntry(id: 'l', kind: 'playlist', title: 'Calm songs', createdAt: DateTime(2026, 12, 16), text: 'https://example.com/a'));
      await store.put(_note('Good day', 'You did it.'));
      await card(tester, store, kind: 'playlist');
      await tester.tap(find.text('Calm songs'));
      await tester.pumpAndSettle();
      expect(find.text('https://example.com/a'), findsOneWidget);
    });

    testWidgets('another kind when there is none of that kind; the Safe Box when it is empty', (tester) async {
      final store = MemorySafeboxStore();
      await store.put(_note('Good day', 'You did it.'));
      await card(tester, store, kind: 'photo');
      expect(find.text('Good day'), findsOneWidget);
      await card(tester, MemorySafeboxStore(), kind: 'photo');
      await tester.tap(find.text('Open my Safe Box'));
      await tester.pumpAndSettle();
      expect(find.text('SAFE BOX photo'), findsOneWidget);
    });
  });
}
