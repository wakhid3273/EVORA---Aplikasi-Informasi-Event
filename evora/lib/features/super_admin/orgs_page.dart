import 'package:flutter/material.dart';
import '../../core/utils.dart';
import '../../data/api.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import 'super_admin_ui.dart';

class OrgsPage extends StatefulWidget {
  const OrgsPage({super.key});

  @override
  State<OrgsPage> createState() => _OrgsPageState();
}

class _OrgsPageState extends State<OrgsPage> {
  late Future<List<Org>> _f = Api.allOrgs();
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _filter = 'all';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _reload() => setState(() {
        _f = Api.allOrgs();
      });

  Future<void> _guard(Future<void> Function() job, String ok) async {
    try {
      await job();
      if (mounted) toast(context, ok);
      _reload();
    } catch (e) {
      if (!mounted) return;
      final msg = errMsg(e);
      if (msg.contains('foreign key') || msg.contains('23503')) {
        toast(context,
            'Organisasi masih memiliki event terkait. Nonaktifkan saja jika ingin menyembunyikan.');
      } else if (msg.contains('row-level security') || msg.contains('42501')) {
        toast(context,
            'Akses ditolak RLS. Jalankan supabase/org_crud_policies.sql di Supabase SQL Editor.');
      } else {
        toast(context, msg);
      }
    }
  }

