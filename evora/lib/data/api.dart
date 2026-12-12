import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/utils.dart';
import 'models.dart';

typedef JMap = Map<String, dynamic>;

List<EventItem> _events(List rows) => rows
    .map<EventItem>((m) => EventItem.fromMap(Map<String, dynamic>.from(m)))
    .toList();

class Api {
  static String get uid => sb.auth.currentUser!.id;
  static String get _now => DateTime.now().toUtc().toIso8601String();

  // ---------- Event (user) ----------
  /// status: null = aktif (berlangsung + akan datang), 'ongoing' | 'upcoming' | 'finished'
  static Future<List<EventItem>> fetchEvents(
      {String? q, String? type, String? status, String? orgId}) async {
    var query = sb
        .from('events_view')
        .select()
        .eq('approval', 'approved')
        .filter('deleted_at', 'is', null);
    if (type != null) query = query.eq('event_type', type);
    if (orgId != null) query = query.eq('organization_id', orgId);
    if (q != null && q.trim().isNotEmpty) {
      final s = q.trim().replaceAll(RegExp(r'[,()%*]'), ' ');
      query = query
          .or('title.ilike.%$s%,description.ilike.%$s%,org_name.ilike.%$s%');
    }
    final rows = await query.order('start_at', ascending: true);
    var list = _events(rows).where((e) {
      final t = e.timeStatus;
      return status == null ? t != 'finished' : t == status;
    }).toList();
    if (status == 'finished') list = list.reversed.toList();
    return list;
  }

  static Future<EventItem> fetchEvent(String id) async => EventItem.fromMap(
      JMap.from(await sb.from('events_view').select().eq('id', id).single()));

  static Future<DonationDetail?> fetchDonation(String eventId) async {
    final r = await sb
        .from('donation_details')
        .select()
        .eq('event_id', eventId)
        .maybeSingle();
    return r == null ? null : DonationDetail.fromMap(r);
  }

  static Future<Map<String, DonationDetail>> fetchDonationsByEventIds(
      List<String> eventIds) async {
    if (eventIds.isEmpty) return {};
    final rows = await sb
        .from('donation_details')
        .select()
        .inFilter('event_id', eventIds);
    return {
      for (final r in rows)
        (r['event_id'] as String):
            DonationDetail.fromMap(Map<String, dynamic>.from(r)),
    };
  }

  static Future<List<Org>> activeOrgs() async {
    final rows = await sb
        .from('organizations')
        .select('id,name,faculty')
        .eq('is_active', true)
        .order('name');
    return rows.map<Org>((m) => Org.fromMap(m)).toList();
  }

  // ---------- Bookmark ----------
  static Future<Set<String>> myBookmarkedIds() async {
    final rows =
        await sb.from('bookmarks').select('event_id').eq('user_id', uid);
    return rows.map<String>((e) => e['event_id'] as String).toSet();
  }

  static Future<bool> isBookmarked(String id) async =>
      (await sb
          .from('bookmarks')
          .select('event_id')
          .eq('event_id', id)
          .eq('user_id', uid)
          .maybeSingle()) !=
      null;

  static Future<void> setBookmark(String id, bool on) async {
    if (on) {
      await sb.from('bookmarks').upsert({'user_id': uid, 'event_id': id});
    } else {
      await sb.from('bookmarks').delete().eq('event_id', id).eq('user_id', uid);
    }
  }

  static Future<List<EventItem>> fetchBookmarked() async {
    final b = await sb.from('bookmarks').select('event_id').eq('user_id', uid);
    final ids = b.map<String>((e) => e['event_id'] as String).toList();
    if (ids.isEmpty) return [];
    final rows = await sb
        .from('events_view')
        .select()
        .inFilter('id', ids)
        .order('start_at');
    return _events(rows).where((e) => e.approval == 'approved').toList();
  }

