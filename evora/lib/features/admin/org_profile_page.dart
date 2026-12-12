import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/utils.dart';
import '../../data/api.dart';
import '../../data/auth_repository.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../auth/account_page.dart';
import '../super_admin/super_admin_ui.dart';

class OrgProfilePage extends StatefulWidget {
  final Profile me;
  final ValueChanged<String?>? onLogoUpdated;
  const OrgProfilePage({super.key, required this.me, this.onLogoUpdated});

  @override
  State<OrgProfilePage> createState() => _OrgProfilePageState();
}

class _OrgProfilePageState extends State<OrgProfilePage> {
  late Future<Org?> _f = Api.myOrg();

  Future<void> _reload() async {
    final next = Api.myOrg();
    setState(() {
      _f = next;
    });
    await next;
  }

  @override
  Widget build(BuildContext context) => AsyncView<Org?>(
        future: _f,
        onRetry: _reload,
        builder: (c, org) => org == null
            ? RefreshIndicator(
                color: SaColors.navyAnchor,
                onRefresh: _reload,
                child: ListView(
                  physics: saScrollPhysics,
                  children: const [
                    SizedBox(height: 100),
                    EmptyState(icon: Icons.link_off_rounded, text: 'Akun belum terhubung ke organisasi'),
                  ],
                ),
              )
            : _OrgForm(
                org: org,
                me: widget.me,
                onRefresh: _reload,
                onLogoUpdated: widget.onLogoUpdated,
              ),
      );
}

class _OrgForm extends ConsumerStatefulWidget {
  final Org org;
  final Profile me;
  final Future<void> Function() onRefresh;
  final ValueChanged<String?>? onLogoUpdated;
  const _OrgForm({required this.org, required this.me, required this.onRefresh, this.onLogoUpdated});

  @override
  ConsumerState<_OrgForm> createState() => _OrgFormState();
}

class _OrgFormState extends ConsumerState<_OrgForm> {
  late final _name = TextEditingController(text: widget.org.name);
  late final _faculty = TextEditingController(text: widget.org.faculty);
  late final _leader = TextEditingController(text: widget.org.leaderName);
  late final _phone = TextEditingController(text: widget.org.contactPhone);
  late final _desc = TextEditingController(text: widget.org.description);
  late String? _logo = widget.org.logoUrl;
  bool _saving = false;
  bool _uploadingLogo = false;

