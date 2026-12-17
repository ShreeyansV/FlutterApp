import 'package:material_ui/material_ui.dart';

import 'account.dart';

class Drink {
  const Drink({required this.id, required this.name, required this.assetPath});

  final String id;
  final String name;
  final String assetPath;
}

const drinks = [
  Drink(
    id: 'iced-coffee',
    name: 'Iced Coffee',
    assetPath: 'assets/coffe_ice.png',
  ),
  Drink(id: 'latte', name: 'Latte', assetPath: 'assets/latte.png'),
  Drink(id: 'tea', name: 'Tea', assetPath: 'assets/tea.png'),
];

class Landing extends StatefulWidget {
  const Landing({super.key});

  @override
  State<Landing> createState() => _LandingState();
}

class _LandingState extends State<Landing> {
  int _selectedIndex = 0;
  int _selectedTab = 1;
  final _profileNavigatorKey = GlobalKey<NavigatorState>();

  void _changeTab(int index) {
    setState(() {
      _selectedTab = index;
    });
  }

  final Map<String, int> _quantities = {};

  void _changeQuantity(String drinkId, int change) {
    final nextQuantity = (_quantities[drinkId] ?? 0) + change;
    if (nextQuantity < 0) return;

    setState(() {
      _quantities[drinkId] = nextQuantity;
    });
  }

  Widget _buildCart() {
    final cartDrinks = drinks
        .where((drink) => (_quantities[drink.id] ?? 0) > 0)
        .toList();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text('Your cart', style: Theme.of(context).textTheme.headlineMedium),

          const SizedBox(height: 24),

          if (cartDrinks.isEmpty) const Text('Your cart is empty'),

          for (final drink in cartDrinks)
            ListTile(
              title: Text(drink.name),
              leading: Image.asset(drink.assetPath, width: 50),
              trailing: Text('x${_quantities[drink.id]}'),
            ),
        ],
      ),
    );
  }

  Widget _buildHome() {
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
          Expanded(
            child: PageView.builder(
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
                      Expanded(
                        child: Image.asset(
                          drink.assetPath,
                          fit: BoxFit.contain,
                        ),
                      ),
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
                  onPressed: quantity == 0
                      ? null
                      : () => _changeQuantity(selectedDrink.id, -1),
                  style: quantityButtonStyle,
                ),
                Text('$quantity'),
                IconButton.filled(
                  tooltip: 'Add one ${selectedDrink.name}',
                  icon: const Icon(Icons.add),
                  onPressed: () => _changeQuantity(selectedDrink.id, 1),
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
