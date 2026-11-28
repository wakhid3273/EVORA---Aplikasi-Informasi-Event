import 'package:flutter/material.dart';
import '../../core/utils.dart';
import '../../data/api.dart';
import '../../widgets/common.dart';

class ParticipantsPage extends StatelessWidget {
  final String eventId, title;
  const ParticipantsPage({super.key, required this.eventId, required this.title});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('Peserta: $title', overflow: TextOverflow.ellipsis)),
        body: AsyncView<List<JMap>>(
          future: Api.fetchParticipants(eventId),
          builder: (c, list) => list.isEmpty
              ? const EmptyState(icon: Icons.people_outline, text: 'Belum ada peserta')
              : Column(children: [
                  Padding(padding: const EdgeInsets.all(12), child: Text('Total: ${list.length} orang')),
                  Expanded(
                    child: ListView.separated(
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (c, i) {
                        final p = list[i];
                        return ListTile(
                          leading: CircleAvatar(child: Text('${i + 1}')),
                          title: Text(p['full_name'] ?? p['email']),
                          subtitle: Text('${p['email']}\n${fmtDate(DateTime.parse(p['created_at']))}'),
                          isThreeLine: true,
                          trailing: pill(p['kind'] == 'registered' ? 'Terdaftar' : 'Berminat', Colors.indigo),
                        );
                      },
                    ),
                  ),
                ]),
        ),
      );
}
