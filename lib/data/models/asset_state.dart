enum AssetState {
  inventory('Inventory'),
  deployed('Deployed'),
  broken('Broken'),
  repaired('Repaired'),
  decommissioned('Decommissioned'),
  repairPending('Repair Pending');

  const AssetState(this.label);

  final String label;

  static AssetState fromDatabase(String value) {
    return AssetState.values.firstWhere(
      (state) => state.name == value,
      orElse: () => AssetState.inventory,
    );
  }
}
