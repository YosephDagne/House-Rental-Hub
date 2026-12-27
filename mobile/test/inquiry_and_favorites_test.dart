import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/auth/models/user_model.dart';
import 'package:flutter_application_1/features/inquiries/models/inquiry_model.dart';
import 'package:flutter_application_1/features/notifications/models/notification_model.dart';

void main() {
  group('Ethiopian User Roles Tests', () {
    test('UserRole parses all roles correctly', () {
      expect(UserRole.fromString('tenant'), UserRole.tenant);
      expect(UserRole.fromString('buyer'), UserRole.buyer);
      expect(UserRole.fromString('landlord'), UserRole.landlord);
      expect(UserRole.fromString('agent'), UserRole.agent);
      expect(UserRole.fromString('admin'), UserRole.admin);
      expect(UserRole.fromString(null), UserRole.tenant);
    });

    test('UserRole serializes to API string correctly', () {
      expect(UserRole.tenant.toApiString(), 'TENANT');
      expect(UserRole.buyer.toApiString(), 'BUYER');
      expect(UserRole.landlord.toApiString(), 'LANDLORD');
      expect(UserRole.agent.toApiString(), 'AGENT');
      expect(UserRole.admin.toApiString(), 'ADMIN');
    });

    test('UserModel helper getters work as expected', () {
      const buyer = UserModel(
        id: '1',
        fullName: 'Abebe Bikila',
        email: 'abebe@ethiopia.et',
        phoneNumber: '+251911223344',
        role: UserRole.buyer,
      );
      expect(buyer.isBuyer, isTrue);
      expect(buyer.isTenant, isFalse);
      expect(buyer.canPostProperty, isFalse);
      expect(buyer.isSearcher, isTrue);

      const agent = UserModel(
        id: '2',
        fullName: 'Chala Tafa',
        email: 'chala@delala.et',
        phoneNumber: '+251922334455',
        role: UserRole.agent,
      );
      expect(agent.isAgent, isTrue);
      expect(agent.canPostProperty, isTrue);
    });
  });

  group('Inquiry Model Tests', () {
    test('InquiryType and InquiryStatus parse and serialize accurately', () {
      expect(InquiryType.fromString('RENTAL_REQUEST'), InquiryType.rentalRequest);
      expect(InquiryType.fromString('PURCHASE_OFFER'), InquiryType.purchaseOffer);
      expect(InquiryType.fromString('VIEWING_REQUEST'), InquiryType.viewingRequest);
      expect(InquiryType.fromString('GENERAL'), InquiryType.general);

      expect(InquiryStatus.fromString('PENDING'), InquiryStatus.pending);
      expect(InquiryStatus.fromString('ACCEPTED'), InquiryStatus.accepted);
      expect(InquiryStatus.fromString('DECLINED'), InquiryStatus.declined);
    });

    test('InquiryModel fromJson deserializes full payload', () {
      final json = {
        'id': 'inq123',
        'property': {
          'id': 'prop456',
          'title': 'Luxury Villa in Old Airport',
          'monthlyRent': 120000,
          'propertyType': 'VILLA',
          'listingType': 'RENT',
          'location': {
            'city': 'Addis Ababa',
            'region': 'Addis Ababa',
            'subCity': 'Bole',
          },
        },
        'sender': {
          'id': 'user1',
          'fullName': 'Almaz Ayana',
          'email': 'almaz@ethiopia.et',
          'phoneNumber': '+251911998877',
        },
        'receiver': {
          'id': 'user2',
          'fullName': 'Haile Gebrselassie',
          'email': 'haile@properties.et',
          'phoneNumber': '+251911001122',
        },
        'type': 'VIEWING_REQUEST',
        'message': 'Selam, I would love to visit this weekend.',
        'contactPhone': '+251911998877',
        'preferredViewingDate': '2026-10-10T10:00:00.000Z',
        'preferredViewingTime': 'Morning (9:00 AM - 12:00 PM)',
        'status': 'PENDING',
      };

      final inquiry = InquiryModel.fromJson(json);
      expect(inquiry.id, 'inq123');
      expect(inquiry.property?.title, 'Luxury Villa in Old Airport');
      expect(inquiry.sender?.fullName, 'Almaz Ayana');
      expect(inquiry.type, InquiryType.viewingRequest);
      expect(inquiry.status, InquiryStatus.pending);
      expect(inquiry.preferredViewingTime, 'Morning (9:00 AM - 12:00 PM)');
    });
  });

  group('Notification Model Tests', () {
    test('NotificationModel fromJson deserializes correctly', () {
      final json = {
        'id': 'notif1',
        'title': 'New Inquiry Received',
        'body': 'You have a viewing request for Bole Villa',
        'type': 'NEW_INQUIRY',
        'isRead': false,
        'createdAt': '2026-10-03T09:00:00.000Z',
      };

      final notif = NotificationModel.fromJson(json);
      expect(notif.id, 'notif1');
      expect(notif.title, 'New Inquiry Received');
      expect(notif.type, 'NEW_INQUIRY');
      expect(notif.isRead, isFalse);
    });
  });
}