  @override
  void didUpdateWidget(covariant _OrgForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.org != widget.org) {
      _name.text = widget.org.name;
      _faculty.text = widget.org.faculty;
      _leader.text = widget.org.leaderName;
      _phone.text = widget.org.contactPhone;
      _desc.text = widget.org.description ?? '';
      _logo = widget.org.logoUrl;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _faculty.dispose();
    _leader.dispose();
    _phone.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _pickLogo() async {
    if (_uploadingLogo) return;
    final f = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 600, imageQuality: 80);
    if (f == null) return;
    setState(() => _uploadingLogo = true);
    try {
      final url = await Api.uploadImage('logos', f);
      await Api.updateOrg(widget.org.id, {'logo_url': url});
      if (!mounted) return;
      setState(() => _logo = url);
      widget.onLogoUpdated?.call(url);
      toast(context, 'Logo organisasi berhasil disimpan');
      await widget.onRefresh();
    } catch (e) {
      if (mounted) toast(context, errMsg(e));
    } finally {
      if (mounted) setState(() => _uploadingLogo = false);
    }
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty || _leader.text.trim().isEmpty || _phone.text.trim().isEmpty) {
      return toast(context, 'Nama, ketua, dan nomor kontak wajib diisi');
    }
    setState(() => _saving = true);
    try {
      await Api.updateOrg(widget.org.id, {
        'name': _name.text.trim(),
        'faculty': _faculty.text.trim(),
        'leader_name': _leader.text.trim(),
        'contact_phone': _phone.text.trim(),
        'description': nz(_desc.text),
        'logo_url': _logo,
      });
      if (mounted) toast(context, 'Profil organisasi disimpan');
      await widget.onRefresh();
    } catch (e) {
      if (mounted) toast(context, errMsg(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _tf(TextEditingController c, String l, IconData icon, {int lines = 1, TextInputType? t}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          maxLines: lines,
          keyboardType: t,
          decoration: InputDecoration(
            labelText: l,
            prefixIcon: lines == 1 ? Icon(icon, size: 19, color: SaColors.muted) : null,
            filled: true,
            fillColor: SaColors.canvas,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: SaColors.navyAnchor, width: 1.5),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final initial = (_name.text.trim().isNotEmpty ? _name.text.trim()[0] : 'O').toUpperCase();
    return RefreshIndicator(
      color: SaColors.navyAnchor,
      onRefresh: widget.onRefresh,
      child: EvoraContainer(
        maxWidth: 680,
        child: ListView(
          physics: saScrollPhysics,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 108),
          children: [
            SaBentoCard(
              radius: 24,
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: _pickLogo,
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        CircleAvatar(
                          radius: 34,
                          backgroundColor: SaColors.softBlue,
                          backgroundImage: _logo == null ? null : NetworkImage(_logo!),
                          child: _uploadingLogo
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(strokeWidth: 2.4, color: SaColors.navyAnchor),
                                )
                              : (_logo == null
                                  ? Text(
                                      initial,
                                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: SaColors.navyAnchor),
                                    )
                                  : null),
                        ),
                        Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: SaColors.navyAnchor,
                            shape: BoxShape.circle,
                            border: Border.all(color: SaColors.surface, width: 2),
                          ),
                          child: const Icon(Icons.photo_camera_outlined, size: 13, color: SaColors.surface),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.org.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: SaColors.ink),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.org.faculty,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12.5, color: SaColors.muted),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            saStatusPill(
                              widget.org.isActive ? 'Aktif' : 'Nonaktif',
                              widget.org.isActive ? SaColors.emerald : SaColors.muted,
                              widget.org.isActive ? SaColors.emeraldBg : SaColors.canvas,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                _uploadingLogo ? 'Mengunggah logo...' : 'Ketuk logo untuk ganti',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11, color: SaColors.muted),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SaBentoCard(
              radius: 24,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Informasi Organisasi',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: SaColors.ink, letterSpacing: -0.2),
                  ),
                  const SizedBox(height: 16),
                  _tf(_name, 'Nama organisasi', Icons.groups_outlined),
                  _tf(_faculty, 'Fakultas', Icons.account_balance_outlined),
                  _tf(_leader, 'Ketua organisasi', Icons.person_outline_rounded),
                  _tf(_phone, 'Nomor kontak', Icons.phone_outlined, t: TextInputType.phone),
                  _tf(_desc, 'Deskripsi organisasi', Icons.notes_rounded, lines: 3),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 50,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: SaColors.navyAnchor,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                      onPressed: _saving ? null : _save,
                      icon: _saving
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: SaColors.surface),
                            )
                          : const Icon(Icons.save_outlined, size: 18),
                      label: Text(
                        _saving ? 'Menyimpan...' : 'Simpan Perubahan',
                        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SaBentoCard(
              radius: 22,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => AccountPage(me: widget.me, avatarUrl: _logo)),
              ),
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: SaColors.softBlue,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(Icons.key_rounded, color: SaColors.navyAnchor, size: 21),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Ganti Password Login',
                          style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: SaColors.ink),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.me.email,
                          style: const TextStyle(fontSize: 12.5, color: SaColors.muted),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: SaColors.muted),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: SaColors.crimson,
                  side: BorderSide(color: SaColors.crimson.withValues(alpha: .35)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                ),
                onPressed: () => ref.read(authRepoProvider).signOut(),
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: const Text('Keluar dari Akun', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
