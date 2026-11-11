import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

Future initFirebase() async {
  if (kIsWeb) {
    await Firebase.initializeApp(
        options: FirebaseOptions(
            apiKey: "AIzaSyCNDYwAApvT-ZbVCFXt_wQEoH3pP3iwOKc",
            authDomain: "pdfam-e9erit.firebaseapp.com",
            projectId: "pdfam-e9erit",
            storageBucket: "pdfam-e9erit.firebasestorage.app",
            messagingSenderId: "15468890682",
            appId: "1:15468890682:web:afaf79bdfc17a4d021c303"));
  } else {
    await Firebase.initializeApp();
  }
}
