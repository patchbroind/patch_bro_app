
import 'profile_location.dart';

class ProfileData {
  const ProfileData({
    required this.name,
    required this.email,
    this.contactEmail,
    required this.phone,
    required this.address1,
    required this.address2,
    required this.pinCode,
    required this.state,
    required this.location,
    required this.isWorker,
  });

  final String name;

  /// Email displayed in the profile form.
  ///
  /// For phone accounts, this is the PatchBro contact email.
  /// For Google/Apple accounts, this can be the provider identity email.
  final String email;

  /// PatchBro contact email that is allowed to be saved in profiles.email.
  ///
  /// Keep null for Google/Apple identity emails and unknown providers.
  final String? contactEmail;

  final String phone;
  final String address1;
  final String address2;
  final String pinCode;
  final String state;
  final ProfileLocation location;
  final bool isWorker;

  /// Whether this operation should update the PatchBro contact email.
  bool get shouldSaveContactEmail => contactEmail != null;
}
