enum AppLanguage { ru, en }

abstract class AppStrings {
  static const Map<AppLanguage, Map<String, String>> _localizedValues = {
    AppLanguage.ru: {
      'appTitle': 'Brawl Stars Editor',
      'newProject': 'Новый проект',
      'existingProjects': 'Существующие проекты:',
      'settingsTitle': 'Настройки',
      'themeLabel': 'Тема',
      'themeDark': 'Тёмная',
      'themeLight': 'Светлая',
      'languageLabel': 'Язык',
      'languageRu': 'Русский',
      'languageEn': 'English',
      'workspaceLabel': 'Рабочая папка',
      'defaultPath': 'Не выбрана',
      'change': 'Изменить',
      'loading': 'Загрузка...',
      'selectWorkspace': 'Выбрать рабочую папку',
      'noWorkspaceHint': 'Выберите рабочую папку, чтобы начать работу',
      'noProjectsFound': 'В рабочей папке нет проектов',
      'workspaceSelected': 'Рабочая папка выбрана: {0}',
      'projectName': 'Название мода',
      'projectDescription': 'Описание',
      'gameVersion': 'Версия игры',
      'createProject': 'Создать проект',
      'nameRequired': 'Введите название проекта',
      'descriptionRequired': 'Введите описание проекта',
      'creatingProject': 'Создание проекта...',
      'projectCreated': 'Проект "{0}" создан',
      'latestVersion': 'Последняя',
      'closeProject': 'Закрыть проект',
      'filesCount': '{0} файлов',
      'noFilesFound': 'Нет файлов для отображения',
      'selectApkHint': 'никогда не пишите на флаттере',
    },
    AppLanguage.en: {
      'appTitle': 'Brawl Stars Editor',
      'newProject': 'New Project',
      'existingProjects': 'Existing Projects:',
      'settingsTitle': 'Settings',
      'themeLabel': 'Theme',
      'themeDark': 'Dark',
      'themeLight': 'Light',
      'languageLabel': 'Language',
      'languageRu': 'Русский',
      'languageEn': 'English',
      'workspaceLabel': 'Workspace Path',
      'defaultPath': 'Not selected',
      'change': 'Change',
      'loading': 'Loading...',
      'selectWorkspace': 'Select Workspace',
      'noWorkspaceHint': 'Select a workspace folder to start',
      'noProjectsFound': 'No projects in workspace',
      'workspaceSelected': 'Workspace selected: {0}',
      'projectName': 'Mod Name',
      'projectDescription': 'Description',
      'gameVersion': 'Game Version',
      'createProject': 'Create Project',
      'nameRequired': 'Please enter a project name',
      'descriptionRequired': 'Please enter a project description',
      'creatingProject': 'Creating project...',
      'projectCreated': 'Project "{0}" created',
      'latestVersion': 'Latest',
      'closeProject': 'Close project',
      'filesCount': '{0} files',
      'noFilesFound': 'No files to display',
      'selectApkHint': 'Select an APK file to start',
    },
  };

  static String get(
    String key,
    AppLanguage lang, {
    List<String> args = const [],
  }) {
    String text = _localizedValues[lang]?[key] ?? key;
    for (int i = 0; i < args.length; i++) {
      text = text.replaceAll('{$i}', args[i]);
    }
    return text;
  }
}
