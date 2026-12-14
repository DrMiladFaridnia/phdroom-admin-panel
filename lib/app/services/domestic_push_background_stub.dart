// Web / unsupported platforms — no WorkManager.

const String kDomesticPushBgTask = 'hatef_domestic_push_sync';
const String kDomesticPushBgUnique = 'hatef_domestic_push_unique';

void hatefDomesticPushCallbackDispatcher() {}

Future<void> ensureDomesticPushBackgroundScheduled() async {}

Future<void> cancelDomesticPushBackground() async {}

Future<int> runDomesticPushBackgroundSync() async => 0;
