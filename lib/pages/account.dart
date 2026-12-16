import 'package:material_ui/material_ui.dart';

class Account {
  const Account({
    required this.id,
    required this.name,
    required this.accountImage,
    required this.location,
    required this.orderCount,
    required this.phoneNumber,
  });

  final String id;
  final String name;
  final String accountImage;
  final String location;
  final int orderCount;
  final String phoneNumber;
}

const ac1 = Account(
  id: '1',
  name: 'Shreeyans Vichare',
  accountImage: 'assets/coffe_ice.png',
  location: 'Mumbai',
  orderCount: 1,
  phoneNumber: '1234567890',
);

class AccountCard extends StatelessWidget {
  const AccountCard({super.key, required this.account});
  final Account account;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 30,
              backgroundImage: AssetImage(account.accountImage),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    account.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text(account.location),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key, required this.account});
  final Account account;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            AccountCard(account: account),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.phone_outlined),
              title: const Text('Phone number'),
            ),
            ListTile(
              leading: const Icon(Icons.receipt_long_outlined),
              title: const Text('Orders'),
              trailing: Text('${account.orderCount}'),
            ),
          ],
        ),
      ),
    );
  }
}

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final _formKey = GlobalKey<FormState>();
  bool _hidePassword = true;

  void _logIn() {
    if (!_formKey.currentState!.validate()) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Form validated')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Log in')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    decoration: const InputDecoration(
                      labelText: 'Phone number',
                    ),
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Enter your phone number:';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    decoration: InputDecoration(
                      labelText: 'Password',
                      suffixIcon: IconButton(
                        tooltip: _hidePassword
                            ? 'Show password'
                            : "Hide password",
                        icon: Icon(
                          _hidePassword
                              ? Icons.visibility
                              : Icons.visibility_off,
                        ),
                        onPressed: () {
                          setState(() {
                            _hidePassword = !_hidePassword;
                          });
                        },
                      ),
                    ),
                    obscureText: _hidePassword,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Enter your password';
                      } else {
                        return null;
                      }
                    },
                  ),
                  const SizedBox(height: 24),
                  FilledButton(onPressed: _logIn, child: const Text('Log in')),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
