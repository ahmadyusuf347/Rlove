import 'package:firebase_core/firebase_core.dart';

// ISI 4 nilai ini dari Firebase Console (lihat petunjuk), lalu commit.
const firebaseOptions = FirebaseOptions(
  apiKey:
      'AIzaSyC-QuHtRAC51fNLZf5qW7sMXrIthvxdXys', // google-services.json -> client[0].api_key[0].current_key
  appId:
      '1:374583794164:android:c7b98fbbb14dc158f941a1', // google-services.json -> client[0].client_info.mobilesdk_app_id
  messagingSenderId:
      '374583794164', // google-services.json -> project_info.project_number
  projectId: 'rlove-7bd2e', // google-services.json -> project_info.project_id
);
