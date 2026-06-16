import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/app_constants.dart';
import '../controllers/user_controller.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<UserController>();

    return Scaffold(
      backgroundColor: kNavyLight,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: Obx(() {
                if (ctrl.isLoading.value) {
                  return const Center(
                    child: CircularProgressIndicator(color: kNavy),
                  );
                }
                return Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildAvatar(ctrl),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: 500,
                          child: Column(
                            children: [
                              _buildInfoCard(ctrl),
                              const SizedBox(height: 14),
                              _buildOrdersCard(), // ← Mes commandes
                              const SizedBox(height: 14),
                              _buildEditCard(ctrl),
                              const SizedBox(height: 14),
                              _buildPasswordCard(ctrl),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      color: kNavy,
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Get.offAllNamed('/home'),
            child: const Icon(Icons.arrow_back, color: Colors.white, size: 22),
          ),
          const Expanded(
            child: Text('Mon profil',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 22),
        ],
      ),
    );
  }

  Widget _buildAvatar(UserController ctrl) {
    return Column(
      children: [
        Container(
          width: 80, height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: kBackground,
            border: Border.all(color: kRed, width: 2),
          ),
          child: Center(
            child: Text(
              ctrl.user.value != null
                  ? '${ctrl.user.value!.firstName.isNotEmpty ? ctrl.user.value!.firstName[0] : ''}${ctrl.user.value!.lastName.isNotEmpty ? ctrl.user.value!.lastName[0] : ''}'.toUpperCase()
                  : '?',
              style: const TextStyle(
                  color: kNavy, fontSize: 28, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          ctrl.user.value != null
              ? '${ctrl.user.value!.firstName} ${ctrl.user.value!.lastName}'.trim()
              : 'Mon compte',
          style: const TextStyle(
              color: kNavy, fontSize: 20, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 3),
        Text('Membre FFLDA', style: TextStyle(color: kMuted, fontSize: 14)),
      ],
    );
  }

  Color _roleBg(String role) {
    switch (role) {
      case 'ADMIN':
      case 'SUPER_ADMIN': return const Color(0xFFE8F0FE);
      case 'MANAGER':     return const Color(0xFFFAEEDA);
      case 'CUSTOMER':    return const Color(0xFFEAF3DE);
      default:            return kNavyLight;
    }
  }

  Color _roleText(String role) {
    switch (role) {
      case 'ADMIN':
      case 'SUPER_ADMIN': return const Color(0xFF0C447C);
      case 'MANAGER':     return const Color(0xFF854F0B);
      case 'CUSTOMER':    return const Color(0xFF27500A);
      default:            return kNavy;
    }
  }

  // ── Mes commandes (visible pour tous) ──────────────────────────
  Widget _buildOrdersCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kNavyBorder, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.receipt_long_outlined, color: kRed, size: 18),
              SizedBox(width: 6),
              Text('Mes commandes',
                  style: TextStyle(
                      color: kNavy,
                      fontSize: 18,
                      fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: () => Get.toNamed('/orders'),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFEEF1F8),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: kNavy.withOpacity(0.1)),
              ),
              child: Row(
                children: const [
                  Icon(Icons.list_alt_outlined,
                      color: kNavy, size: 20),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Voir mes commandes',
                            style: TextStyle(
                                color: kNavy,
                                fontSize: 14,
                                fontWeight: FontWeight.w600)),
                        SizedBox(height: 2),
                        Text('Historique et suivi de livraison',
                            style: TextStyle(
                                color: kMuted, fontSize: 12)),
                      ],
                    ),
                  ),
                  Icon(Icons.arrow_forward_ios,
                      color: kMuted, size: 14),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(UserController ctrl) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kNavyBorder, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Obx(() {
            final role = ctrl.user.value?.role ?? '';
            return Row(
              children: [
                const Icon(Icons.info_outline, color: kRed, size: 18),
                const SizedBox(width: 6),
                const Text('Informations',
                    style: TextStyle(
                        color: kNavy,
                        fontSize: 18,
                        fontWeight: FontWeight.w700)),
                const Spacer(),
                if (role.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: _roleBg(role),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(role,
                        style: TextStyle(
                            color: _roleText(role),
                            fontSize: 12,
                            fontWeight: FontWeight.w700)),
                  ),
              ],
            );
          }),
          const SizedBox(height: 14),
          _buildInfoRow(Icons.email_outlined, 'Email',
              ctrl.user.value?.email ?? '—'),
          const Divider(height: 20, thickness: 0.5),
          _buildInfoRow(Icons.phone_outlined, 'Téléphone',
              ctrl.user.value?.phone?.isEmpty ?? true
                  ? 'Non renseigné'
                  : ctrl.user.value!.phone!),

          // ── SECTION ADMIN ──────────────────────────────────────────
          Obx(() {
            final role = ctrl.user.value?.role ?? '';
            if (role != 'ADMIN' &&
                role != 'SUPER_ADMIN' &&
                role != 'MANAGER') {
              return const SizedBox();
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(height: 24, thickness: 0.5),
                const Row(
                  children: [
                    Icon(Icons.admin_panel_settings_outlined,
                        color: kRed, size: 18),
                    SizedBox(width: 6),
                    Text('Administration',
                        style: TextStyle(
                            color: kNavy,
                            fontSize: 15,
                            fontWeight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 12),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 3.0,
                  children: [
                    _buildAdminBtn(
                      Icons.add_circle_outline,
                      'Ajouter un produit',
                      kRed,
                      const Color(0xFFFDE8E8),
                      () => Get.toNamed('/admin/products/add'),
                    ),
                    _buildAdminBtn(
                      Icons.shopping_bag_outlined,
                      'Gérer les produits',
                      kNavy,
                      const Color(0xFFEEF1F8),
                      () => Get.toNamed('/admin/products'),
                    ),
                    _buildAdminBtn(
                      Icons.category_outlined,
                      'Gérer catégories',
                      const Color(0xFF1D9E75),
                      const Color(0xFFE8F5ED),
                      () => Get.toNamed('/admin/categories/add'),
                    ),
                    _buildAdminBtn(
                      Icons.list_alt_outlined,
                      'Toutes commandes',
                      const Color(0xFFBA7517),
                      const Color(0xFFFAEEDA),
                      () => Get.toNamed('/orders'),
                    ),
                  ],
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildAdminBtn(
      IconData icon, String label, Color color, Color bg, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 6),
            Flexible(
              child: Text(label,
                  style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardTitle(IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, color: kRed, size: 18),
        const SizedBox(width: 6),
        Text(title,
            style: const TextStyle(
                color: kNavy, fontSize: 15, fontWeight: FontWeight.w700)),
      ],
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: kRed, size: 20),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(color: kMuted, fontSize: 12)),
            const SizedBox(height: 2),
            Text(value,
                style: const TextStyle(
                    color: kNavy,
                    fontSize: 15,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ],
    );
  }

  Widget _buildEditCard(UserController ctrl) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kNavyBorder, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCardTitle(Icons.edit_outlined, 'Modifier mes informations'),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildField('Prénom', Icons.person_outline,
                    ctrl.firstNameCtrl),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildField(
                    'Nom', Icons.person_outline, ctrl.lastNameCtrl),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildField('Téléphone', Icons.phone_outlined, ctrl.phoneCtrl),
          const SizedBox(height: 20),
          Obx(() => SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed:
                      ctrl.isLoading.value ? null : ctrl.updateProfile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kRed,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  child: ctrl.isLoading.value
                      ? const SizedBox(
                          width: 22, height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Text('METTRE À JOUR',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.5)),
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildPasswordCard(UserController ctrl) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kNavyBorder, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCardTitle(Icons.lock_outline, 'Changer mon mot de passe'),
          const SizedBox(height: 16),
          _buildPasswordField('Mot de passe actuel',
              ctrl.currentPasswordCtrl, ctrl.obscureCurrent),
          const SizedBox(height: 12),
          _buildPasswordField('Nouveau mot de passe',
              ctrl.newPasswordCtrl, ctrl.obscureNew),
          const SizedBox(height: 12),
          _buildPasswordField(
              'Confirmer', ctrl.confirmPasswordCtrl, ctrl.obscureConfirm),
          const SizedBox(height: 20),
          Obx(() => SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: ctrl.isLoadingPassword.value
                      ? null
                      : ctrl.updatePassword,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kNavy,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  child: ctrl.isLoadingPassword.value
                      ? const SizedBox(
                          width: 22, height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Text('CHANGER LE MOT DE PASSE',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1)),
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildField(
      String label, IconData icon, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                color: kNavy, fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Container(
          height: 50,
          decoration: BoxDecoration(
            color: kNavyLight,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: kNavyBorder, width: 0.8),
          ),
          child: Row(
            children: [
              const SizedBox(width: 12),
              Icon(icon, color: kMuted, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: controller,
                  style: const TextStyle(color: kNavy, fontSize: 14),
                  decoration: const InputDecoration(border: InputBorder.none),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPasswordField(String label,
      TextEditingController controller, RxBool obscure) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                color: kNavy, fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Obx(() => Container(
              height: 50,
              decoration: BoxDecoration(
                color: kNavyLight,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: kNavyBorder, width: 0.8),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 12),
                  const Icon(Icons.lock_outline, color: kMuted, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: controller,
                      obscureText: obscure.value,
                      style: const TextStyle(color: kNavy, fontSize: 14),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        hintText: '••••••••',
                        hintStyle: TextStyle(color: kMuted),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      obscure.value
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: kMuted, size: 20,
                    ),
                    onPressed: () => obscure.value = !obscure.value,
                  ),
                ],
              ),
            )),
      ],
    );
  }
}