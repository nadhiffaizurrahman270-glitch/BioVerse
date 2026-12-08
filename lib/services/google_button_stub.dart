import 'package:flutter/widgets.dart';

/// Platform non-web: tombol resmi Google tidak dipakai.
Widget buildGoogleWebButton({double minimumWidth = 320}) =>
    const SizedBox.shrink();