  // ---------- Partisipasi ----------
  static Future<Set<String>> myJoinedEventIds() async {
    final rows = await sb
        .from('event_participants')
        .select('event_id')
        .eq('user_id', uid);
    return rows.map<String>((e) => e['event_id'] as String).toSet();
  }

  static Future<List<EventItem>> fetchJoinedEvents() async {
    final ids = (await myJoinedEventIds()).toList();
    if (ids.isEmpty) return [];
    final rows = await sb
        .from('events_view')
        .select()
        .inFilter('id', ids)
        .eq('approval', 'approved')
        .filter('deleted_at', 'is', null)
        .order('start_at');
    return _events(rows);
  }

  static Future<JMap?> myParticipation(String eventId) => sb
      .from('event_participants')
      .select()
      .eq('event_id', eventId)
      .eq('user_id', uid)
      .maybeSingle();

  static Future<void> join(String eventId, String kind) async {
    await sb
        .from('event_participants')
        .insert({'event_id': eventId, 'user_id': uid, 'kind': kind});
  }

  static Future<void> leave(String eventId) async {
    await sb
        .from('event_participants')
        .delete()
        .eq('event_id', eventId)
        .eq('user_id', uid);
  }

  static Future<void> setReminder(String eventId, bool on) async {
    await sb
        .from('event_participants')
        .update({'reminder_enabled': on})
        .eq('event_id', eventId)
        .eq('user_id', uid);
  }

  static Future<int> participantCount(String eventId) async {
    final r =
        await sb.rpc('event_participant_count', params: {'p_event': eventId});
    return (r as num).toInt();
  }

  static Future<List<JMap>> fetchParticipants(String eventId) async {
    final rows = await sb
        .from('participants_view')
        .select()
        .eq('event_id', eventId)
        .order('created_at');
    return List<JMap>.from(rows);
  }

  // ---------- Komentar & laporan ----------
  static Future<List<JMap>> fetchComments(String eventId) async {
    final rows = await sb
        .from('comments_view')
        .select()
        .eq('event_id', eventId)
        .order('created_at', ascending: false);
    return List<JMap>.from(rows);
  }

  static Future<void> addComment(String eventId, String body) async {
    await sb
        .from('comments')
        .insert({'event_id': eventId, 'user_id': uid, 'body': body});
  }

  static Future<void> deleteComment(String id) async {
    await sb.from('comments').update({'deleted_at': _now}).eq('id', id);
  }

  static Future<void> report(
      {String? eventId, String? commentId, required String reason}) async {
    await sb.from('reports').insert({
      'reporter_id': uid,
      if (eventId != null) 'event_id': eventId,
      if (commentId != null) 'comment_id': commentId,
      'reason': reason,
    });
  }

  // ---------- Notifikasi ----------
  static Future<List<AppNotif>> fetchNotifs() async {
    final rows = await sb
        .from('notifications')
        .select()
        .eq('user_id', uid)
        .order('created_at', ascending: false)
        .limit(50);
    return rows.map<AppNotif>((m) => AppNotif.fromMap(m)).toList();
  }

  static Future<int> unreadCount() async => (await sb
          .from('notifications')
          .select('id')
          .eq('user_id', uid)
          .filter('read_at', 'is', null))
      .length;

  static Future<void> markRead(String id) async {
    await sb.rpc('mark_notification_read', params: {'p_id': id});
  }

  // ---------- Pengajuan organisasi ----------
  static Future<void> submitOrgRequest(
      {required String orgName,
      required String faculty,
      required String leader,
      required String phone}) async {
    await sb.from('organization_requests').insert({
      'requester_id': uid,
      'org_name': orgName,
      'faculty': faculty,
      'leader_name': leader,
      'contact_phone': phone,
    });
  }

  static Future<List<OrgRequest>> myRequests() async {
    final rows = await sb
        .from('organization_requests')
        .select()
        .eq('requester_id', uid)
        .order('created_at', ascending: false);
    return rows.map<OrgRequest>((m) => OrgRequest.fromMap(m)).toList();
  }

