import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Gestionnaire de langue (Français, Arabe, Italien) avec persistance via shared_preferences.
class LanguageManager {
  LanguageManager._internal();
  static final LanguageManager instance = LanguageManager._internal();
  factory LanguageManager() => instance;

  static const String _prefsKey = 'selected_language';

  /// Notifier pour forcer le rebuild de l'interface lors du changement de langue.
  final ValueNotifier<String> _languageNotifier = ValueNotifier<String>('fr');
  ValueNotifier<String> get languageNotifier => _languageNotifier;

  /// Langues supportées : code → libellé d'affichage.
  static const Map<String, String> supportedLanguages = {
    'fr': 'Français',
    'ar': 'العربية',
    'it': 'Italiano',
  };

  SharedPreferences? _prefs;
  Map<String, String> _translations = {};

  String get currentLanguageCode => _languageNotifier.value;

  /// TextDirection : RTL pour l'arabe, LTR pour le français et l'italien.
  TextDirection get textDirection =>
      currentLanguageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr;

  /// Initialise la langue depuis les préférences (ou défaut 'fr').
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final saved = _prefs!.getString(_prefsKey) ?? 'fr';
    await setLanguage(saved, notify: false);
  }

  /// Change la langue active, la persiste et notifie les écouteurs.
  Future<void> setLanguage(String code, {bool notify = true}) async {
    if (!supportedLanguages.containsKey(code)) {
      code = 'fr';
    }
    _loadTranslations(code);
    _languageNotifier.value = code;
    if (notify) {
      await _prefs?.setString(_prefsKey, code);
    }
  }

  /// Traduction d'une clé pour la langue courante.
  String tr(String key) {
    return _translations[key] ?? key;
  }

  void _loadTranslations(String code) {
    _translations = _allTranslations[code] ?? _frenchTranslations;
  }

  /// Map maître : code langue → traductions.
  static const Map<String, Map<String, String>> _allTranslations = {
    'fr': _frenchTranslations,
    'ar': _arabicTranslations,
    'it': _italianTranslations,
  };

  // -----------------------------------------------------------------------
  // Traductions français
  // -----------------------------------------------------------------------

  static const Map<String, String> _frenchTranslations = {
    'app_title': 'UniTask',
    'dashboard': 'Tableau de bord',
    'tasks': 'Tâches',
    'calendar': 'Calendrier',
    'profile': 'Profil',
    'hello': 'Bonjour, étudiant',
    'subtitle': 'Voici l’état rapide de tes tâches et de ton planning.',
    'total_tasks': 'Total des tâches',
    'pending_tasks': 'À faire',
    'completed_tasks': 'Terminées',
    'total_events': 'Événements planifiés',
    'no_tasks': 'Aucune tâche en attente.',
    'no_events': 'Aucun événement enregistré.',
    'upcoming_tasks': 'Tâches à venir',
    'upcoming_events': 'Prochains événements',
    'view_all_tasks': 'Voir tout',
    'view_calendar': 'Calendrier',
    'new_task': 'Nouvelle tâche',
    'new_event': 'Nouvel événement',
    'title': 'Titre',
    'subject': 'Matière',
    'description': 'Description',
    'due_date': 'Échéance',
    'priority': 'Priorité',
    'low': 'Basse',
    'medium': 'Moyenne',
    'high': 'Haute',
    'add': 'Ajouter',
    'cancel': 'Annuler',
    'save': 'Enregistrer',
    'delete': 'Supprimer',
    'task_deleted': 'Tâche supprimée',
    'event_deleted': 'Événement supprimé',
    'no_data_yet': 'Aucune donnée pour le moment.',
    'language': 'Langue',
    'language_saved': 'Langue enregistrée.',
    'completion_rate': 'Taux de complétion',
    'completed_tasks_label': 'Tâches terminées',
    'planned_events_label': 'Événements planifiés',
    'student_name': 'Nom complet',
    'course_name': 'Filière / Université',
    'edit_profile': 'Modifier les infos',
    'edit_profile_title': 'Modifier le profil',
    'chart_tasks': 'Répartition des tâches',
    'chart_events': 'Événements dans le temps',
    'events_over_time': 'Événements par date',
    'weekly_activity_curve': 'Courbe d\'activité hebdomadaire',
    'search': 'Rechercher par titre ou matière...',
    'filter_all': 'Tout',
    'filter_high': 'Haute',
    'filter_medium': 'Moyenne',
    'filter_low': 'Basse',
    'no_matching_tasks': 'Aucune tâche ne correspond à ta recherche ou à ce filtre.',
    'no_tasks_yet': 'Aucune tâche pour le moment.\nAppuie sur + pour en ajouter une.',
    'no_events_yet': 'Aucun événement prévu.\nAppuie sur + pour planifier un cours ou un examen.',
    'edit': 'Modifier',
    'settings': 'Paramètres',
  };

  // -----------------------------------------------------------------------
  // Traductions arabe
  // -----------------------------------------------------------------------

  static const Map<String, String> _arabicTranslations = {
    'app_title': 'يوني تاسك',
    'dashboard': 'لوحة التحكم',
    'tasks': 'المهام',
    'calendar': 'التقويم',
    'profile': 'الملف الشخصي',
    'hello': 'مرحباً، الطالب',
    'subtitle': 'إليك نظرة سريعة على مهامك وجدولك.',
    'total_tasks': 'إجمالي المهام',
    'pending_tasks': 'قيد التنفيذ',
    'completed_tasks': 'مكتملة',
    'total_events': 'الفعاليات المجدولة',
    'no_tasks': 'لا توجد مهام معلقة.',
    'no_events': 'لا توجد فعاليات مسجلة.',
    'upcoming_tasks': 'المهام القادمة',
    'upcoming_events': 'الفعاليات القادمة',
    'view_all_tasks': 'عرض الكل',
    'view_calendar': 'التقويم',
    'new_task': 'مهمة جديدة',
    'new_event': 'حدث جديد',
    'title': 'العنوان',
    'subject': 'المادة',
    'description': 'الوصف',
    'due_date': 'تاريخ الاستحقاق',
    'priority': 'الأولوية',
    'low': 'منخفضة',
    'medium': 'متوسطة',
    'high': 'عالية',
    'add': 'إضافة',
    'cancel': 'إلغاء',
    'save': 'حفظ',
    'delete': 'حذف',
    'task_deleted': 'تم حذف المهمة',
    'event_deleted': 'تم حذف الحدث',
    'no_data_yet': 'لا توجد بيانات في الوقت الحالي.',
    'language': 'اللغة',
    'language_saved': 'تم حفظ اللغة.',
    'completion_rate': 'معدل الإكمال',
    'completed_tasks_label': 'المهام المكتملة',
    'planned_events_label': 'الفعاليات المجدولة',
    'student_name': 'الاسم الكامل',
    'course_name': 'التخصص / الجامعة',
    'edit_profile': 'تعديل المعلومات',
    'edit_profile_title': 'تعديل الملف الشخصي',
    'chart_tasks': 'توزيع المهام',
    'chart_events': 'الفعاليات عبر الزمن',
    'events_over_time': 'الفعاليات حسب التاريخ',
    'weekly_activity_curve': 'معدل النشاط الأسبوعي',
    'search': 'البحث حسب العنوان أو المادة...',
    'filter_all': 'الكل',
    'filter_high': 'عالية',
    'filter_medium': 'متوسطة',
    'filter_low': 'منخفضة',
    'no_matching_tasks': 'لا توجد مهام تتوافق مع بحثك أو فلترك.',
    'no_tasks_yet': 'لا توجد مهام في الوقت الحالي.\nاضغط على + لإضافة مهمة.',
    'no_events_yet': 'لا توجد فعاليات مجدولة.\nاضغط على + لتنظيم دورة أو امتحان.',
    'edit': 'تعديل',
    'settings': 'الإعدادات',
  };

  // -----------------------------------------------------------------------
  // Traductions italien
  // -----------------------------------------------------------------------

  static const Map<String, String> _italianTranslations = {
    'app_title': 'UniTask',
    'dashboard': 'Dashboard',
    'tasks': 'Compiti',
    'calendar': 'Calendario',
    'profile': 'Profilo',
    'hello': 'Ciao, studente',
    'subtitle': 'Ecco una panoramica veloce dei tuoi compiti e del tuo calendario.',
    'total_tasks': 'Totale compiti',
    'pending_tasks': 'In attesa',
    'completed_tasks': 'Completati',
    'total_events': 'Eventi pianificati',
    'no_tasks': 'Nessun compito in attesa.',
    'no_events': 'Nessun evento registrato.',
    'upcoming_tasks': 'Compiti in arrivo',
    'upcoming_events': 'Prossimi eventi',
    'view_all_tasks': 'Vedi tutto',
    'view_calendar': 'Calendario',
    'new_task': 'Nuovo compito',
    'new_event': 'Nuovo evento',
    'title': 'Titolo',
    'subject': 'Materia',
    'description': 'Descrizione',
    'due_date': 'Scadenza',
    'priority': 'Priorità',
    'low': 'Bassa',
    'medium': 'Media',
    'high': 'Alta',
    'add': 'Aggiungi',
    'cancel': 'Annulla',
    'save': 'Salva',
    'delete': 'Elimina',
    'task_deleted': 'Compito eliminato',
    'event_deleted': 'Evento eliminato',
    'no_data_yet': 'Nessun dato disponibile al momento.',
    'language': 'Lingua',
    'language_saved': 'Lingua salvata.',
    'completion_rate': 'Tasso di completamento',
    'completed_tasks_label': 'Compiti completati',
    'planned_events_label': 'Eventi pianificati',
    'student_name': 'Nome completo',
    'course_name': 'Facoltà / Università',
    'edit_profile': 'Modifica informazioni',
    'edit_profile_title': 'Modifica profilo',
    'chart_tasks': 'Distribuzione compiti',
    'chart_events': 'Eventi nel tempo',
    'events_over_time': 'Eventi per data',
    'weekly_activity_curve': 'Grafico attività settimanale',
    'search': 'Cerca per titolo o materia...',
    'filter_all': 'Tutti',
    'filter_high': 'Alta',
    'filter_medium': 'Media',
    'filter_low': 'Bassa',
    'no_matching_tasks': 'Nessun compito corrisponde alla tua ricerca o al filtro.',
    'no_tasks_yet': 'Nessun compito per il momento.\nPremi + per aggiungerne uno.',
    'no_events_yet': 'Nessun evento previsto.\nPremi + per pianificare una lezione o un esame.',
    'edit': 'Modifica',
    'settings': 'Impostazioni',
  };
}