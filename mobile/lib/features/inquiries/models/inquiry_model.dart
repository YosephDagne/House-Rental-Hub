import '../../properties/models/property.dart';

enum InquiryType {
  general,
  rentalRequest,
  purchaseOffer,
  viewingRequest;

  String get displayName {
    switch (this) {
      case InquiryType.rentalRequest:
        return 'Rental Request (የኪራይ ጥያቄ)';
      case InquiryType.purchaseOffer:
        return 'Purchase Offer (የግዢ ጥያቄ)';
      case InquiryType.viewingRequest:
        return 'Schedule Viewing (የጉብኝት ቀጠሮ)';
      case InquiryType.general:
        return 'General Inquiry (አጠቃላይ ጥያቄ)';
    }
  }

  String toApiString() {
    switch (this) {
      case InquiryType.rentalRequest:
        return 'GENERAL';
      case InquiryType.purchaseOffer:
        return 'OFFER';
      case InquiryType.viewingRequest:
        return 'VIEWING_REQUEST';
      case InquiryType.general:
        return 'GENERAL';
    }
  }

  static InquiryType fromString(String? val) {
    if (val == null) return InquiryType.general;
    switch (val.toUpperCase().trim()) {
      case 'RENTAL_REQUEST':
        return InquiryType.rentalRequest;
      case 'PURCHASE_OFFER':
      case 'OFFER':
        return InquiryType.purchaseOffer;
      case 'VIEWING_REQUEST':
        return InquiryType.viewingRequest;
      case 'QUESTION':
        return InquiryType.general;
      default:
        return InquiryType.general;
    }
  }
}

enum InquiryStatus {
  pending,
  accepted,
  declined,
  completed;

  String get displayName {
    switch (this) {
      case InquiryStatus.pending:
        return 'Pending Review';
      case InquiryStatus.accepted:
        return 'Accepted / Scheduled';
      case InquiryStatus.declined:
        return 'Declined';
      case InquiryStatus.completed:
        return 'Completed';
    }
  }

  String toApiString() => name.toUpperCase();

  static InquiryStatus fromString(String? val) {
    if (val == null) return InquiryStatus.pending;
    switch (val.toUpperCase().trim()) {
      case 'ACCEPTED':
        return InquiryStatus.accepted;
      case 'DECLINED':
        return InquiryStatus.declined;
      case 'COMPLETED':
        return InquiryStatus.completed;
      default:
        return InquiryStatus.pending;
    }
  }
}

class InquiryUserSummary {
  final String id;
  final String fullName;
  final String email;
  final String phoneNumber;
  final String? profileImage;

  const InquiryUserSummary({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phoneNumber,
    this.profileImage,
  });

  factory InquiryUserSummary.fromJson(dynamic json) {
    if (json is Map<String, dynamic>) {
      return InquiryUserSummary(
        id: json['id']?.toString() ?? json['_id']?.toString() ?? '',
        fullName: json['fullName'] ?? json['name'] ?? 'User',
        email: json['email'] ?? '',
        phoneNumber: json['phoneNumber'] ?? json['phone'] ?? '',
        profileImage: json['profileImage'] ?? json['avatarUrl'],
      );
    }
    return InquiryUserSummary(
      id: json?.toString() ?? '',
      fullName: 'User',
      email: '',
      phoneNumber: '',
    );
  }
}

class InquiryModel {
  final String id;
  final String propertyId;
  final Property? property;
  final String senderId;
  final InquiryUserSummary? sender;
  final String receiverId;
  final InquiryUserSummary? receiver;
  final InquiryType type;
  final String message;
  final String contactPhone;
  final String contactEmail;
  final DateTime? preferredViewingDate;
  final String preferredViewingTime;
  final InquiryStatus status;
  final String landlordReply;
  final DateTime? createdAt;

  const InquiryModel({
    required this.id,
    required this.propertyId,
    this.property,
    required this.senderId,
    this.sender,
    required this.receiverId,
    this.receiver,
    required this.type,
    required this.message,
    required this.contactPhone,
    this.contactEmail = '',
    this.preferredViewingDate,
    this.preferredViewingTime = '',
    this.status = InquiryStatus.pending,
    this.landlordReply = '',
    this.createdAt,
  });

  factory InquiryModel.fromJson(Map<String, dynamic> json) {
    Property? prop;
    String pId = '';
    if (json['property'] is Map<String, dynamic>) {
      prop = Property.fromJson(json['property']);
      pId = prop.id;
    } else if (json['property'] != null) {
      pId = json['property'].toString();
    }

    InquiryUserSummary? s;
    String sId = '';
    if (json['sender'] is Map<String, dynamic>) {
      s = InquiryUserSummary.fromJson(json['sender']);
      sId = s.id;
    } else if (json['sender'] != null) {
      sId = json['sender'].toString();
    }

    InquiryUserSummary? r;
    String rId = '';
    if (json['receiver'] is Map<String, dynamic>) {
      r = InquiryUserSummary.fromJson(json['receiver']);
      rId = r.id;
    } else if (json['receiver'] != null) {
      rId = json['receiver'].toString();
    }

    DateTime? viewingDate;
    if (json['preferredViewingDate'] != null) {
      viewingDate = DateTime.tryParse(json['preferredViewingDate'].toString());
    }

    DateTime? created;
    if (json['createdAt'] != null) {
      created = DateTime.tryParse(json['createdAt'].toString());
    }

    return InquiryModel(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? '',
      propertyId: pId,
      property: prop,
      senderId: sId,
      sender: s,
      receiverId: rId,
      receiver: r,
      type: InquiryType.fromString(json['type']?.toString()),
      message: json['message']?.toString() ?? '',
      contactPhone: json['contactPhone']?.toString() ?? '',
      contactEmail: json['contactEmail']?.toString() ?? '',
      preferredViewingDate: viewingDate,
      preferredViewingTime: json['preferredViewingTime']?.toString() ?? '',
      status: InquiryStatus.fromString(json['status']?.toString()),
      landlordReply: json['landlordReply']?.toString() ?? '',
      createdAt: created,
    );
  }
}
