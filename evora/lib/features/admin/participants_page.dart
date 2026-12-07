import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/api.dart';
import '../../widgets/common.dart';

class ParticipantsPage extends StatelessWidget {
  final String eventId, title;
  const ParticipantsPage({super.key, required this.eventId, required this.title});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('Peserta: $title', overflow: TextOverflow.ellipsis)),
        body: EvoraContainer(
          maxWidth: 820,
          child: AsyncView<List<JMap>>(
            future: Api.fetchParticipants(eventId),
            builder: (c, list) => list.isEmpty
                ? const EmptyState(icon: Icons.people_outline_rounded, text: 'Belum ada peserta')
                : Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        EvoraCard(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          child: Row(children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: EvoraColors.softBlue,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.people_outline_rounded, size: 20, color: EvoraColors.primaryNavy),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Total: ${list.length} orang',
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: EvoraColors.mainText),
                            ),
                          ]),
                        ),
                        const SizedBox(height: 14),
                        Expanded(
                          child: EvoraCard(
                            child: ListView.separated(
                              itemCount: list.length,
                              separatorBuilder: (_, __) => const Divider(),
                              itemBuilder: (c, i) {
                                final p = list[i];
                                return Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                  child: Row(children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      alignment: Alignment.center,
                                      decoration: const BoxDecoration(
                                        color: EvoraColors.softBlue,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Text(
                                        '${i + 1}',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: EvoraColors.primaryNavy,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                        Text(
                                          p['full_name'] ?? p['email'],
                                          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: EvoraColors.mainText),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          p['email'],
                                          style: const TextStyle(fontSize: 13, color: EvoraColors.secondaryText),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          fmtDate(DateTime.parse(p['created_at'])),
                                          style: const TextStyle(fontSize: 11.5, color: EvoraColors.secondaryText),
                                        ),
                                      ]),
                                    ),
                                    const SizedBox(width: 8),
                                    pill(
                                      p['kind'] == 'registered' ? 'Terdaftar' : 'Berminat',
                                      p['kind'] == 'registered' ? EvoraColors.primaryBlue : EvoraColors.primaryNavy,
                                    ),
                                  ]),
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      );
}
