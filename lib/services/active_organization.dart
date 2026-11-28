import '../models/organization.dart';
import '../models/organization_member.dart';

class ActiveOrganization {
  ActiveOrganization._();

  static Organization? organization;
  static OrganizationMember? membership;

  static String? get id => organization?.id;
  static bool get isOwner =>
      membership?.role == OrganizationMemberRole.owner;

  static void set({
    required Organization organization,
    required OrganizationMember membership,
  }) {
    ActiveOrganization.organization = organization;
    ActiveOrganization.membership = membership;
  }

  static void clear() {
    organization = null;
    membership = null;
  }
}
