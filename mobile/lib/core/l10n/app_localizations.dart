import 'package:flutter/material.dart';

class AppLocalizations {
  final Locale locale;

  const AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static const supportedLocales = [
    Locale('fr'),
    Locale('en'),
  ];

  bool get isEnglish => locale.languageCode == 'en';

  String _t(String fr, String en) => isEnglish ? en : fr;

  String get appName => _t('Smart Stock Manager', 'Smart Stock Manager');
  String get settings => _t('Paramètres', 'Settings');
  String get notifications => _t('Notifications', 'Notifications');
  String get logout => _t('Déconnexion', 'Log out');
  String get loadingDashboard =>
      _t('Chargement du tableau de bord...', 'Loading dashboard...');
  String get management => _t('Gestion', 'Management');
  String get managementSubtitle => _t(
        'Catalogue, entrepôts et administration',
        'Catalog, warehouses and administration',
      );
  String get movements => _t('Mouvements', 'Movements');
  String get movementsSubtitle => _t(
        'Entrées, sorties et ajustements',
        'Inbound, outbound and adjustments',
      );
  String get smartTracking => _t('Suivi intelligent', 'Smart tracking');
  String get smartTrackingSubtitle => _t(
        'Stocks, alertes et prévisions',
        'Stock levels, alerts and forecasts',
      );
  String get products => _t('Produits', 'Products');
  String get productsDesc =>
      _t('Catalogue et fiches produits', 'Catalog and product details');
  String get categories => _t('Catégories', 'Categories');
  String get categoriesDesc =>
      _t('Organisation du catalogue', 'Catalog organization');
  String get warehouses => _t('Entrepôts', 'Warehouses');
  String get warehousesDesc =>
      _t('Sites de stockage', 'Storage sites');
  String get warehouseIntelligence =>
      _t('Intelligence entrepôts', 'Warehouse intelligence');
  String get warehouseIntelligenceDesc => _t(
        'Performance, surstock et redistribution',
        'Performance, overstock and redistribution',
      );
  String get redistributionTitle =>
      _t('Redistribution', 'Redistribution');
  String get redistributionSuggestions =>
      _t('Suggestions actives', 'Active suggestions');
  String get redistributionUnits =>
      _t('Unités à transférer', 'Units to transfer');
  String get redistributionProducts =>
      _t('Produits concernés', 'Products affected');
  String get redistributionWarehouses =>
      _t('Entrepôts impliqués', 'Warehouses involved');
  String get users => _t('Utilisateurs', 'Users');
  String get usersDesc =>
      _t('Gestion des comptes et rôles', 'Accounts and roles');
  String get stockIn => _t('Entrée', 'Stock in');
  String get stockInDesc =>
      _t('Réception de marchandises', 'Goods receipt');
  String get stockOut => _t('Sortie', 'Stock out');
  String get stockOutDesc =>
      _t('Expédition ou consommation', 'Shipment or consumption');
  String get transfer => _t('Transfert', 'Transfer');
  String get transferDesc =>
      _t('Déplacement entre entrepôts', 'Move between warehouses');
  String get adjustment => _t('Ajustement', 'Adjustment');
  String get adjustmentDesc =>
      _t('Correction d\'inventaire', 'Inventory correction');
  String get movementHistory =>
      _t('Historique des mouvements', 'Movement history');
  String get movementHistoryDesc =>
      _t('Journal des opérations', 'Operations log');
  String get stocks => _t('Stocks', 'Stock levels');
  String get stocksDesc =>
      _t('Niveaux par entrepôt', 'Levels per warehouse');
  String get scanner => _t('Scanner code-barres', 'Barcode scanner');
  String get scannerDesc =>
      _t('Recherche rapide de produit', 'Quick product lookup');
  String get notificationCenter =>
      _t('Centre de notifications', 'Notification center');
  String get notificationCenterDesc => _t(
        'Alertes, mouvements et événements en temps réel',
        'Alerts, movements and real-time events',
      );
  String get auditLog => _t('Journal d\'audit', 'Audit log');
  String get auditLogDesc =>
      _t('Traçabilité des actions système', 'System action traceability');
  String get statProducts => _t('Produits', 'Products');
  String get statLowStock => _t('Stocks faibles', 'Low stock');
  String get statUnread => _t('Non lues', 'Unread');
  String get statWarehouses => _t('Entrepôts', 'Warehouses');
  String get statCategories => _t('Catégories', 'Categories');
  String get appearance => _t('Apparence', 'Appearance');
  String get darkMode => _t('Mode sombre', 'Dark mode');
  String get language => _t('Langue', 'Language');
  String get french => _t('Français', 'French');
  String get english => _t('Anglais', 'English');
  String get account => _t('Compte', 'Account');
  String get changePassword => _t('Changer le mot de passe', 'Change password');
  String get changePasswordDesc => _t(
        'Mettre à jour votre mot de passe de connexion',
        'Update your login password',
      );
  String get manageCategories =>
      _t('Gérer les catégories produits', 'Manage product categories');
  String get manageWarehouses =>
      _t('Gérer les sites de stockage', 'Manage storage sites');
  String get user => _t('Utilisateur', 'User');
  String get currentPassword => _t('Mot de passe actuel', 'Current password');
  String get newPassword => _t('Nouveau mot de passe', 'New password');
  String get confirmPassword =>
      _t('Confirmer le mot de passe', 'Confirm password');
  String get save => _t('Enregistrer', 'Save');
  String get passwordUpdated => _t(
        'Mot de passe mis à jour avec succès',
        'Password updated successfully',
      );
  String get passwordMismatch =>
      _t('Les mots de passe ne correspondent pas', 'Passwords do not match');
  String get passwordTooShort => _t(
        'Le mot de passe doit contenir au moins 6 caractères',
        'Password must be at least 6 characters',
      );
  String get fillAllFields =>
      _t('Veuillez remplir tous les champs', 'Please fill in all fields');
  String get shortcuts => _t('Raccourcis', 'Shortcuts');

