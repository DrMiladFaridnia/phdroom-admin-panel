abstract final class DocumentsActions {
  static const upload = 'documents.upload';
  static const view = 'documents.view';
  static const manage = 'documents.manage';
  // GW3-05 · F-03 teaching contract (menu: /documents/manage)
  static const contractView = 'contract.view';
  static const contractManage = 'contract.manage';
  static const contractConfirm = 'contract.confirm';
  // GW3-03 · U-07 excel bank import (menu: /profiles/clients — no new menu)
  static const bankImportUpload = 'bank_import.upload';
  static const bankImportConfirm = 'bank_import.confirm';
}
