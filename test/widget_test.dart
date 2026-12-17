import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:myapp/pages/account.dart';
import 'package:myapp/pages/landing.dart';
import 'package:myapp/services/api_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Keep authentication local to the tests; no real credentials or network calls.
class _MemoryAuthStorage extends GotrueAsyncStorage {
  final _values = <String, String>{};

  @override
  Future<String?> getItem({required String key}) async => _values[key];

  @override
  Future<void> setItem({required String key, required String value}) async {
    _values[key] = value;
  }

  @override
  Future<void> removeItem({required String key}) async {
    _values.remove(key);
  }
}

Map<String, dynamic> _drink(String id, String name) => {
  'id': id,
  'name': name,
  'description': 'Test drink',
  'category': 'Coffee',
  'price_paise': 15000,
  'image_url': null,
};

class _TestApi extends ApiService {
  List<Map<String, dynamic>> menu = [
    _drink('iced-coffee', 'Iced Coffee'),
    _drink('latte', 'Latte'),
  ];

  @override
  Future<dynamic> getMenu() async => menu;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Supabase.initialize(
      url: 'https://example.supabase.co',
      publishableKey: 'test-publishable-key',
      authOptions: FlutterAuthClientOptions(
        autoRefreshToken: false,
        detectSessionInUri: false,
        persistSession: false,
        pkceAsyncStorage: _MemoryAuthStorage(),
      ),
    );
  });

  tearDownAll(() async {
    await Supabase.instance.dispose();
  });

  testWidgets('Cart and selected drink survive tab changes', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Landing(api: _TestApi())));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add one Iced Coffee'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(PageView), const Offset(-550, 0));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Add one Latte').hitTestable(), findsOneWidget);

    await tester.tap(find.byTooltip('Cart'));
    await tester.pumpAndSettle();
    expect(find.text('Your cart').hitTestable(), findsOneWidget);
    expect(find.text('x1').hitTestable(), findsOneWidget);
    expect(find.byTooltip('Home').hitTestable(), findsOneWidget);

    await tester.tap(find.byTooltip('Home'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Add one Latte').hitTestable(), findsOneWidget);
  });

  testWidgets('Profile navigation keeps the navbar visible', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Landing(api: _TestApi())));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();
    expect(find.byType(AccountPage).hitTestable(), findsOneWidget);

    final profileNavigator = Navigator.of(
      tester.element(find.byType(AccountPage)),
    );
    profileNavigator.push<void>(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Profile detail')),
          body: const Center(child: Text('Nested route')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Nested route').hitTestable(), findsOneWidget);
    expect(find.byTooltip('Home').hitTestable(), findsOneWidget);

    await tester.tap(find.byTooltip('Home'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Add one Iced Coffee').hitTestable(), findsOneWidget);

    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Nested route').hitTestable(), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(AccountPage).hitTestable(), findsOneWidget);
    expect(find.byTooltip('Cart').hitTestable(), findsOneWidget);
  });

  testWidgets('Refreshing the menu displays newly added backend drinks', (
    tester,
  ) async {
    final api = _TestApi();
    await tester.pumpWidget(MaterialApp(home: Landing(api: api)));
    await tester.pumpAndSettle();

    api.menu = [_drink('new-drink', 'New Drink'), ...api.menu];
    await tester.tap(find.byTooltip('Refresh menu'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Add one New Drink').hitTestable(), findsOneWidget);
    expect(find.byTooltip('Cart').hitTestable(), findsOneWidget);
  });

  testWidgets('An empty menu can be refreshed without an index error', (
    tester,
  ) async {
    final api = _TestApi()..menu = [];
    await tester.pumpWidget(MaterialApp(home: Landing(api: api)));
    await tester.pumpAndSettle();

    expect(find.text('No drinks available. Refresh'), findsOneWidget);
    api.menu = [_drink('tea', 'Tea')];
    await tester.tap(find.text('No drinks available. Refresh'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Add one Tea').hitTestable(), findsOneWidget);
  });
}
