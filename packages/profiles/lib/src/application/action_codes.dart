/// AccessAction codes for profiles/providers — check via ActionChecker only.
abstract final class ProfilesActions {
  static const viewClients = 'profiles.view_clients';
  static const viewClientSensitive = 'profiles.view_client_sensitive';
  static const manageClients = 'profiles.manage_clients';
  static const manageInvitations = 'profiles.manage_invitations';
  static const viewStudentDossier = 'profiles.view_student_dossier';
  static const manageStudentDossier = 'profiles.manage_student_dossier';
  static const exportStudentDossier = 'profiles.export_student_dossier';
  static const exportStudentBank = 'profiles.export_student_bank';
  static const viewResumeDocument = 'profiles.view_resume_document';
  static const manageResumeDocument = 'profiles.manage_resume_document';
  static const exportResumeDocument = 'profiles.export_resume_document';
}

/// GW3-04 · F-01/F-02 instructor bank (menu: existing /course/courses).
abstract final class InstructorActions {
  static const view = 'instructor.view';
  static const manage = 'instructor.manage';
  static const approveRequest = 'instructor.approve_request';
  static const issueCertificate = 'instructor.issue_certificate';
}

abstract final class ProvidersActions {
  static const view = 'providers.view';
  static const manage = 'providers.manage';
}

/// GW3-08 · A-03 administrative requests (menu: existing /support/*).
abstract final class GhadirRequestsActions {
  static const view = 'ghadir_requests.view';
  static const review = 'ghadir_requests.review';
}

/// GW5-01 · A-04 staged graduation (menu: existing /support/graduation).
abstract final class GhadirGraduationActions {
  static const view = 'ghadir_graduation.view';
  static const advance = 'ghadir_graduation.advance';
}

/// GW5-04 · G-01/G-02 HR employees and performance bonus.
abstract final class GhadirHrActions {
  static const view = 'ghadir_hr.view';
  static const manage = 'ghadir_hr.manage';
}

/// GW5-02 · A-05 student cultural/research activity skeleton.
abstract final class GhadirStudentActivityActions {
  static const view = 'ghadir_student_activity.view';
  static const manage = 'ghadir_student_activity.manage';
}

/// GW5-07 · N-01 organizational social need (not messenger/feed).
abstract final class GhadirOrgActions {
  static const view = 'ghadir_org.view';
  static const manage = 'ghadir_org.manage';
}
