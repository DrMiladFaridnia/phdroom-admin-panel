import 'package:tenancy/tenancy.dart';

import 'action_codes.dart';

/// Centers domain announcement for host MiniAppModule mapping (R-ARC-20).
const centersModuleDescriptor = ModuleDescriptor(
  id: 'centers',
  titleKey: 'centers.manageTitle',
  requiredActions: [
    CentersActions.view,
    CentersActions.manage,
    CentersActions.manageModules,
  ],
  routes: [
    ModuleRouteDescriptor(path: '/centers/manage', name: 'centers.manage'),
  ],
);
