import 'package:flutter/material.dart';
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
  void _reload() => setState(() { _f = Api.allOrgs(); });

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
    if (p == null) return;
    if (p.length < 8) return toast(context, 'Minimal 8 karakter');
    _guard(() => Api.updateAccount(userId: o.ownerId, password: p), 'Password direset. Penyelenggara wajib menggantinya saat login.');
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        onRefresh: () async { _reload(); await _f; },
        child: AsyncView<List<Org>>(
          future: _f,
          onRetry: _reload,
          builder: (c, list) => list.isEmpty
              ? ListView(physics: const AlwaysScrollableScrollPhysics(), children: const [
                  SizedBox(height: 100),
                  EmptyState(icon: Icons.groups_outlined, text: 'Belum ada organisasi'),
                ])
              : ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (c, i) {
                    final o = list[i];
                    return ListTile(
                      leading: CircleAvatar(backgroundImage: o.logoUrl == null ? null : NetworkImage(o.logoUrl!), child: o.logoUrl == null ? const Icon(Icons.groups) : null),
                      title: Text('${o.name} - ${o.faculty}'),
                      subtitle: Text('${o.ownerEmail ?? '-'}\nKetua: ${o.leaderName} (${o.contactPhone})'),
                      isThreeLine: true,
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        if (o.ownerId != null) IconButton(tooltip: 'Reset password', icon: const Icon(Icons.lock_reset), onPressed: () => _reset(o)),
                        Switch(value: o.isActive, onChanged: (v) => _guard(() => Api.setOrgActive(o.id, v), v ? 'Diaktifkan' : 'Dinonaktifkan')),
                      ]),
                    );
                  },
                ),
        ),
      );
}
