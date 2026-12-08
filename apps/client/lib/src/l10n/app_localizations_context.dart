import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    as flutter_localizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:country_code_picker/country_code_picker.dart'
    show CountryLocalizations;

import 'generated/app_localizations.dart';
import 'generated/app_localizations_en.dart';

// Use delegates from the same UI packages as MaterialApp/Scaffold. Flutter's
// generated default delegate list uses different Material/Cupertino types.
const sanovabaseLocalizationsDelegates = <LocalizationsDelegate<dynamic>>[
  AppLocalizations.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  CountryLocalizations.delegate,
  // country_code_picker opens a dialog built with Flutter Material widgets,
  // so it needs Flutter's MaterialLocalizations alongside material_ui's.
  // ignore: deprecated_member_use
  flutter_localizations.GlobalMaterialLocalizations.delegate,
];

AppLocalizations appLocalizationsOf(BuildContext context) =>
    Localizations.of<AppLocalizations>(context, AppLocalizations) ??
    AppLocalizationsEn();
