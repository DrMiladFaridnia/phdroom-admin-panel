/// Route leaf declared by a domain package (path only — host supplies builders).
class ModuleRouteDescriptor {
  const ModuleRouteDescriptor({
    required this.path,
    this.name = '',
  });

  /// Prefixed path, e.g. `/booking/calendar`.
  final String path;
  final String name;

  Map<String, dynamic> toJson() => {
        'path': path,
        if (name.isNotEmpty) 'name': name,
      };
}

/// Domain module announcement (R-ARC-20). Host maps to MiniAppModule.
class ModuleDescriptor {
  const ModuleDescriptor({
    required this.id,
    required this.routes,
    required this.requiredActions,
    required this.titleKey,
  });

  /// Domain id without prefix (e.g. `booking`, `centers`).
  final String id;
  final List<ModuleRouteDescriptor> routes;
  final List<String> requiredActions;
  final String titleKey;

  Map<String, dynamic> toJson() => {
        'id': id,
        'routes': routes.map((r) => r.toJson()).toList(),
        'requiredActions': requiredActions,
        'titleKey': titleKey,
      };
}

/// Maps [ModuleDescriptor] fields onto the Bahar Neko MiniAppModule contract.
///
/// Host facade (proposed under `packages/mini_taban` or a thin `mini_*` shell)
/// should call this when registering domain packages. Domain packages stay
/// unprefixed; only the host package name may use `mini_<id>` (host exception).
class MiniAppModuleMapping {
  const MiniAppModuleMapping(this.descriptor);

  final ModuleDescriptor descriptor;

  /// Suggested Bahar Neko host package id (`mini_<id>`).
  String get hostPackageId => 'mini_${descriptor.id}';

  /// Field map for a facade implementing MiniAppModule (docs/architecture/adr/0003).
  Map<String, dynamic> toMiniAppModuleFields() => {
        'id': descriptor.id,
        'hostPackageId': hostPackageId,
        'titleKey': descriptor.titleKey,
        'requiredActions': List<String>.from(descriptor.requiredActions),
        'routes': descriptor.routes
            .map(
              (r) => <String, dynamic>{
                'path': r.path.startsWith('/') ? r.path : '/${r.path}',
                'name': r.name.isEmpty ? r.path : r.name,
              },
            )
            .toList(),
      };
}
