import 'package:flutter/material.dart';

import '../models/user_model.dart';
import '../services/user_service.dart';

class AddressScreen extends StatefulWidget {
  const AddressScreen({super.key});

  static const routeName = '/addresses';

  @override
  State<AddressScreen> createState() => _AddressScreenState();
}

class _AddressScreenState extends State<AddressScreen> {
  final UserService _service = UserService();
  List<Address> _addresses = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final items = await _service.getAddresses();
    if (!mounted) return;
    setState(() => _addresses = items);
  }

  Future<void> _editAddress({Address? current}) async {
    final labelCtrl = TextEditingController(text: current?.label ?? 'Home');
    final receiverCtrl = TextEditingController(text: current?.receiver ?? '');
    final phoneCtrl = TextEditingController(text: current?.phone ?? '');
    final addrCtrl = TextEditingController(text: current?.fullAddress ?? '');

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(current == null ? 'Add Address' : 'Edit Address'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: labelCtrl,
                decoration: const InputDecoration(labelText: 'Label'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: receiverCtrl,
                decoration: const InputDecoration(labelText: 'Receiver'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: phoneCtrl,
                decoration: const InputDecoration(labelText: 'Phone'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: addrCtrl,
                decoration: const InputDecoration(labelText: 'Address'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result != true) return;

    final model = Address(
      id: current?.id ?? '',
      label: labelCtrl.text.trim(),
      receiver: receiverCtrl.text.trim(),
      phone: phoneCtrl.text.trim(),
      fullAddress: addrCtrl.text.trim(),
      isDefault: current?.isDefault ?? _addresses.isEmpty,
    );

    if (current == null) {
      await _service.addAddress(model);
    } else {
      await _service.updateAddress(model);
    }

    await _load();
  }

  Future<void> _setDefault(Address address) async {
    for (final item in _addresses) {
      if (item.isDefault == (item.id == address.id)) continue;
      await _service.updateAddress(
        Address(
          id: item.id,
          label: item.label,
          receiver: item.receiver,
          phone: item.phone,
          fullAddress: item.fullAddress,
          isDefault: item.id == address.id,
        ),
      );
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Addresses')),
      body: ListView.builder(
        itemCount: _addresses.length,
        itemBuilder: (context, index) {
          final address = _addresses[index];
          return Card(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: ListTile(
              title: Row(
                children: [
                  Expanded(
                    child: Text('${address.label} - ${address.receiver}'),
                  ),
                  if (address.isDefault)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE9F8F0),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'Default',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              subtitle: Text(address.fullAddress),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: address.isDefault
                        ? null
                        : () => _setDefault(address),
                    icon: const Icon(Icons.check_circle_outline_rounded),
                  ),
                  IconButton(
                    onPressed: () => _editAddress(current: address),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                  IconButton(
                    onPressed: () async {
                      await _service.deleteAddress(address.id);
                      await _load();
                    },
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _editAddress,
        child: const Icon(Icons.add),
      ),
    );
  }
}
