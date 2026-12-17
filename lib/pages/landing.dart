import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/drink.dart';
import '../services/api_service.dart';
import 'account.dart';

class Landing extends StatefulWidget {
  const Landing({super.key, this.api});

  final ApiService? api;

  @override
  State<Landing> createState() => _LandingState();
}

class _LandingState extends State<Landing> {
  int _selectedIndex = 0;
  int _selectedTab = 1;
  var _profileNavigatorKey = GlobalKey<NavigatorState>();
  late final _api = widget.api ?? ApiService();
  final _menuPageController = PageController(keepPage: false);
  List<Drink> drinks = [];
  bool _isLoadingMenu = false;
  String? _menuError;
  StreamSubscription<AuthState>? _authSubscription;
  String? _cartUserId;
  int _cartGeneration = 0;
  bool _isLoadingCart = false;
  bool _isUpdatingCart = false;
  bool _isCheckingOut = false;
  String? _cartError;
  String? _checkoutRequestId;
  final Map<String, Drink> _cartProducts = {};

  Future<void> _loadMenu() async {
    if (_isLoadingMenu) return;
    setState(() {
      _isLoadingMenu = true;
      _menuError = null;
    });
    try {
      final response = await _api.getMenu();
      final fetchedDrinks = (response as List)
          .map((item) => Drink.fromJson(item as Map<String, dynamic>))
          .toList();
      if (!mounted) return;
      if (_menuPageController.hasClients) {
        _menuPageController.jumpToPage(0);
      }
      setState(() {
        drinks = fetchedDrinks;
        _selectedIndex = 0;
        _isLoadingMenu = false;
      });
    } catch (error) {
      if (!mounted) return;
      debugPrint('Unable to load menu: $error');
      setState(() {
        _menuError = error.toString();
        _isLoadingMenu = false;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    final auth = Supabase.instance.client.auth;
    _cartUserId = auth.currentUser?.id;
    if (_cartUserId != null) _loadCart();
    _authSubscription = auth.onAuthStateChange.listen(
      (_) => _syncCartUser(),
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('Cart session error: $error');
      },
    );
    _loadMenu();
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _menuPageController.dispose();
    super.dispose();
  }

  void _changeTab(int index) {
    setState(() {
      _selectedTab = index;
    });
    if (index == 0 && _cartUserId != null) _loadCart();
  }

  final Map<String, int> _quantities = {};

  bool get _cartBusy => _isLoadingCart || _isUpdatingCart || _isCheckingOut;

  void _syncCartUser() {
    if (!mounted) return;
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == _cartUserId) {
      if (userId != null && _cartError != null && !_cartBusy) _loadCart();
      return;
    }
    setState(() {
      _cartUserId = userId;
      _cartGeneration++;
      _quantities.clear();
      _cartProducts.clear();
      _cartError = null;
      _checkoutRequestId = null;
      _isLoadingCart = false;
      _isUpdatingCart = false;
      _isCheckingOut = false;
      // Discard private profile routes when the account changes.
      _profileNavigatorKey = GlobalKey<NavigatorState>();
    });
    if (userId != null) _loadCart();
  }

  bool _sameCart(int generation) =>
      mounted &&
      generation == _cartGeneration &&
      Supabase.instance.client.auth.currentUser?.id == _cartUserId;

  Future<void> _loadCart() async {
    if (Supabase.instance.client.auth.currentUser?.id != _cartUserId) {
      _syncCartUser();
      return;
    }
    if (_cartUserId == null || _cartBusy) return;
    final generation = _cartGeneration;
    setState(() {
      _isLoadingCart = true;
      _cartError = null;
    });
    try {
      final rows = await _api.getCart() as List;
      final quantities = <String, int>{};
      final products = <String, Drink>{};
      for (final row in rows) {
        final data = row as Map<String, dynamic>;
        final id = data['drink_id'] as String;
        quantities[id] = data['quantity'] as int;
        final drink = data['drinks'];
        if (drink is Map<String, dynamic>) {
          products[id] = Drink.fromJson(drink);
        }
      }
      if (!_sameCart(generation)) return;
      setState(() {
        _quantities
          ..clear()
          ..addAll(quantities);
        _cartProducts
          ..clear()
          ..addAll(products);
      });
    } catch (error) {
      if (!_sameCart(generation)) return;
      setState(() => _cartError = 'Unable to load your saved cart.');
      debugPrint('Unable to load cart: $error');
    } finally {
      if (_sameCart(generation)) setState(() => _isLoadingCart = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _changeQuantity(String drinkId, int change) async {
    if (Supabase.instance.client.auth.currentUser?.id != _cartUserId) {
      _syncCartUser();
      return;
    }
    if (_cartBusy || _cartError != null || _checkoutRequestId != null) return;
    final nextQuantity = (_quantities[drinkId] ?? 0) + change;
    if (nextQuantity < 0 || nextQuantity > 20) return;

    final generation = _cartGeneration;
    if (_cartUserId != null) {
      bool failed = false;
      setState(() => _isUpdatingCart = true);
      try {
        await _api.updateCart(drinkId, nextQuantity);
      } catch (error) {
        failed = true;
        if (_sameCart(generation)) {
          _showMessage(
            'Unable to update cart. ${error is ApiException ? error.message : 'Try again.'}',
          );
        }
        return;
      } finally {
        if (_sameCart(generation)) {
          setState(() => _isUpdatingCart = false);
          if (failed) _loadCart();
        }
      }
    }
    if (!_sameCart(generation)) return;

    setState(() {
      if (nextQuantity == 0) {
        _quantities.remove(drinkId);
        _cartProducts.remove(drinkId);
      } else {
        _quantities[drinkId] = nextQuantity;
        for (final drink in drinks) {
          if (drink.id == drinkId) _cartProducts[drinkId] = drink;
        }
      }
    });
  }

  String _newRequestId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<void> _checkout() async {
    if (Supabase.instance.client.auth.currentUser?.id != _cartUserId) {
      _syncCartUser();
      return;
    }
    if (_cartUserId == null || _cartBusy) return;
    if (_checkoutRequestId == null &&
        (_quantities.isEmpty ||
            _cartError != null ||
            _quantities.keys.any((id) => !_cartProducts.containsKey(id)))) {
      return;
    }
    final generation = _cartGeneration;
    final requestId = _checkoutRequestId ?? _newRequestId();
    setState(() {
      _checkoutRequestId = requestId;
      _isCheckingOut = true;
    });
    try {
      final response = await _api.placeOrder(requestId);
      if (response is! Map || response['order_id'] is! String) {
        throw StateError('Invalid checkout response');
      }
      if (!_sameCart(generation)) return;
      setState(() {
        _quantities.clear();
        _cartProducts.clear();
        _checkoutRequestId = null;
      });
      _showMessage('Order placed successfully!');
    } catch (error) {
      if (!_sameCart(generation)) return;
      if (error is ApiException &&
          [400, 404, 409, 422].contains(error.statusCode)) {
        // An explicit client error is a definitive rejection. Network/server
        // failures are ambiguous; retain the request ID for a safe retry.
        setState(() => _checkoutRequestId = null);
      }
      _showMessage(
        error is ApiException
            ? error.message
            : 'Checkout could not be confirmed. Retry the same order.',
      );
    } finally {
      if (_sameCart(generation)) {
        setState(() => _isCheckingOut = false);
        _loadCart();
      }
    }
  }

  Widget _buildDrinkImage(Drink drink, {double placeholderSize = 80}) {
    final uri = Uri.tryParse(drink.imageUrl?.trim() ?? '');
    final placeholder = Icon(Icons.local_cafe, size: placeholderSize);
    if (uri == null ||
        uri.host.isEmpty ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      return placeholder;
    }
    return Image.network(
      uri.toString(),
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) => placeholder,
    );
  }

  Widget _buildCart() {
    final entries = _quantities.entries.toList();
    final totalPaise = entries.fold<int>(
      0,
      (total, entry) =>
          total + (_cartProducts[entry.key]?.pricePaise ?? 0) * entry.value,
    );
    final hasUnavailable = entries.any(
      (entry) => !_cartProducts.containsKey(entry.key),
    );
    final canEdit =
        !_cartBusy && _checkoutRequestId == null && _cartError == null;
    final canCheckout =
        _cartUserId != null &&
        !_cartBusy &&
        (_checkoutRequestId != null ||
            (entries.isNotEmpty && !hasUnavailable && _cartError == null));

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text('Your cart', style: Theme.of(context).textTheme.headlineMedium),

          const SizedBox(height: 24),

          if (_isLoadingCart) const LinearProgressIndicator(),
          if (_cartError != null)
            TextButton(
              onPressed: _cartBusy ? null : _loadCart,
              child: Text('$_cartError Retry'),
            ),
          if (entries.isEmpty && !_isLoadingCart && _cartError == null)
            const Text('Your cart is empty'),

          for (final entry in entries)
            ListTile(
              title: Text(_cartProducts[entry.key]?.name ?? entry.key),
              subtitle: Text(
                _cartProducts.containsKey(entry.key)
                    ? '₹${(_cartProducts[entry.key]!.pricePaise / 100).toStringAsFixed(2)} each'
                    : 'Currently unavailable',
              ),
              leading: SizedBox(
                width: 50,
                height: 50,
                child: _cartProducts.containsKey(entry.key)
                    ? _buildDrinkImage(
                        _cartProducts[entry.key]!,
                        placeholderSize: 32,
                      )
                    : const Icon(Icons.local_cafe_outlined),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('x${entry.value}'),
                  IconButton(
                    tooltip:
                        'Remove ${_cartProducts[entry.key]?.name ?? entry.key} from cart',
                    onPressed: canEdit
                        ? () => _changeQuantity(entry.key, -entry.value)
                        : null,
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ),
            ),
          if (entries.isNotEmpty) ...[
            const Divider(),
            ListTile(
              title: const Text('Subtotal'),
              trailing: Text('₹${(totalPaise / 100).toStringAsFixed(2)}'),
            ),
          ],
          if (hasUnavailable)
            const Text('Remove unavailable drinks before checkout.'),
          if (_cartUserId == null) ...[
            const Text(
              'Sign in to use your saved cart and place orders. Guest selections are temporary.',
            ),
            OutlinedButton(
              onPressed: () => _changeTab(2),
              child: const Text('Sign in'),
            ),
          ] else ...[
            if (_checkoutRequestId != null && !_isCheckingOut)
              const Text(
                'Checkout is unconfirmed. Retry the same order before editing your cart.',
              ),
            FilledButton(
              onPressed: canCheckout ? _checkout : null,
              child: Text(
                _isCheckingOut
                    ? 'Placing order...'
                    : _checkoutRequestId != null
                    ? 'Retry order'
                    : 'Place order',
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHome() {
    if (_isLoadingMenu) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_menuError != null) {
      return Center(
        child: TextButton(
          onPressed: _loadMenu,
          child: const Text('Unable to load menu. Retry'),
        ),
      );
    }

    if (drinks.isEmpty) {
      return const Center(child: Text('No drinks available'));
    }
    if (_isLoadingMenu) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_menuError != null) {
      return Center(
        child: TextButton(
          onPressed: _loadMenu,
          child: const Text('Unable to load menu. Retry'),
        ),
      );
    }

    if (drinks.isEmpty) {
      return Center(
        child: TextButton(
          onPressed: _loadMenu,
          child: const Text('No drinks available. Refresh'),
        ),
      );
    }

    final selectedDrink = drinks[_selectedIndex];
    final quantity = _quantities[selectedDrink.id] ?? 0;
    final today = DateTime.now();
    final dateLabel = '${today.day}/${today.month}/${today.year}';
    final quantityButtonStyle = IconButton.styleFrom(
      backgroundColor: const Color(0xFFC5EF8A),
      foregroundColor: Colors.black,
    );

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(dateLabel, style: const TextStyle(fontSize: 18)),
                      const SizedBox(height: 4),
                      Text(
                        'Good Morning Shrey!',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh menu',
                  icon: const Icon(Icons.refresh),
                  onPressed: _loadMenu,
                ),
              ],
            ),
          ),
          Expanded(
            child: PageView.builder(
              controller: _menuPageController,
              itemCount: drinks.length,
              onPageChanged: (index) {
                setState(() {
                  _selectedIndex = index;
                });
              },
              itemBuilder: (context, index) {
                final drink = drinks[index];

                return Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Expanded(child: _buildDrinkImage(drink)),
                      const SizedBox(height: 8),
                      Text(drink.name, style: const TextStyle(fontSize: 28)),
                    ],
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Add to Cart'),
                IconButton.filled(
                  tooltip: 'Remove one ${selectedDrink.name}',
                  icon: const Icon(Icons.remove),
                  onPressed:
                      quantity == 0 ||
                          _cartBusy ||
                          _checkoutRequestId != null ||
                          _cartError != null
                      ? null
                      : () => _changeQuantity(selectedDrink.id, -1),
                  style: quantityButtonStyle,
                ),
                Text('$quantity'),
                IconButton.filled(
                  tooltip: 'Add one ${selectedDrink.name}',
                  icon: const Icon(Icons.add),
                  onPressed:
                      quantity >= 20 ||
                          _cartBusy ||
                          _checkoutRequestId != null ||
                          _cartError != null
                      ? null
                      : () => _changeQuantity(selectedDrink.id, 1),
                  style: quantityButtonStyle,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFC5EF8A),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(
                tooltip: 'Cart',
                icon: const Icon(Icons.shopping_bag_outlined),
                isSelected: _selectedTab == 0,
                selectedIcon: const Icon(Icons.shopping_bag),
                onPressed: () => _changeTab(0),
              ),
              IconButton(
                tooltip: 'Home',
                icon: const Icon(Icons.home_outlined),
                selectedIcon: const Icon(Icons.home),
                isSelected: _selectedTab == 1,
                onPressed: () => _changeTab(1),
              ),
              IconButton(
                tooltip: 'Profile',
                icon: const Icon(Icons.person_outline),
                selectedIcon: const Icon(Icons.person),
                isSelected: _selectedTab == 2,
                onPressed: () => _changeTab(2),
              ),
            ],
          ),
        ),
      ),

      body: IndexedStack(
        index: _selectedTab,
        sizing: StackFit.expand,
        children: [
          _buildCart(),
          _buildHome(),
          // Keep profile routes (including Edit Profile) inside this tab.
          NavigatorPopHandler<Object?>(
            enabled: _selectedTab == 2,
            onPopWithResult: (result) {
              final navigator = _profileNavigatorKey.currentState;
              if (_selectedTab == 2 &&
                  navigator != null &&
                  navigator.canPop()) {
                navigator.pop(result);
              }
            },
            child: Navigator(
              key: _profileNavigatorKey,
              onGenerateRoute: (_) =>
                  MaterialPageRoute<void>(builder: (_) => const AccountGate()),
            ),
          ),
        ],
      ),
    );
  }
}
