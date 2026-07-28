import 'package:flutter/material.dart';

class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static final Map<String, Map<String, String>> _localizedValues = {
    'en': {
      // Settings
      'setting': 'Setting',
      'settings': 'Settings',
      'edit': 'Edit',
      'legal': 'LEGAL',
      'terms_of_service': 'Terms of Service',
      'privacy_policy': 'Privacy Policy',
      'logout': 'Logout',
      'delete_account_permanently': 'Delete Account Permanently',
      'language': 'Language',
      'select_language': 'Select Language',
      'english': 'English',
      'spanish': 'Español',
      'cancel': 'Cancel',
      'are_you_sure_logout': 'Are you sure you want to logout?',
      'delete_account': 'Delete Account',
      'delete_account_confirmation': 'Are you sure you want to permanently delete your account? This action cannot be undone.\n\nAll your data including:\n• Recordings\n• Analysis results\n• Notes\n• Profile information\n\nwill be permanently deleted.',
      'final_confirmation': 'Final Confirmation',
      'last_chance': 'This is your last chance to cancel. Your account and all data will be permanently deleted. Are you absolutely sure?',
      'yes_delete_forever': 'Yes, Delete Forever',
      'account_deleted_successfully': 'Account deleted successfully',
      'deleting_account': 'Deleting Account...',
      
      // Navigation
      'import_audio': 'Import Audio',
      'recordings': 'Recordings',
      
      // Auth
      'welcome_back': 'Welcome Back',
      'sign_in_to_continue': 'Sign in to continue',
      'email': 'Email',
      'password': 'Password',
      'please_enter_email': 'Please enter your email',
      'please_enter_valid_email': 'Please enter a valid email',
      'please_enter_password': 'Please enter your password',
      'password_min_length': 'Password must be at least 6 characters',
      'forgot_password': 'Forgot Password?',
      'sign_in': 'Sign In',
      'dont_have_account': "Don't have an account? ",
      'sign_up': 'Sign Up',
      'welcome_to_voxofied': 'Welcome to Voxofied',
      'welcome_description': 'Analyze voice recordings for mood, tension and trust signals.',
      'learn_how_it_works': 'Learn how it works',
      
      // Common
      'loading': 'Loading...',
      'error': 'Error',
      'success': 'Success',
      
      // Audio Import Screen
      'no_recordings_analyzed_yet': 'No recordings analyzed yet',
      'import_voice_note_description': 'Import a voice note, call recording or audio file to begin analysis',
      'importing': 'Importing...',
      'import_a_recording': 'Import a recording',
      'import_from_whatsapp': 'Import from WhatsApp',
      'no_audio_files_found': 'No audio files found. Import files from the previous screen.',
      'use_selected_recording': 'Use Selected Recording',
      'supported_formats': 'Supported formats: .mp3 .m4a .wav',
      'import_audio_recording': 'Import Audio Recording',
      'please_wait_importing': 'Please wait while we import your file...',
      'select_voice_recording': 'Select a voice recording to analyze mood, tension and reliability',
      'audio_permission_required': 'Audio permission is required to import audio files',
      'permission_required': 'Permission Required',
      'audio_permission_message': 'Audio permission is required to import audio files. Please enable it in app settings.',
      'open_settings': 'Open Settings',
      'audio_file_imported_successfully': 'Audio file imported successfully',
      'no_file_selected': 'No file selected',
      'error_uploading_file': 'Error uploading file',
      'error_importing_file': 'Error importing file',
      
      // Mood Timeline
      'mood_timeline': 'Mood Timeline',
      'emotional_intensity_changed': 'How emotional intensity changed during\nthe call',
      'call_duration': 'Call Duration',
      'emotional_intensity': 'Emotional Intensity',
      'stressed': 'Stressed',
      'neutral': 'Neutral',
      'calm': 'Calm',
      'mostly_calm': 'Mostly calm',
      'mostly_neutral': 'Mostly neutral',
      'mostly_stressed': 'Mostly stressed',
      'back_to_summary': 'Back to Summary',
      
      // Recording Details
      'recording_details': 'Recording Details',
      'voice': 'Voice:',
      'duration': 'Duration:',
      'date': 'Date:',
      'compare_speaker_tone': 'Compare the other speaker\'s tone to your own',
      'check_synthetic_voice': 'Check if the voice may be synthetic',
      'analyze_recording': 'Analyze Recording',
      'choose_another_file': 'Choose another file',
      'date_not_available': '(Date not available)',
      'invalid_date': '(Invalid date)',
      
      // View Recording Screen
      'analyzed_recordings': 'Analyzed Recordings',
      'search_recordings': 'Search recordings...',
      'no_recordings_match_search': 'No recordings match your search.',
      'no_analyzed_recordings_found': 'No analyzed recordings found.',
      'high_reliability': 'High Reliability',
      'medium_reliability': 'Medium Reliability',
      'low_reliability': 'Low Reliability',
    },
    'es': {
      // Settings
      'setting': 'Configuración',
      'settings': 'Configuración',
      'edit': 'Editar',
      'legal': 'LEGAL',
      'terms_of_service': 'Términos de Servicio',
      'privacy_policy': 'Política de Privacidad',
      'logout': 'Cerrar Sesión',
      'delete_account_permanently': 'Eliminar Cuenta Permanentemente',
      'language': 'Idioma',
      'select_language': 'Seleccionar Idioma',
      'english': 'English',
      'spanish': 'Español',
      'cancel': 'Cancelar',
      'are_you_sure_logout': '¿Estás seguro de que quieres cerrar sesión?',
      'delete_account': 'Eliminar Cuenta',
      'delete_account_confirmation': '¿Estás seguro de que quieres eliminar permanentemente tu cuenta? Esta acción no se puede deshacer.\n\nTodos tus datos incluyendo:\n• Grabaciones\n• Resultados de análisis\n• Notas\n• Información del perfil\n\nserán eliminados permanentemente.',
      'final_confirmation': 'Confirmación Final',
      'last_chance': 'Esta es tu última oportunidad para cancelar. Tu cuenta y todos los datos serán eliminados permanentemente. ¿Estás absolutamente seguro?',
      'yes_delete_forever': 'Sí, Eliminar Para Siempre',
      'account_deleted_successfully': 'Cuenta eliminada exitosamente',
      'deleting_account': 'Eliminando Cuenta...',
      
      // Navigation
      'import_audio': 'Importar Audio',
      'recordings': 'Grabaciones',
      
      // Auth
      'welcome_back': 'Bienvenido de Nuevo',
      'sign_in_to_continue': 'Inicia sesión para continuar',
      'email': 'Correo Electrónico',
      'password': 'Contraseña',
      'please_enter_email': 'Por favor ingresa tu correo electrónico',
      'please_enter_valid_email': 'Por favor ingresa un correo electrónico válido',
      'please_enter_password': 'Por favor ingresa tu contraseña',
      'password_min_length': 'La contraseña debe tener al menos 6 caracteres',
      'forgot_password': '¿Olvidaste tu Contraseña?',
      'sign_in': 'Iniciar Sesión',
      'dont_have_account': '¿No tienes una cuenta? ',
      'sign_up': 'Registrarse',
      'welcome_to_voxofied': 'Bienvenido a Voxofied',
      'welcome_description': 'Analiza grabaciones de voz para detectar señales de estado de ánimo, tensión y confianza.',
      'learn_how_it_works': 'Aprende cómo funciona',
      
      // Common
      'loading': 'Cargando...',
      'error': 'Error',
      'success': 'Éxito',
      
      // Audio Import Screen
      'no_recordings_analyzed_yet': 'Aún no se han analizado grabaciones',
      'import_voice_note_description': 'Importa una nota de voz, grabación de llamada o archivo de audio para comenzar el análisis',
      'importing': 'Importando...',
      'import_a_recording': 'Importar una grabación',
      'import_from_whatsapp': 'Importar desde WhatsApp',
      'no_audio_files_found': 'No se encontraron archivos de audio. Importa archivos desde la pantalla anterior.',
      'use_selected_recording': 'Usar Grabación Seleccionada',
      'supported_formats': 'Formatos soportados: .mp3 .m4a .wav',
      'import_audio_recording': 'Importar Grabación de Audio',
      'please_wait_importing': 'Por favor espera mientras importamos tu archivo...',
      'select_voice_recording': 'Selecciona una grabación de voz para analizar el estado de ánimo, tensión y confiabilidad',
      'audio_permission_required': 'Se requiere permiso de audio para importar archivos de audio',
      'permission_required': 'Permiso Requerido',
      'audio_permission_message': 'Se requiere permiso de audio para importar archivos de audio. Por favor, habilítalo en la configuración de la aplicación.',
      'open_settings': 'Abrir Configuración',
      'audio_file_imported_successfully': 'Archivo de audio importado exitosamente',
      'no_file_selected': 'No se seleccionó ningún archivo',
      'error_uploading_file': 'Error al subir el archivo',
      'error_importing_file': 'Error al importar el archivo',
      
      // Mood Timeline
      'mood_timeline': 'Línea de Tiempo del Estado de Ánimo',
      'emotional_intensity_changed': 'Cómo cambió la intensidad emocional durante\nla llamada',
      'call_duration': 'Duración de la Llamada',
      'emotional_intensity': 'Intensidad Emocional',
      'stressed': 'Estresado',
      'neutral': 'Neutral',
      'calm': 'Tranquilo',
      'mostly_calm': 'Mayormente tranquilo',
      'mostly_neutral': 'Mayormente neutral',
      'mostly_stressed': 'Mayormente estresado',
      'back_to_summary': 'Volver al Resumen',
      
      // Recording Details
      'recording_details': 'Detalles de la Grabación',
      'voice': 'Voz:',
      'duration': 'Duración:',
      'date': 'Fecha:',
      'compare_speaker_tone': 'Compara el tono del otro hablante con el tuyo',
      'check_synthetic_voice': 'Verificar si la voz puede ser sintética',
      'analyze_recording': 'Analizar Grabación',
      'choose_another_file': 'Elegir otro archivo',
      'date_not_available': '(Fecha no disponible)',
      'invalid_date': '(Fecha inválida)',
      
      // View Recording Screen
      'analyzed_recordings': 'Grabaciones Analizadas',
      'search_recordings': 'Buscar grabaciones...',
      'no_recordings_match_search': 'No hay grabaciones que coincidan con tu búsqueda.',
      'no_analyzed_recordings_found': 'No se encontraron grabaciones analizadas.',
      'high_reliability': 'Alta Confiabilidad',
      'medium_reliability': 'Confiabilidad Media',
      'low_reliability': 'Baja Confiabilidad',
    },
  };

  // Settings
  String get setting => _localizedValues[locale.languageCode]!['setting']!;
  String get settings => _localizedValues[locale.languageCode]!['settings']!;
  String get edit => _localizedValues[locale.languageCode]!['edit']!;
  String get legal => _localizedValues[locale.languageCode]!['legal']!;
  String get termsOfService => _localizedValues[locale.languageCode]!['terms_of_service']!;
  String get privacyPolicy => _localizedValues[locale.languageCode]!['privacy_policy']!;
  String get logout => _localizedValues[locale.languageCode]!['logout']!;
  String get deleteAccountPermanently => _localizedValues[locale.languageCode]!['delete_account_permanently']!;
  String get language => _localizedValues[locale.languageCode]!['language']!;
  String get selectLanguage => _localizedValues[locale.languageCode]!['select_language']!;
  String get english => _localizedValues[locale.languageCode]!['english']!;
  String get spanish => _localizedValues[locale.languageCode]!['spanish']!;
  String get cancel => _localizedValues[locale.languageCode]!['cancel']!;
  String get areYouSureLogout => _localizedValues[locale.languageCode]!['are_you_sure_logout']!;
  String get deleteAccount => _localizedValues[locale.languageCode]!['delete_account']!;
  String get deleteAccountConfirmation => _localizedValues[locale.languageCode]!['delete_account_confirmation']!;
  String get finalConfirmation => _localizedValues[locale.languageCode]!['final_confirmation']!;
  String get lastChance => _localizedValues[locale.languageCode]!['last_chance']!;
  String get yesDeleteForever => _localizedValues[locale.languageCode]!['yes_delete_forever']!;
  String get accountDeletedSuccessfully => _localizedValues[locale.languageCode]!['account_deleted_successfully']!;
  String get deletingAccount => _localizedValues[locale.languageCode]!['deleting_account']!;
  
  // Navigation
  String get importAudio => _localizedValues[locale.languageCode]!['import_audio']!;
  String get recordings => _localizedValues[locale.languageCode]!['recordings']!;
  
  // Auth
  String get welcomeBack => _localizedValues[locale.languageCode]!['welcome_back']!;
  String get signInToContinue => _localizedValues[locale.languageCode]!['sign_in_to_continue']!;
  String get email => _localizedValues[locale.languageCode]!['email']!;
  String get password => _localizedValues[locale.languageCode]!['password']!;
  String get pleaseEnterEmail => _localizedValues[locale.languageCode]!['please_enter_email']!;
  String get pleaseEnterValidEmail => _localizedValues[locale.languageCode]!['please_enter_valid_email']!;
  String get pleaseEnterPassword => _localizedValues[locale.languageCode]!['please_enter_password']!;
  String get passwordMinLength => _localizedValues[locale.languageCode]!['password_min_length']!;
  String get forgotPassword => _localizedValues[locale.languageCode]!['forgot_password']!;
  String get signIn => _localizedValues[locale.languageCode]!['sign_in']!;
  String get dontHaveAccount => _localizedValues[locale.languageCode]!['dont_have_account']!;
  String get signUp => _localizedValues[locale.languageCode]!['sign_up']!;
  String get welcomeToVoxofied => _localizedValues[locale.languageCode]!['welcome_to_voxofied']!;
  String get welcomeDescription => _localizedValues[locale.languageCode]!['welcome_description']!;
  String get learnHowItWorks => _localizedValues[locale.languageCode]!['learn_how_it_works']!;
  
  // Common
  String get loading => _localizedValues[locale.languageCode]!['loading']!;
  String get error => _localizedValues[locale.languageCode]!['error']!;
  String get success => _localizedValues[locale.languageCode]!['success']!;
  
  // Audio Import Screen
  String get noRecordingsAnalyzedYet => _localizedValues[locale.languageCode]!['no_recordings_analyzed_yet']!;
  String get importVoiceNoteDescription => _localizedValues[locale.languageCode]!['import_voice_note_description']!;
  String get importing => _localizedValues[locale.languageCode]!['importing']!;
  String get importARecording => _localizedValues[locale.languageCode]!['import_a_recording']!;
  String get importFromWhatsapp => _localizedValues[locale.languageCode]!['import_from_whatsapp']!;
  String get noAudioFilesFound => _localizedValues[locale.languageCode]!['no_audio_files_found']!;
  String get useSelectedRecording => _localizedValues[locale.languageCode]!['use_selected_recording']!;
  String get supportedFormats => _localizedValues[locale.languageCode]!['supported_formats']!;
  String get importAudioRecording => _localizedValues[locale.languageCode]!['import_audio_recording']!;
  String get pleaseWaitImporting => _localizedValues[locale.languageCode]!['please_wait_importing']!;
  String get selectVoiceRecording => _localizedValues[locale.languageCode]!['select_voice_recording']!;
  String get audioPermissionRequired => _localizedValues[locale.languageCode]!['audio_permission_required']!;
  String get permissionRequired => _localizedValues[locale.languageCode]!['permission_required']!;
  String get audioPermissionMessage => _localizedValues[locale.languageCode]!['audio_permission_message']!;
  String get openSettings => _localizedValues[locale.languageCode]!['open_settings']!;
  String get audioFileImportedSuccessfully => _localizedValues[locale.languageCode]!['audio_file_imported_successfully']!;
  String get noFileSelected => _localizedValues[locale.languageCode]!['no_file_selected']!;
  String get errorUploadingFile => _localizedValues[locale.languageCode]!['error_uploading_file']!;
  String get errorImportingFile => _localizedValues[locale.languageCode]!['error_importing_file']!;
  
  // Mood Timeline
  String get moodTimeline => _localizedValues[locale.languageCode]!['mood_timeline']!;
  String get emotionalIntensityChanged => _localizedValues[locale.languageCode]!['emotional_intensity_changed']!;
  String get callDuration => _localizedValues[locale.languageCode]!['call_duration']!;
  String get emotionalIntensity => _localizedValues[locale.languageCode]!['emotional_intensity']!;
  String get stressed => _localizedValues[locale.languageCode]!['stressed']!;
  String get neutral => _localizedValues[locale.languageCode]!['neutral']!;
  String get calm => _localizedValues[locale.languageCode]!['calm']!;
  String get mostlyCalm => _localizedValues[locale.languageCode]!['mostly_calm']!;
  String get mostlyNeutral => _localizedValues[locale.languageCode]!['mostly_neutral']!;
  String get mostlyStressed => _localizedValues[locale.languageCode]!['mostly_stressed']!;
  String get backToSummary => _localizedValues[locale.languageCode]!['back_to_summary']!;
  
  // Recording Details
  String get recordingDetails => _localizedValues[locale.languageCode]!['recording_details']!;
  String get voice => _localizedValues[locale.languageCode]!['voice']!;
  String get durationLabel => _localizedValues[locale.languageCode]!['duration']!;
  String get dateLabel => _localizedValues[locale.languageCode]!['date']!;
  String get compareSpeakerTone => _localizedValues[locale.languageCode]!['compare_speaker_tone']!;
  String get checkSyntheticVoice => _localizedValues[locale.languageCode]!['check_synthetic_voice']!;
  String get analyzeRecording => _localizedValues[locale.languageCode]!['analyze_recording']!;
  String get chooseAnotherFile => _localizedValues[locale.languageCode]!['choose_another_file']!;
  String get dateNotAvailable => _localizedValues[locale.languageCode]!['date_not_available']!;
  String get invalidDate => _localizedValues[locale.languageCode]!['invalid_date']!;
  
  // View Recording Screen
  String get analyzedRecordings => _localizedValues[locale.languageCode]!['analyzed_recordings']!;
  String get searchRecordings => _localizedValues[locale.languageCode]!['search_recordings']!;
  String get noRecordingsMatchSearch => _localizedValues[locale.languageCode]!['no_recordings_match_search']!;
  String get noAnalyzedRecordingsFound => _localizedValues[locale.languageCode]!['no_analyzed_recordings_found']!;
  String get highReliability => _localizedValues[locale.languageCode]!['high_reliability']!;
  String get mediumReliability => _localizedValues[locale.languageCode]!['medium_reliability']!;
  String get lowReliability => _localizedValues[locale.languageCode]!['low_reliability']!;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => ['en', 'es'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