  Future<void> _openForm({Org? existing}) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => _OrgFormPage(existing: existing)),
    );
    if (saved == true) _reload();
  }

  Future<void> _delete(Org o) async {
    final ok = await confirm(
      context,
      'Hapus ${o.name}?',
      'Data organisasi akan dihapus permanen. Jika organisasi sudah pernah membuat event, sebaiknya nonaktifkan saja.',
    );
    if (!ok || !mounted) return;
    await _guard(() => Api.deleteOrg(o.id), 'Organisasi dihapus');
  }

  Future<void> _reset(Org o) async {
    final p = await askText(
      context,
      'Reset password ${o.name}',
      'Password baru (min. 8 karakter)',
      okText: 'Reset',
      obscure: true,
    );
    if (p == null || !mounted) return;
    if (p.length < 8) return toast(context, 'Minimal 8 karakter');
    _guard(
      () => Api.updateAccount(userId: o.ownerId, password: p),
      'Password direset. Penyelenggara wajib menggantinya saat login.',
    );
  }

  Widget _summaryStrip(int total, int active, int inactive) => SaBentoCard(
        radius: 20,
        padding: EdgeInsets.zero,
        child: IntrinsicHeight(
          child: Row(
            children: [
              _stripCell('Total', total, SaColors.ink),
              const VerticalDivider(
                  width: 1, indent: 12, endIndent: 12, color: SaColors.border),
              _stripCell('Aktif', active, SaColors.emerald),
              const VerticalDivider(
                  width: 1, indent: 12, endIndent: 12, color: SaColors.border),
              _stripCell('Nonaktif', inactive, SaColors.muted),
            ],
          ),
        ),
      );

  Widget _stripCell(String label, int value, Color color) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: SaColors.muted),
              ),
              const SizedBox(height: 2),
              Text(
                '$value',
                style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: color,
                    letterSpacing: -0.5),
              ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        color: SaColors.navyAnchor,
        onRefresh: () async {
          _reload();
          await _f;
        },
        child: EvoraContainer(
          maxWidth: 880,
          child: AsyncView<List<Org>>(
            future: _f,
            onRetry: _reload,
            builder: (c, list) {
              final activeCount = list.where((o) => o.isActive).length;
              final inactiveCount = list.length - activeCount;

              final filtered = list.where((o) {
                if (_filter == 'active' && !o.isActive) return false;
                if (_filter == 'inactive' && o.isActive) return false;
                if (_query.isEmpty) return true;
                return o.name.toLowerCase().contains(_query) ||
                    o.faculty.toLowerCase().contains(_query) ||
                    o.leaderName.toLowerCase().contains(_query) ||
                    (o.ownerEmail ?? '').toLowerCase().contains(_query);
              }).toList();

              return ListView(
                physics: saScrollPhysics,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 108),
                children: [
                  Row(
                    children: [
                      Expanded(
                          child: _summaryStrip(
                              list.length, activeCount, inactiveCount)),
                      const SizedBox(width: 10),
                      SizedBox(
                        height: 68,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: SaColors.navyAnchor,
                            foregroundColor: SaColors.surface,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20)),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                          ),
                          onPressed: () => _openForm(),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_rounded, size: 22),
                              SizedBox(height: 2),
                              Text('Tambah',
                                  style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SaSearchField(
                    controller: _searchCtrl,
                    hint:
                        'Cari nama organisasi, fakultas, ketua, atau email...',
                    onChanged: (v) =>
                        setState(() => _query = v.trim().toLowerCase()),
                  ),
                  const SizedBox(height: 12),
                  SaFilterChips(
                    selected: _filter,
                    onSelected: (v) => setState(() => _filter = v),
                    items: [
                      (value: 'all', label: 'Semua', count: list.length),
                      (value: 'active', label: 'Aktif', count: activeCount),
                      (
                        value: 'inactive',
                        label: 'Nonaktif',
                        count: inactiveCount
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (filtered.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 64),
                      child: EmptyState(
                        icon: Icons.groups_outlined,
                        text: list.isEmpty
                            ? 'Belum ada organisasi terdaftar'
                            : 'Organisasi tidak ditemukan',
                      ),
                    )
                  else
                    for (final o in filtered) _buildOrgCard(o),
                ],
              );
            },
          ),
        ),
      );

  Widget _buildOrgCard(Org o) {
    final initial =
        (o.name.trim().isNotEmpty ? o.name.trim()[0] : 'O').toUpperCase();
    return SaBentoCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Stack(
                children: [
                  CircleAvatar(
                    radius: 23,
                    backgroundColor: SaColors.softBlue,
                    backgroundImage:
                        o.logoUrl == null ? null : NetworkImage(o.logoUrl!),
                    child: o.logoUrl == null
                        ? Text(
                            initial,
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                              color: SaColors.navyAnchor,
                            ),
                          )
                        : null,
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: o.isActive ? SaColors.emerald : SaColors.muted,
                        shape: BoxShape.circle,
                        border: Border.all(color: SaColors.surface, width: 2),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      o.name,
                      style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: SaColors.ink),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      o.faculty,
                      style: const TextStyle(
                          fontSize: 12.5,
                          color: SaColors.muted,
                          fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              saStatusPill(
                o.isActive ? 'Aktif' : 'Nonaktif',
                o.isActive ? SaColors.emerald : SaColors.muted,
                o.isActive ? SaColors.emeraldBg : SaColors.canvas,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: SaColors.canvas,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (o.ownerEmail != null) ...[
                  Row(
                    children: [
                      const Icon(Icons.alternate_email_rounded,
                          size: 15, color: SaColors.navyAnchor),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          o.ownerEmail!,
                          style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: SaColors.navyAnchor),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                ],
                Row(
                  children: [
                    const Icon(Icons.person_outline_rounded,
                        size: 15, color: SaColors.muted),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'Ketua: ${o.leaderName} (${o.contactPhone})',
                        style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: SaColors.ink),
                      ),
                    ),
                  ],
                ),
                if (o.description != null &&
                    o.description!.trim().isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    o.description!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: SaColors.muted),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _miniAction(
                      icon: Icons.edit_outlined,
                      label: 'Edit',
                      color: SaColors.navyAnchor,
                      onTap: () => _openForm(existing: o),
                    ),
                    _miniAction(
                      icon: Icons.chat_outlined,
                      label: 'WA',
                      color: SaColors.teal,
                      onTap: () => openWhatsapp(
                        o.contactPhone,
                        text:
                            'Halo pengurus ${o.name}, kami dari tim Super Admin Evora.',
                      ),
                    ),
                    if (o.ownerId != null)
                      _miniAction(
                        icon: Icons.lock_reset_rounded,
                        label: 'Reset',
                        color: SaColors.muted,
                        onTap: () => _reset(o),
                      ),
                    _miniAction(
                      icon: Icons.delete_outline_rounded,
                      label: 'Hapus',
                      color: SaColors.crimson,
                      onTap: () => _delete(o),
                    ),
                  ],
                ),
              ),
              Switch(
                value: o.isActive,
                activeThumbColor: SaColors.surface,
                activeTrackColor: SaColors.navyAnchor,
                onChanged: (v) => _guard(() => Api.setOrgActive(o.id, v),
                    v ? 'Diaktifkan' : 'Dinonaktifkan'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniAction({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) =>
      Material(
        color: color.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15, color: color),
                const SizedBox(width: 5),
                Text(label,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: color)),
              ],
            ),
          ),
        ),
      );
}

class _OrgFormPage extends StatefulWidget {
  final Org? existing;
  const _OrgFormPage({this.existing});

  @override
  State<_OrgFormPage> createState() => _OrgFormPageState();
}

