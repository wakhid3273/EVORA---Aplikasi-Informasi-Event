import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/api.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';

class OrgsPage extends StatefulWidget {
  const OrgsPage({super.key});
  @override
  State<OrgsPage> createState() => _OrgsPageState();
}

class _OrgsPageState extends State<OrgsPage> {
  late Future<List<Org>> _f = Api.allOrgs();
  void _reload() => setState(() {
        _f = Api.allOrgs();
      });

  Future<void> _guard(Future<void> Function() job, String ok) async {
    try {
      await job();
      if (mounted) toast(context, ok);
      _reload();
    } catch (e) {
      if (mounted) toast(context, errMsg(e));
    }
  }

  Future<void> _reset(Org o) async {
    final p = await askText(context, 'Reset password ${o.name}', 'Password baru (min. 8 karakter)', okText: 'Reset', obscure: true);
    if (p == null || !mounted) return;
    if (p.length < 8) return toast(context, 'Minimal 8 karakter');
    _guard(() => Api.updateAccount(userId: o.ownerId, password: p), 'Password direset. Penyelenggara wajib menggantinya saat login.');
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        color: EvoraColors.primaryBlue,
        onRefresh: () async {
          _reload();
          await _f;
        },
        child: EvoraContainer(
          maxWidth: 880,
          child: AsyncView<List<Org>>(
            future: _f,
            onRetry: _reload,
            builder: (c, list) => list.isEmpty
                ? ListView(physics: const AlwaysScrollableScrollPhysics(), children: const [
                    SizedBox(height: 100),
                    EmptyState(icon: Icons.groups_outlined, text: 'Belum ada organisasi'),
                  ])
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    itemCount: list.length,
                    itemBuilder: (c, i) {
                      final o = list[i];
                      return EvoraCard(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(16),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: EvoraColors.softBlue,
                            backgroundImage: o.logoUrl == null ? null : NetworkImage(o.logoUrl!),
                            child: o.logoUrl == null
                                ? const Icon(Icons.groups_outlined, color: EvoraColors.primaryNavy, size: 22)
                                : null,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Row(children: [
                                Flexible(
                                  child: Text(
                                    '${o.name} - ${o.faculty}',
                                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: EvoraColors.mainText),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                pill(
                                  o.isActive ? 'Aktif' : 'Nonaktif',
                                  o.isActive ? EvoraColors.success : EvoraColors.secondaryText,
                                ),
                              ]),
                              const SizedBox(height: 4),
                              Text(
                                o.ownerEmail ?? '-',
                                style: const TextStyle(fontSize: 13, color: EvoraColors.primaryBlue),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Ketua: ${o.leaderName} (${o.contactPhone})',
                                style: const TextStyle(fontSize: 12.5, color: EvoraColors.secondaryText),
                              ),
                            ]),
                          ),
                          const SizedBox(width: 8),
                          if (o.ownerId != null)
                            IconButton(
                              tooltip: 'Reset password',
                              icon: const Icon(Icons.lock_reset_rounded, color: EvoraColors.primaryNavy),
                              onPressed: () => _reset(o),
                            ),
                          Switch(
                            value: o.isActive,
                            onChanged: (v) => _guard(() => Api.setOrgActive(o.id, v), v ? 'Diaktifkan' : 'Dinonaktifkan'),
                          ),
                        ]),
                      );
                    },
                  ),
          ),
        ),
      );
}
