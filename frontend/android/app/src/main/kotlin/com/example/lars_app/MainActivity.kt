package com.example.lars_app

import io.flutter.embedding.android.FlutterFragmentActivity

// Not FlutterActivity: the health plugin can only ask for the Health Connect
// permission from a FragmentActivity.
class MainActivity : FlutterFragmentActivity()
