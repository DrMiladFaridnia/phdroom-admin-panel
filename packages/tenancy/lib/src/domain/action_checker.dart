abstract interface class ActionChecker {
  bool can(String code);
}

class DenyAllActionChecker implements ActionChecker {
  const DenyAllActionChecker();

  @override
  bool can(String code) => false;
}