class _OrgFormPageState extends State<_OrgFormPage> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _faculty = TextEditingController(text: widget.existing?.faculty);
  late final _leader = TextEditingController(text: widget.existing?.leaderName);
  late final _phone = TextEditingController(text: widget.existing?.contactPhone);
  late final _email = TextEditingController(text: widget.existing?.ownerEmail);
  late final _desc = TextEditingController(text: widget.existing?.description);
  late bool _active = widget.existing?.isActive ?? true;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _faculty.dispose();
    _leader.dispose();
    _phone.dispose();
    _email.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final data = <String, dynamic>{
        'name': _name.text.trim(),
        'faculty': _faculty.text.trim(),
        'leader_name': _leader.text.trim(),
        'contact_phone': _phone.text.trim(),
        'description': nz(_desc.text),
        'is_active': _active,
      };
      if (widget.existing == null) {
        await Api.createOrg(data);
        if (mounted) toast(context, 'Organisasi berhasil ditambahkan');
      } else {
        await Api.updateOrg(widget.existing!.id, data);
        final newEmail = _email.text.trim();
        final oldEmail = (widget.existing!.ownerEmail ?? '').trim();
        if (widget.existing!.ownerId != null && newEmail.isNotEmpty && newEmail != oldEmail) {
          await Api.updateAccount(userId: widget.existing!.ownerId, email: newEmail);
        }
        if (mounted) toast(context, 'Data organisasi diperbarui');
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      final msg = errMsg(e);
      if (msg.contains('row-level security') || msg.contains('42501')) {
        toast(context, 'Akses ditolak RLS. Jalankan supabase/org_crud_policies.sql di Supabase SQL Editor.');
      } else {
        toast(context, msg);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _deco(String label, IconData? icon) => InputDecoration(
        labelText: label,
        prefixIcon: icon == null ? null : Icon(icon, size: 19, color: SaColors.muted),
        filled: true,
        fillColor: SaColors.canvas,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: SaColors.navyAnchor, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: SaColors.crimson, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: SaColors.crimson, width: 1.5),
        ),
      );

  Widget _field(TextEditingController c, String label, IconData icon, {int lines = 1, bool required = true, TextInputType? type}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: c,
          maxLines: lines,
          keyboardType: type,
          decoration: _deco(label, lines == 1 ? icon : null),
          validator: required ? (v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null : null,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return Scaffold(
      backgroundColor: SaColors.canvas,
      resizeToAvoidBottomInset: true,
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
              child: Row(
                children: [
                  Container(
                    decoration: const BoxDecoration(
                      color: SaColors.surface,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(color: Color(0x14161E2E), blurRadius: 10, offset: Offset(0, 3)),
                      ],
                    ),
                    child: IconButton(
                      tooltip: 'Kembali',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19, color: SaColors.ink),
                      onPressed: () => Navigator.pop(context, false),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      isEdit ? 'Edit Organisasi' : 'Tambah Organisasi',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: SaColors.ink,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: EvoraContainer(
              maxWidth: 680,
              child: Form(
                key: _form,
                child: ListView(
                  physics: saScrollPhysics,
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                  children: [
                    SaBentoCard(
                      radius: 24,
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _field(_name, 'Nama organisasi', Icons.groups_outlined),
                          _field(_faculty, 'Fakultas / Universitas', Icons.account_balance_outlined),
                          _field(_leader, 'Nama ketua', Icons.person_outline_rounded),
                          _field(_phone, 'Nomor kontak (WA)', Icons.phone_outlined, type: TextInputType.phone),
                          if (isEdit && widget.existing?.ownerId != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: TextFormField(
                                controller: _email,
                                keyboardType: TextInputType.emailAddress,
                                decoration: _deco('Email akun login organisasi', Icons.alternate_email_rounded),
                                validator: (v) {
                                  final s = v?.trim() ?? '';
                                  if (s.isEmpty) return 'Wajib diisi';
                                  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s)) return 'Format email tidak valid';
                                  return null;
                                },
                              ),
                            ),
                          _field(_desc, 'Deskripsi (opsional)', Icons.notes_rounded, lines: 3, required: false),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                            decoration: BoxDecoration(
                              color: SaColors.canvas,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Status aktif', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: SaColors.ink)),
                              value: _active,
                              activeThumbColor: SaColors.surface,
                              activeTrackColor: SaColors.navyAnchor,
                              onChanged: (v) => setState(() => _active = v),
                            ),
                          ),
                          const SizedBox(height: 18),
                          SizedBox(
                            height: 50,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: SaColors.navyAnchor,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                              ),
                              onPressed: _saving ? null : _submit,
                              child: _saving
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: SaColors.surface),
                                    )
                                  : Text(
                                      isEdit ? 'Simpan Perubahan' : 'Tambahkan Organisasi',
                                      style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