  static Future<List<OrgRequest>> allRequests() async {
    final rows = await sb
        .from('organization_requests')
        .select('*, profiles!requester_id(email, full_name)')
        .order('created_at', ascending: false);
    return rows.map<OrgRequest>((m) => OrgRequest.fromMap(m)).toList();
  }

  static Future<void> approveRequest(
      String id, String email, String? password) async {
    await sb.functions.invoke('approve-organization', body: {
      'request_id': id,
      'email': email,
      if (password != null && password.isNotEmpty) 'password': password
    });
  }

  static Future<void> rejectRequest(String id, String? reason) async {
    await sb.rpc('reject_org_request',
        params: {'p_request': id, 'p_reason': reason});
  }

  // ---------- Organisasi ----------
  static Future<Org?> myOrg() async {
    final r = await sb
        .from('organizations')
        .select()
        .eq('owner_id', uid)
        .maybeSingle();
    return r == null ? null : Org.fromMap(r);
  }

  static Future<void> createOrg(JMap data) async {
    await sb.from('organizations').insert(data);
  }

  static Future<void> updateOrg(String id, JMap data) async {
    await sb.from('organizations').update(data).eq('id', id);
  }

  static Future<void> deleteOrg(String id) async {
    final deleted =
        await sb.from('organizations').delete().eq('id', id).select('id');
    if ((deleted as List).isEmpty) {
      throw Exception(
        'Gagal menghapus organisasi (izin RLS DELETE belum aktif). '
        'Jalankan supabase/org_crud_policies.sql di Supabase SQL Editor.',
      );
    }
  }

  static Future<List<Org>> allOrgs() async {
    final rows = await sb
        .from('organizations')
        .select('*, profiles!owner_id(email)')
        .order('name');
    return rows.map<Org>((m) => Org.fromMap(m)).toList();
  }

  static Future<void> setOrgActive(String id, bool v) =>
      updateOrg(id, {'is_active': v});

  // ---------- Event (penyelenggara) ----------
  static Future<List<EventItem>> myEvents(String orgId) async {
    final rows = await sb
        .from('events_view')
        .select()
        .eq('organization_id', orgId)
        .filter('deleted_at', 'is', null)
        .order('created_at', ascending: false);
    return _events(rows);
  }

  static Future<String> saveEvent(JMap data, {String? id}) async {
    if (id == null) {
      final r = await sb.from('events').insert(data).select('id').single();
      return r['id'] as String;
    }
    await sb.from('events').update(data).eq('id', id);
    return id;
  }

  static Future<void> saveDonation(JMap d) async {
    await sb.from('donation_details').upsert(d);
  }

  static Future<void> deleteDonation(String eventId) async {
    await sb.from('donation_details').delete().eq('event_id', eventId);
  }

  static Future<void> setEventApproval(String id, String approval) async {
    await sb.from('events').update({'approval': approval}).eq('id', id);
  }

  static Future<void> softDeleteEvent(String id) async {
    await sb.from('events').update({'deleted_at': _now}).eq('id', id);
  }

  // ---------- Super admin ----------
  static Future<void> reviewEvent(String id, bool approve,
      {String? reason}) async {
    await sb.rpc('review_event',
        params: {'p_event': id, 'p_approve': approve, 'p_reason': reason});
  }

  static Future<List<EventItem>> pendingEvents() async {
    final rows = await sb
        .from('events_view')
        .select()
        .eq('approval', 'pending')
        .filter('deleted_at', 'is', null)
        .order('created_at');
    return _events(rows);
  }

  static Future<List<JMap>> openReports() async {
    final rows = await sb
        .from('reports')
        .select('*, events(id,title), comments(id,body)')
        .eq('status', 'open')
        .order('created_at');
    return List<JMap>.from(rows);
  }

  static Future<void> resolveReport(String id) async {
    await sb.from('reports').update({'status': 'resolved'}).eq('id', id);
  }

