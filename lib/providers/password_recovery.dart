import 'package:flutter/foundation.dart';

/// Global flag set when Supabase emits a password-recovery auth event.

/// The router redirects to the reset-password screen while this is true.

final passwordRecoveryMode = ValueNotifier<bool>(false);
