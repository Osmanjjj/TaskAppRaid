import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/character_provider.dart';
import '../providers/auth_provider.dart';
import '../screens/character_creation_screen.dart';

/// Widget that ensures a character exists before allowing access to child widget
class CharacterGuard extends StatefulWidget {
  final Widget child;

  const CharacterGuard({
    super.key,
    required this.child,
  });

  @override
  State<CharacterGuard> createState() => _CharacterGuardState();
}

class _CharacterGuardState extends State<CharacterGuard> {
  bool _hasInitialized = false;

  @override
  void initState() {
    super.initState();
    _loadCharacter();
  }

  Future<void> _loadCharacter() async {
    if (_hasInitialized) return;
    
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final characterProvider = Provider.of<CharacterProvider>(context, listen: false);
    
    final userId = authProvider.user?.id;
    if (userId != null) {
      await characterProvider.loadCharacter(userId);
      _hasInitialized = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<CharacterProvider, AuthProvider>(
      builder: (context, characterProvider, authProvider, _) {
        // Re-load if user changes
        if (authProvider.user?.id != null && !_hasInitialized) {
          _loadCharacter();
        }
        
        // Loading state - キャラクターが既に存在する場合は子ウィジェットを表示
        if (characterProvider.isLoading && characterProvider.character == null) {
          return const Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('キャラクター情報を読み込み中...'),
                ],
              ),
            ),
          );
        }

        // Character exists - show child widget
        if (characterProvider.character != null) {
          return widget.child;
        }

        // No character - show creation screen
        return const CharacterCreationScreen();
      },
    );
  }
}