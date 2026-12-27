enum UserRole {
  tenant,
  buyer,
  landlord,
  agent,
  admin;

  static UserRole fromString(String? role) {
    if (role == null) return UserRole.tenant;
    switch (role.toLowerCase().trim()) {
      case 'landlord':
        return UserRole.landlord;
      case 'buyer':
        return UserRole.buyer;
      case 'agent':
        return UserRole.agent;
      case 'admin':
        return UserRole.admin;
      case 'tenant':
      default:
        return UserRole.tenant;
    }
  }

  String toApiString() {
    switch (this) {
      case UserRole.landlord:
        return 'LANDLORD';
      case UserRole.buyer:
        return 'BUYER';
      case UserRole.agent:
        return 'AGENT';
      case UserRole.admin:
        return 'ADMIN';
      case UserRole.tenant:
        return 'TENANT';
    }
  }

  String get displayName {
    switch (this) {
      case UserRole.landlord:
        return 'Landlord (አከራይ)';
      case UserRole.buyer:
        return 'Home Buyer (ገዢ)';
      case UserRole.agent:
        return 'Real Estate Agent (ደላላ/ወኪል)';
      case UserRole.admin:
        return 'Admin (አስተዳዳሪ)';
      case UserRole.tenant:
        return 'Tenant (ተከራይ)';
    }
  }

  String get shortName {
    switch (this) {
      case UserRole.landlord:
        return 'Landlord';
      case UserRole.buyer:
        return 'Buyer';
      case UserRole.agent:
        return 'Agent';
      case UserRole.admin:
        return 'Admin';
      case UserRole.tenant:
        return 'Tenant';
    }
  }
}

class UserModel {
  final String id;
  final String fullName;
  final String email;
  final String phoneNumber;
  final UserRole role;
  final String? avatarUrl;
  final String? profileImagePublicId;
  final String preferredLanguage;
  final bool showPhoneInListings;
  final bool showEmailInListings;
  final DateTime? createdAt;
  final bool isVerified;

  const UserModel({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phoneNumber,
    required this.role,
    this.avatarUrl,
    this.profileImagePublicId,
    this.preferredLanguage = 'en',
    this.showPhoneInListings = true,
    this.showEmailInListings = false,
    this.createdAt,
    this.isVerified = false,
  });

  bool get isTenant => role == UserRole.tenant;
  bool get isBuyer => role == UserRole.buyer;
  bool get isLandlord => role == UserRole.landlord;
  bool get isAgent => role == UserRole.agent;
  bool get isAdmin => role == UserRole.admin;
  bool get canPostProperty => isLandlord || isAgent || isAdmin;
  bool get isSearcher => isTenant || isBuyer;
  String? get profileImage => avatarUrl;

  String get initials {
    final parts = fullName.trim().split(' ');
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts[0].substring(0, 1).toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final privacySettings = json['privacySettings'];
    return UserModel(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? '',
      fullName: json['fullName'] ?? json['name'] ?? '',
      email: json['email'] ?? '',
      phoneNumber: json['phoneNumber'] ?? json['phone'] ?? '',
      role: UserRole.fromString(json['role']?.toString()),
      avatarUrl: json['avatarUrl'] ?? json['profileImage'] ?? json['avatar'],
      profileImagePublicId: json['profileImagePublicId']?.toString(),
      preferredLanguage: json['preferredLanguage'] == 'am' ? 'am' : 'en',
      showPhoneInListings: privacySettings is Map
          ? privacySettings['showPhoneInListings'] != false
          : true,
      showEmailInListings: privacySettings is Map
          ? privacySettings['showEmailInListings'] == true
          : false,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      isVerified: json['isVerified'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'fullName': fullName,
      'email': email,
      'phoneNumber': phoneNumber,
      'role': role.toApiString(),
      'avatarUrl': avatarUrl,
      'profileImagePublicId': profileImagePublicId,
      'preferredLanguage': preferredLanguage,
      'privacySettings': {
        'showPhoneInListings': showPhoneInListings,
        'showEmailInListings': showEmailInListings,
      },
      'createdAt': createdAt?.toIso8601String(),
      'isVerified': isVerified,
    };
  }

  UserModel copyWith({
    String? id,
    String? fullName,
    String? email,
    String? phoneNumber,
    UserRole? role,
    String? avatarUrl,
    String? profileImagePublicId,
    String? preferredLanguage,
    bool? showPhoneInListings,
    bool? showEmailInListings,
    DateTime? createdAt,
    bool? isVerified,
  }) {
    return UserModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      role: role ?? this.role,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      profileImagePublicId: profileImagePublicId ?? this.profileImagePublicId,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      showPhoneInListings: showPhoneInListings ?? this.showPhoneInListings,
      showEmailInListings: showEmailInListings ?? this.showEmailInListings,
      createdAt: createdAt ?? this.createdAt,
      isVerified: isVerified ?? this.isVerified,
    );
  }
}
