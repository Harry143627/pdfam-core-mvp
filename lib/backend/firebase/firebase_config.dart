import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

Future initFirebase() async {
  if (kIsWeb) {
    await Firebase.initializeApp(
        options: FirebaseOptions(
            apiKey: "AIzaSyD3-MMRIIDONJpvawIycfbDdC82q6tVLmQ",
            authDomain: "pdfam-core-mvp.firebaseapp.com",
            projectId: "pdfam-core-mvp",
            storageBucket: "pdfam-core-mvp.firebasestorage.app",
            messagingSenderId: "765072053823",
            appId: "1:765072053823:web:20dbbda06cb245e72fca8a",
            measurementId: "G-7CG1L872G4"));
  } else {
    await Firebase.initializeApp();
  }
}
