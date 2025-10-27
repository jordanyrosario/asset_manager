import 'package:flutter/material.dart';

import '../../services/asset_service.dart';
import '../../services/sync/sync_service.dart';
import '../pages/check_in_page.dart';
import '../pages/check_out_page.dart';
import '../pages/decommission_page.dart';
import '../pages/inventory_page.dart';
import '../pages/repair_page.dart';
import '../pages/scan_page.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.assetService,
    required this.syncService,
    this.syncWarning,
  });

  final AssetService assetService;
  final SyncService? syncService;
  final String? syncWarning;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Telephone Asset Manager'),
      ),
      body: GridView.count(
        padding: const EdgeInsets.all(24),
        crossAxisCount: MediaQuery.of(context).size.width > 600 ? 3 : 2,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        children: [
          if (syncWarning != null)
            _WarningCard(message: syncWarning!),
          _HomeActionCard(
            icon: Icons.qr_code_scanner,
            title: 'Scan Asset',
            description: 'Scan a barcode to view the current state of a telephone.',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ScanPage(assetService: assetService),
              ),
            ),
          ),
          _HomeActionCard(
            icon: Icons.assignment_return,
            title: 'Check-In',
            description:
                'Check in telephones as new, broken, decommissioned or repaired.',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => CheckInPage(assetService: assetService),
              ),
            ),
          ),
          _HomeActionCard(
            icon: Icons.assignment_returned,
            title: 'Check-Out',
            description: 'Deploy a telephone to a location after scanning the barcode.',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => CheckOutPage(assetService: assetService),
              ),
            ),
          ),
          _HomeActionCard(
            icon: Icons.delete_forever,
            title: 'Decommission',
            description:
                'Decommission multiple telephones, mark them broken and attach photos.',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => DecommissionPage(assetService: assetService),
              ),
            ),
          ),
          _HomeActionCard(
            icon: Icons.build,
            title: 'Repair',
            description: 'Mark telephones as broken and generate repair reports.',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => RepairPage(assetService: assetService),
              ),
            ),
          ),
          _HomeActionCard(
            icon: Icons.inventory,
            title: 'Inventory',
            description:
                'View and update inventory states, generate reports by state and scan assets.',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => InventoryPage(
                  assetService: assetService,
                  syncService: syncService,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeActionCard extends StatelessWidget {
  const _HomeActionCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 48, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 12),
              Text(
                title,
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                description,
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WarningCard extends StatelessWidget {
  const _WarningCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.warning_amber,
                size: 48, color: Theme.of(context).colorScheme.onErrorContainer),
            const SizedBox(height: 12),
            Text(
              'Cloud Sync Notice',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(color: Theme.of(context).colorScheme.onErrorContainer),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: Theme.of(context).colorScheme.onErrorContainer),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