  static Future<({int pendingApprovals, int openReports})>
      superAdminBadgeCounts() async {
    final results = await Future.wait([
      sb
          .from('events_view')
          .select('id')
          .eq('approval', 'pending')
          .filter('deleted_at', 'is', null),
      sb.from('organization_requests').select('id').eq('status', 'pending'),
      sb.from('reports').select('id').eq('status', 'open'),
    ]);
    final pendingEvents = (results[0] as List).length;
    final pendingOrgs = (results[1] as List).length;
    final openReports = (results[2] as List).length;
    return (
      pendingApprovals: pendingEvents + pendingOrgs,
      openReports: openReports
    );
  }

  static Future<Map<String, dynamic>> fetchStats() async {
    final ev = await sb
        .from('events_view')
        .select('approval,event_type,start_at,end_at,deleted_at');
    final users = await sb.from('profiles').select('id').eq('role', 'user');
    final orgs =
        await sb.from('organizations').select('id').eq('is_active', true);
    final reqs = await sb
        .from('organization_requests')
        .select('id')
        .eq('status', 'pending');
    final reports = await sb.from('reports').select('id').eq('status', 'open');
    final now = DateTime.now();
    int ongoing = 0, upcoming = 0, finished = 0, pending = 0;
    final byType = <String, int>{'info': 0, 'donation': 0, 'registration': 0};
    final byMonth = <String, int>{};
    for (var i = 5; i >= 0; i--) {
      final d = DateTime(now.year, now.month - i, 1);
      byMonth['${d.year}-${d.month.toString().padLeft(2, '0')}'] = 0;
    }
    for (final m in ev) {
      if (m['deleted_at'] != null) continue;
      if (m['approval'] == 'pending') pending++;
      if (m['approval'] != 'approved') continue;
      final s = DateTime.parse(m['start_at']), e = DateTime.parse(m['end_at']);
      if (now.isBefore(s)) {
        upcoming++;
      } else if (!now.isAfter(e)) {
        ongoing++;
      } else {
        finished++;
      }
      byType[m['event_type']] = (byType[m['event_type']] ?? 0) + 1;
      final w = toWib(s);
      final k = '${w.year}-${w.month.toString().padLeft(2, '0')}';
      if (byMonth.containsKey(k)) byMonth[k] = byMonth[k]! + 1;
    }
    return {
      'ongoing': ongoing,
      'upcoming': upcoming,
      'finished': finished,
      'pending_events': pending,
      'pending_orgs': reqs.length,
      'open_reports': reports.length,
      'orgs': orgs.length,
      'users': users.length,
      'by_type': byType,
      'by_month': byMonth,
    };
  }

  // ---------- Akun & upload ----------
  static Future<void> updateAccount(
      {String? userId, String? email, String? password}) async {
    await sb.functions.invoke('update-account', body: {
      if (userId != null) 'user_id': userId,
      if (email != null) 'email': email,
      if (password != null) 'password': password,
    });
    if (userId == null) await sb.auth.refreshSession();
  }

  static Future<void> updateMyProfile({String? name, String? phone}) async {
    await sb
        .from('profiles')
        .update({'full_name': name, 'phone': phone}).eq('id', uid);
  }

  /// Upload gambar ke bucket (banners | qris | logos) di folder milik user. Maks 3 MB.
  static Future<String> uploadImage(String bucket, XFile f) async {
    final bytes = await f.readAsBytes();
    if (bytes.length > 3 * 1024 * 1024)
      throw Exception('Ukuran gambar maksimal 3 MB');
    final isPng = f.name.toLowerCase().endsWith('.png');
    final path =
        '$uid/${DateTime.now().millisecondsSinceEpoch}.${isPng ? 'png' : 'jpg'}';
    await sb.storage.from(bucket).uploadBinary(path, bytes,
        fileOptions:
            FileOptions(contentType: isPng ? 'image/png' : 'image/jpeg'));
    return sb.storage.from(bucket).getPublicUrl(path);
  }
}
