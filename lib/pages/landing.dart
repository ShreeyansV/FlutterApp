import 'package:material_ui/material_ui.dart';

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
  final Map<String, int> _quantities = {};

  void _changeQuantity(String drinkId, int change) {
    final nextQuantity = (_quantities[drinkId] ?? 0) + change;
    if (nextQuantity < 0) return;

    setState(() {
      _quantities[drinkId] = nextQuantity;
    });
  }

  @override
  Widget build(BuildContext context) {
    final selectedDrink = drinks[_selectedIndex];
    final quantity = _quantities[selectedDrink.id] ?? 0;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 24, 24, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Good Morning Shrey!',
                  style: TextStyle(fontSize: 28),
                ),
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
                  IconButton(
                    tooltip: 'Add one ${selectedDrink.name}',
                    icon: const Icon(Icons.add),
                    onPressed: () => _changeQuantity(selectedDrink.id, 1),
                  ),
                  Text('$quantity'),
                  IconButton(
                    tooltip: 'Remove one ${selectedDrink.name}',
                    icon: const Icon(Icons.remove),
                    onPressed: quantity == 0
                        ? null
                        : () => _changeQuantity(selectedDrink.id, -1),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
