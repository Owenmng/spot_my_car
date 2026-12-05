// Fichier: lib/auth_gate.dart
import 'package:spot_my_car/l10n/i18n.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spot_my_car/login_screen.dart';
import 'package:spot_my_car/services/notification_service.dart';
import 'package:spot_my_car/profile_setup_screen.dart';
import 'package:spot_my_car/home_screen.dart';
import 'package:spot_my_car/widgets/loading_animation_widget.dart';
import 'package:spot_my_car/services/remote_config_service.dart';
import 'package:spot_my_car/screens/system_screens.dart';
import 'package:spot_my_car/screens/verify_email_screen.dart';

/// Compte de test donné à Google Play pour l'examen de l'appli : il ne peut pas recevoir de code par e-mail.
const _reviewerEmail = 'reviewer@spotmycar.app';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  @override
  void initState() {
    super.initState();
    // Dès le premier démarrage : demande d'autorisation des notifications.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool('notif_permission_asked') == true) return;
      await prefs.setBool('notif_permission_asked', true);
      await Future.delayed(const Duration(milliseconds: 600));
      await NotificationService.instance.requestPermission();
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: RemoteConfig.instance,
      builder: (context, _) {
        final rc = RemoteConfig.instance;
        if (rc.maintenance) return const MaintenanceScreen();
        if (rc.mustUpdate) return const UpdateRequiredScreen();
        return _gate();
      },
    );
  }

  Widget _gate() {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        
        // Si l'utilisateur n'est pas connecté -> OK, on ne touche pas
        if (!authSnapshot.hasData) {
          return const LoginScreen();
        }

        // L'utilisateur est connecté. On surveille son document en temps réel.
        return StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance.collection('users').doc(authSnapshot.data!.uid).snapshots(),
          builder: (context, userDocSnapshot) {
            
            // Pendant qu'on attend la première donnée du stream -> OK, on ne touche pas
            if (userDocSnapshot.connectionState == ConnectionState.waiting) {
              return LoadingAnimationWidget(loadingMessage: tr('Connexion…'));
            }

            // Si on a une erreur -> OK, on ne touche pas
            if (userDocSnapshot.hasError) {
              return LoadingAnimationWidget(loadingMessage: tr('Reconnexion en cours…'));
            }

            // Nouveau compte : l'adresse e-mail doit d'abord être confirmée par un code.
            final data = userDocSnapshot.data?.data() as Map<String, dynamic>?;
            if (data != null &&
                data['emailCodeRequired'] == true &&
                data['emailCodeVerified'] != true &&
                authSnapshot.data!.email != _reviewerEmail &&
                RemoteConfig.instance.feature('emailVerification')) {
              return const VerifyEmailScreen();
            }

            // Si le document n'existe pas ou si le profil n'est pas complet -> OK, on ne touche pas
            if (!userDocSnapshot.hasData || !userDocSnapshot.data!.exists || (data?['profileCompleted'] != true)) {
              return const ProfileSetupScreen();
            }
            
            // ==========================================================
            // 2. MODIFICATION CLÉ
            // Le profil est complet, au lieu d'aller directement au garage,
            // on passe par notre écran de chargement de données.
            // ==========================================================
            return const HomeScreen();
          },
        );
      },
    );
  }
}