  // Dashboard extras
  String get statInventoryValue => _t('Valeur stock', 'Inventory value');
  String get statStockouts => _t('Ruptures', 'Stockouts');
  String get deliveriesSection => _t('Livraisons', 'Deliveries');
  String get deliveriesSectionSubtitle => _t(
        'Transferts et livraisons clients disponibles',
        'Available transfers and client deliveries',
      );
  String get availableDeliveries => _t('Livraisons disponibles', 'Available deliveries');
  String get availableDeliveriesDesc => _t(
        'Accepter et effectuer les livraisons',
        'Accept and complete deliveries',
      );

  String get notificationCenterTitle => notificationCenter;

  String get inboxCategoryAlerts => _t('Alertes stock', 'Stock alerts');
  String get inboxCategoryMovements => _t('Mouvements', 'Movements');
  String get inboxCategorySystem => _t('Système', 'System');
  String get inboxCategoryRedistribution => _t('Redistribution', 'Redistribution');
  String get notificationLoadError => _t(
        'Impossible de charger le centre de notifications',
        'Unable to load notification center',
      );
  String productLabelValue(String name) => _t('Produit : $name', 'Product: $name');
  String warehouseLabelValue(String name) => _t('Entrepôt : $name', 'Warehouse: $name');
  String syncLabel(int count) => _t('Sync ($count)', 'Sync ($count)');

  // Notification center
  String get markAllRead => _t('Tout marquer comme lu', 'Mark all as read');
  String get filterUnread => _t('Non lues', 'Unread');
  String get filterAll => _t('Toutes', 'All');
  String get offlineBanner => _t(
        'Mode hors ligne — les actions seront synchronisées automatiquement',
        'Offline mode — actions will sync automatically',
      );
  String get noNotifications => _t('Aucune notification', 'No notifications');
  String get loadingNotifications => _t('Chargement...', 'Loading...');
  String get syncPending => _t('Sync', 'Sync');
  String get priorityCritical => _t('Critique', 'Critical');
  String get priorityHigh => _t('Haute', 'High');
  String get priorityLow => _t('Basse', 'Low');
  String get priorityNew => _t('Nouveau', 'New');
  String get productLabel => _t('Produit', 'Product');
  String get warehouseLabel => _t('Entrepôt', 'Warehouse');

  String alertTypeLabel(String type) {
    switch (type) {
      case 'LOW_STOCK':
        return _t('Stock faible', 'Low stock');
      case 'OUT_OF_STOCK':
        return _t('Rupture de stock', 'Out of stock');
      case 'STOCK_MOVEMENT':
        return _t('Mouvement de stock', 'Stock movement');
      case 'TRANSPORT':
        return _t('Transport', 'Transport');
      default:
        return type;
    }
  }
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      ['fr', 'en'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
