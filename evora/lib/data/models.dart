class EventItem {
  final String id, orgId, title, picName, picPhone, description, type, locationType, approval, orgName, orgFaculty;
  final DateTime startAt, endAt;
  final DateTime? registrationDeadline;
  final String? location, meetingUrl, bannerUrl, rejectReason, orgLogo;
  final int? quota;

  EventItem.fromMap(Map<String, dynamic> m)
      : id = m['id'],
        orgId = m['organization_id'],
        title = m['title'],
        picName = m['pic_name'],
        picPhone = m['pic_phone'],
        description = m['description'],
        type = m['event_type'],
        locationType = m['location_type'] ?? 'offline',
        approval = m['approval'],
        orgName = m['org_name'] ?? '',
        orgFaculty = m['org_faculty'] ?? '',
        startAt = DateTime.parse(m['start_at']),
        endAt = DateTime.parse(m['end_at']),
        registrationDeadline =
            m['registration_deadline'] == null ? null : DateTime.parse(m['registration_deadline']),
        location = m['location'],
        meetingUrl = m['meeting_url'],
        bannerUrl = m['banner_url'],
        rejectReason = m['reject_reason'],
        orgLogo = m['org_logo'],
        quota = m['quota'];

  /// upcoming | ongoing | finished (dihitung dari waktu, tidak disimpan)
  String get timeStatus {
    final n = DateTime.now();
    if (n.isBefore(startAt)) return 'upcoming';
    if (!n.isAfter(endAt)) return 'ongoing';
    return 'finished';
  }

  bool get registrationClosed => DateTime.now().isAfter(registrationDeadline ?? startAt);
}

class DonationDetail {
  final String recipientName;
  final String? bankName, accountNumber, accountHolder, qrisUrl, purpose, transparencyNote;
  final num? targetAmount;
  final DateTime? deadline;

  DonationDetail.fromMap(Map<String, dynamic> m)
      : recipientName = m['recipient_name'],
        bankName = m['bank_name'],
        accountNumber = m['account_number'],
        accountHolder = m['account_holder'],
        qrisUrl = m['qris_url'],
        purpose = m['purpose'],
        transparencyNote = m['transparency_note'],
        targetAmount = m['target_amount'],
        deadline = m['deadline'] == null ? null : DateTime.parse(m['deadline']);
}

class Org {
  final String id;
  final String? ownerId, description, logoUrl, ownerEmail;
  final String name, faculty, leaderName, contactPhone;
  final bool isActive;

  Org.fromMap(Map<String, dynamic> m)
      : id = m['id'],
        ownerId = m['owner_id'],
        name = m['name'] ?? '',
        faculty = m['faculty'] ?? '',
        leaderName = m['leader_name'] ?? '',
        contactPhone = m['contact_phone'] ?? '',
        description = m['description'],
        logoUrl = m['logo_url'],
        isActive = m['is_active'] ?? true,
        ownerEmail = m['profiles'] is Map ? m['profiles']['email'] : null;
}

class OrgRequest {
  final String id, orgName, faculty, leaderName, phone, status;
  final String? rejectReason, requesterEmail, requesterName;
  final DateTime createdAt;

  OrgRequest.fromMap(Map<String, dynamic> m)
      : id = m['id'],
        orgName = m['org_name'],
        faculty = m['faculty'],
        leaderName = m['leader_name'],
        phone = m['contact_phone'],
        status = m['status'],
        rejectReason = m['reject_reason'],
        createdAt = DateTime.parse(m['created_at']),
        requesterEmail = m['profiles'] is Map ? m['profiles']['email'] : null,
        requesterName = m['profiles'] is Map ? m['profiles']['full_name'] : null;
}

class AppNotif {
  final String id, type, title;
  final String? body;
  final Map<String, dynamic> data;
  final DateTime? readAt;
  final DateTime createdAt;

  AppNotif.fromMap(Map<String, dynamic> m)
      : id = m['id'],
        type = m['type'],
        title = m['title'],
        body = m['body'],
        data = Map<String, dynamic>.from(m['data'] ?? {}),
        readAt = m['read_at'] == null ? null : DateTime.parse(m['read_at']),
        createdAt = DateTime.parse(m['created_at']);
}
