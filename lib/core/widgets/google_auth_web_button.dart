import 'package:flutter/widgets.dart';

import 'google_auth_web_button_stub.dart'
    if (dart.library.js_util) 'google_auth_web_button_web.dart' as impl;

Widget buildGoogleAuthWebButton() => impl.buildGoogleAuthWebButton();
