class Address {
  const Address({
    required this.id,
    required this.label,
    required this.receiver,
    required this.phone,
    required this.fullAddress,
    this.isDefault = false,
  });

  final String id;
  final String label;
  final String receiver;
  final String phone;
  final String fullAddress;
  final bool isDefault;

  factory Address.fromJson(Map<String, dynamic> json) => Address(
        id: json['id'].toString(),
        label: json['label'] as String? ?? 'Home',
        receiver: json['receiver'] as String? ?? '',
        phone: json['phone'] as String? ?? '',
        fullAddress: json['fullAddress'] as String? ?? '',
        isDefault: json['isDefault'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'receiver': receiver,
        'phone': phone,
        'fullAddress': fullAddress,
        'isDefault': isDefault,
      };
}

class UserProfile {
  const UserProfile({
    required this.id,
    required this.name,
    required this.email,
    this.photoUrl,
    this.isAdmin = false,
    this.phone,
    this.addresses = const [],
  });

  final String id;
  final String name;
  final String email;
  final String? photoUrl;
  final bool isAdmin;
  final String? phone;
  final List<Address> addresses;

    factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
      id: json['id'].toString(),
      name: json['name'] as String? ?? '',
      photoUrl: json['photoUrl'] as String?,
      email: json['email'] as String? ?? '',
      isAdmin: json['isAdmin'] as bool? ?? false,
      phone: json['phone'] as String?,
      addresses: (json['addresses'] as List? ?? const [])
      .map((e) => Address.fromJson(e as Map<String, dynamic>))
      .toList(),
    );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
      'photoUrl': photoUrl,
        'email': email,
        'isAdmin': isAdmin,
        'phone': phone,
        'addresses': addresses.map((e) => e.toJson()).toList(),
      };
}
