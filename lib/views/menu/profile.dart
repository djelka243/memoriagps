import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../../controllers/userController.dart';
import '../../utils.dart';
import '../login.dart';

class Profile extends StatefulWidget {
  const Profile({super.key});

  @override
  State<Profile> createState() => _ProfileState();
}

class _ProfileState extends State<Profile> {
  final _formKey = GlobalKey<FormState>();
  final _nomController = TextEditingController();
  final _prenomController = TextEditingController();
  final _postnomController = TextEditingController();
  final _telephoneController = TextEditingController();
  final _dateController = TextEditingController();
  String _genre = 'Masculin';

  // Password controllers
  final _currentPwdController = TextEditingController();
  final _newPwdController = TextEditingController();
  final _confirmPwdController = TextEditingController();

  bool _isSavingProfile = false;
  bool _isChangingPassword = false;
  bool _isUploadingPhoto = false;
  bool _obscureCurrentPwd = true;
  bool _obscureNewPwd = true;
  bool _obscureConfirmPwd = true;

  final ImagePicker _picker = ImagePicker();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final userCtrl = Provider.of<UserController>(context, listen: false);
    final user = userCtrl.user;
    _nomController.text = user.nom ?? '';
    _prenomController.text = user.prenom ?? '';
    _postnomController.text = user.postnom ?? '';
    _telephoneController.text = user.telephone ?? '';
    _dateController.text = user.date ?? '';
    if (user.genre != null && user.genre!.isNotEmpty) _genre = user.genre!;
  }

  @override
  void dispose() {
    _nomController.dispose();
    _prenomController.dispose();
    _postnomController.dispose();
    _telephoneController.dispose();
    _dateController.dispose();
    _currentPwdController.dispose();
    _newPwdController.dispose();
    _confirmPwdController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final initial = DateTime.tryParse(_dateController.text) ?? DateTime(now.year - 20);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1900),
      lastDate: now,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: Theme.of(context).primaryColor,
              onPrimary: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _dateController.text = '${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}';
      });
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSavingProfile = true);
    final updates = {
      'nom': _nomController.text.trim(),
      'prenom': _prenomController.text.trim(),
      'postnom': _postnomController.text.trim(),
      'telephone': _telephoneController.text.trim(),
      'date': _dateController.text.trim(),
      'genre': _genre,
    };

    final userCtrl = Provider.of<UserController>(context, listen: false);
    try {
      await userCtrl.updateProfile(updates);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: const [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 8),
                Text('Profil mis à jour avec succès'),
              ],
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } catch (e) {
      if (mounted) Utils.afficherSnack(context, 'Erreur : ${e.toString()}', Colors.red);
    } finally {
      if (mounted) setState(() => _isSavingProfile = false);
    }
  }

  Future<void> _changePassword() async {
    final current = _currentPwdController.text;
    final n = _newPwdController.text;
    final c = _confirmPwdController.text;
    if (n != c) {
      Utils.afficherSnack(context, 'La confirmation ne correspond pas', Colors.red);
      return;
    }
    if (n.length < 6) {
      Utils.afficherSnack(context, 'Le nouveau mot de passe doit contenir au moins 6 caractères', Colors.red);
      return;
    }
    setState(() => _isChangingPassword = true);
    final userCtrl = Provider.of<UserController>(context, listen: false);
    try {
      await userCtrl.changePassword(current, n);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: const [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 8),
                Text('Mot de passe changé avec succès'),
              ],
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
        _currentPwdController.clear();
        _newPwdController.clear();
        _confirmPwdController.clear();
      }
    } catch (e) {
      if (mounted) Utils.afficherSnack(context, 'Erreur : ${e.toString()}', Colors.red);
    } finally {
      if (mounted) setState(() => _isChangingPassword = false);
    }
  }


  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.logout, color: Colors.red[400]),
            const SizedBox(width: 12),
            const Text('Déconnexion'),
          ],
        ),
        content: const Text('Êtes-vous sûr de vouloir vous déconnecter ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Déconnexion', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final userCtrl = Provider.of<UserController>(context, listen: false);
      await userCtrl.logOut();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (c) => Signin()),
            (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<UserController>(context).user;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
          title: Text('Profil', style: TextStyle(fontWeight: FontWeight.bold),),
              backgroundColor: Colors.white,
      ),
      body: CustomScrollView(
        slivers: [
          // AppBar avec header élégant
          SliverAppBar(
            elevation: 0,
            backgroundColor: Colors.white,
          ),

          // Contenu
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(left:16.0, right: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Carte informations personnelles
                  _buildSectionCard(
                    title: 'Informations personnelles',
                    icon: Icons.person_outline,
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          _buildModernTextField(
                            controller: _prenomController,
                            label: 'Prénom',
                            icon: Icons.person,
                            validator: (v) => (v == null || v.isEmpty) ? 'Prénom requis' : null,
                          ),
                          const SizedBox(height: 16),
                          _buildModernTextField(
                            controller: _nomController,
                            label: 'Nom',
                            icon: Icons.person,
                            validator: (v) => (v == null || v.isEmpty) ? 'Nom requis' : null,
                          ),
                          const SizedBox(height: 16),
                          _buildModernTextField(
                            controller: _postnomController,
                            label: 'Postnom (optionnel)',
                            icon: Icons.person,
                          ),
                          const SizedBox(height: 16),
                          _buildModernTextField(
                            controller: _dateController,
                            label: 'Date de naissance',
                            icon: Icons.calendar_today,
                            readOnly: true,
                            onTap: _pickDate,
                          ),
                          const SizedBox(height: 16),
                          _buildGenderSelector(),
                          const SizedBox(height: 16),
                          _buildModernTextField(
                            controller: _telephoneController,
                            label: 'Téléphone',
                            icon: Icons.phone,
                            keyboardType: TextInputType.phone,
                          ),

                          const SizedBox(height: 24),
                          _isSavingProfile
                              ? const CircularProgressIndicator()
                              : SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: _saveProfile,
                              icon: const Icon(Icons.save),
                              label: const Text('Enregistrer les modifications'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Color(0xFF3f5ff2),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Carte changement de mot de passe
                  _buildSectionCard(
                    title: 'Sécurité',
                    icon: Icons.lock_outline,
                    child: Column(
                      children: [
                        _buildModernTextField(
                          controller: _currentPwdController,
                          label: 'Mot de passe actuel',
                          icon: Icons.lock,
                          obscureText: _obscureCurrentPwd,
                          suffixIcon: IconButton(
                            icon: Icon(_obscureCurrentPwd ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                            onPressed: () => setState(() => _obscureCurrentPwd = !_obscureCurrentPwd),
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildModernTextField(
                          controller: _newPwdController,
                          label: 'Nouveau mot de passe',
                          icon: Icons.lock_reset,
                          obscureText: _obscureNewPwd,
                          suffixIcon: IconButton(
                            icon: Icon(_obscureNewPwd ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                            onPressed: () => setState(() => _obscureNewPwd = !_obscureNewPwd),
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildModernTextField(
                          controller: _confirmPwdController,
                          label: 'Confirmer le mot de passe',
                          icon: Icons.lock_reset,
                          obscureText: _obscureConfirmPwd,
                          suffixIcon: IconButton(
                            icon: Icon(_obscureConfirmPwd ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                            onPressed: () => setState(() => _obscureConfirmPwd = !_obscureConfirmPwd),
                          ),
                        ),
                        const SizedBox(height: 24),
                        _isChangingPassword
                            ? const CircularProgressIndicator()
                            : SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _changePassword,
                            icon: const Icon(Icons.vpn_key),
                            label: const Text('Changer le mot de passe'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Color(0xFF3f5ff2),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Carte À propos
                  _buildSectionCard(
                    title: 'À propos',
                    icon: Icons.info_outline,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildInfoRow(Icons.app_settings_alt, 'Version', '1.0.0'),
                        const SizedBox(height: 12),
                        _buildInfoRow(Icons.description, 'Description', 'Application de gestion et cartographie'),
                        const SizedBox(height: 12),
                        _buildInfoRow(Icons.language, 'Site web du concepteur', 'jessydjonga.site'),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Bouton de déconnexion
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _logout,
                      icon: const Icon(Icons.logout),
                      label: const Text('Se déconnecter'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red, width: 2),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Color(0xFF3f5ff2).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: Color(0xFF3f5ff2), size: 20),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            child,
          ],
        ),
      ),
    );
  }

  Widget _buildModernTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool readOnly = false,
    bool obscureText = false,
    VoidCallback? onTap,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    Widget? suffixIcon,
  }) {
    return TextFormField(
      controller: controller,
      readOnly: readOnly,
      obscureText: obscureText,
      onTap: onTap,
      validator: validator,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: Colors.grey[600]),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: Colors.grey[50],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Theme.of(context).primaryColor, width: 2),
        ),
      ),
    );
  }

  Widget _buildGenderSelector() {
    return Row(
      children: [
        Expanded(child: _buildGenderChip('Masculin', Icons.male)),
        const SizedBox(width: 12),
        Expanded(child: _buildGenderChip('Féminin', Icons.female)),
      ],
    );
  }

  Widget _buildGenderChip(String value, IconData icon) {
    final isSelected = _genre == value;
    return InkWell(
      onTap: () => setState(() => _genre = value),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? Colors.black : Colors.grey[50],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? Colors.black : Colors.grey[300]!,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.white : Colors.grey[600],
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.grey[700],
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.grey[600]),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ],
    );
  }
}