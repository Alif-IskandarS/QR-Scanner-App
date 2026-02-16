import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/models/ticket.dart';
import 'add_ticket_dialog.dart';
import '../../features/scanner/scanner_page.dart';
import '../../features/profile/profile_page.dart';
import 'ticket_details_page.dart';
import 'tickets_provider.dart';
import 'package:intl/intl.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedFilter = 0; // 0 = All, 1 = Unredeemed, 2 = Redeemed
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TicketProvider>().fetchTickets();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onFilterChanged(int index) => setState(() => _selectedFilter = index);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
              child: Icon(
                Icons.confirmation_number_outlined,
                color: theme.colorScheme.primary,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Hello,', style: theme.textTheme.bodySmall),
                Text('Your Tickets', style: theme.textTheme.titleMedium),
              ],
            ),
            const Spacer(),
            IconButton(
              icon: const Icon(Icons.person_outline),
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const ProfilePage())),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Search tickets by name or id',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _query.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _query = '');
                                },
                              )
                            : null,
                      ),
                      onChanged: (q) => setState(() => _query = q.trim()),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ScannerPage()),
                    ),
                    icon: const Icon(Icons.qr_code),
                    label: const Text('Scan'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // filter chips
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: List.generate(
                  3,
                  (i) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(
                        i == 0
                            ? 'All'
                            : i == 1
                            ? 'Unredeemed'
                            : 'Redeemed',
                      ),
                      selected: _selectedFilter == i,
                      onSelected: (_) => _onFilterChanged(i),
                      selectedColor: theme.colorScheme.primary,
                      backgroundColor: theme.cardTheme.color,
                      labelStyle: TextStyle(
                        color: _selectedFilter == i
                            ? Colors.white
                            : theme.textTheme.bodyLarge?.color,
                        fontWeight: FontWeight.w600,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // ticket list
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Consumer<TicketProvider>(
                  builder: (context, provider, child) {
                    if (provider.isLoading && provider.tickets.isEmpty) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final List<Ticket> base = _selectedFilter == 0
                        ? provider.tickets
                        : _selectedFilter == 1
                        ? provider.unredeemedTickets
                        : provider.redeemedTickets;

                    final List<Ticket> tickets = _query.isEmpty
                        ? base
                        : base
                              .where(
                                (t) =>
                                    t.name.toLowerCase().contains(
                                      _query.toLowerCase(),
                                    ) ||
                                    t.id.toLowerCase().contains(
                                      _query.toLowerCase(),
                                    ),
                              )
                              .toList();

                    if (tickets.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.inbox_outlined,
                              size: 56,
                              color: theme.colorScheme.primary.withOpacity(
                                0.12,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'No tickets found',
                              style: theme.textTheme.bodyLarge,
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: () => showDialog(
                                context: context,
                                builder: (_) => const AddTicketDialog(),
                              ),
                              child: const Text('Add a ticket'),
                            ),
                          ],
                        ),
                      );
                    }

                    return RefreshIndicator(
                      onRefresh: () => provider.fetchTickets(),
                      child: ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        itemCount: tickets.length,
                        padding: const EdgeInsets.only(top: 8, bottom: 24),
                        itemBuilder: (context, index) {
                          final ticket = tickets[index];
                          return _MinimalTicketCard(ticket: ticket);
                        },
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),

      // primary FAB now opens the Add Ticket dialog
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showDialog(
          context: context,
          builder: (_) => const AddTicketDialog(),
        ),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: Colors.white,
        label: const Text('Add Ticket'),
        icon: const Icon(Icons.add),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }
}

class _MinimalTicketCard extends StatelessWidget {
  final Ticket ticket;
  const _MinimalTicketCard({super.key, required this.ticket});

  Color _statusColor(String status, BuildContext context) {
    if (status.toUpperCase() == 'REDEEMED') return Colors.green;
    return Theme.of(context).colorScheme.primary;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Material(
        color: theme.cardTheme.color,
        elevation: 4,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => TicketDetailsPage(ticket: ticket),
            ),
          ),
          child: Container(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // subtle colored stripe
                Container(
                  width: 6,
                  height: 56,
                  decoration: BoxDecoration(
                    color: _statusColor(
                      ticket.status,
                      context,
                    ).withOpacity(0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ticket.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'ID • ${ticket.id}',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Created ${DateFormat.yMMMd().format(ticket.createdAt)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.textTheme.bodySmall?.color?.withOpacity(
                            0.7,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: _statusColor(
                          ticket.status,
                          context,
                        ).withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        ticket.status.toUpperCase(),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: _statusColor(ticket.status, context),
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    IconButton(
                      icon: const Icon(Icons.more_horiz),
                      onPressed: () {},
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
