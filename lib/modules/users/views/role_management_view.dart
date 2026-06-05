import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/app_constants.dart';
import '../controllers/user_controller.dart';

class RoleManagementView extends StatelessWidget {
  const RoleManagementView({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<UserController>();

    // Charge la liste au démarrage
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ctrl.fetchUsers();
    });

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
                if (ctrl.users.isEmpty) {
                  return Center(
                    child: Text(
                      'Aucun utilisateur trouvé',
                      style: TextStyle(color: kMuted, fontSize: 13),
                    ),
                  );
                }
                return Column(
                  children: [
                    // Barre de recherche
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Container(
                        height: 44,
                        decoration: BoxDecoration(
                          color: kBackground,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: kNavyBorder, width: 0.8),
                        ),
                        child: Row(
                          children: [
                            const SizedBox(width: 12),
                            Icon(Icons.search, color: kMuted, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                style: const TextStyle(
                                    color: kNavy, fontSize: 13),
                                decoration: InputDecoration(
                                  hintText: 'Rechercher un utilisateur...',
                                  hintStyle: TextStyle(
                                      color: kMuted, fontSize: 13),
                                  border: InputBorder.none,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 4),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '${ctrl.users.length} utilisateurs',
                          style: TextStyle(
                              color: kMuted,
                              fontSize: 11,
                              fontWeight: FontWeight.w500),
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: ctrl.users.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: 10),
                        itemBuilder: (_, i) {
                          final user = ctrl.users[i];
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: kBackground,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: kNavyBorder, width: 0.8),
                            ),
                            child: Row(
                              children: [
                                // Avatar initiales
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: user.role == 'ADMIN'
                                        ? const Color(0xFFE8F0FE)
                                        : kNavyLight,
                                  ),
                                  child: Center(
                                    child: Text(
                                      '${user.firstName.isNotEmpty ? user.firstName[0] : '?'}${user.lastName.isNotEmpty ? user.lastName[0] : ''}',
                                      style: TextStyle(
                                        color: user.role == 'ADMIN'
                                            ? const Color(0xFF1565C0)
                                            : kNavy,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),

                                // Nom + email
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${user.firstName} ${user.lastName}',
                                        style: const TextStyle(
                                          color: kNavy,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        user.email,
                                        style: TextStyle(
                                            color: kMuted, fontSize: 11),
                                      ),
                                    ],
                                  ),
                                ),

                                // Badge rôle + dropdown
                                Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.end,
                                  children: [
                                    _buildRoleBadge(user.role),
                                    const SizedBox(height: 6),
                                    DropdownButton<String>(
                                      value: user.role,
                                      underline: const SizedBox(),
                                      isDense: true,
                                      style: const TextStyle(
                                        color: kNavy,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                      ),
                                      items: const [
                                        DropdownMenuItem(
                                            value: 'CUSTOMER',
                                            child: Text('CUSTOMER')),
                                        DropdownMenuItem(
                                            value: 'ADMIN',
                                            child: Text('ADMIN')),
                                        DropdownMenuItem(
                                            value: 'MANAGER',
                                            child: Text('MANAGER')),
                                      ],
                                      onChanged: (newRole) {
                                        if (newRole != null) {
                                          ctrl.updateUserRole(
                                              user.id, newRole);
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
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
            onTap: () => Get.back(),
            child: const Icon(Icons.arrow_back,
                color: Colors.white, size: 22),
          ),
          const Expanded(
            child: Text(
              'Gestion des rôles',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 22),
        ],
      ),
    );
  }

  Widget _buildRoleBadge(String role) {
    Color bg;
    Color text;

    switch (role) {
      case 'ADMIN':
        bg = const Color(0xFFE8F0FE);
        text = const Color(0xFF1565C0);
        break;
      case 'MANAGER':
        bg = const Color(0xFFFAEEDA);
        text = const Color(0xFF854F0B);
        break;
      case 'CUSTOMER':
        bg = const Color(0xFFEAF3DE);
        text = const Color(0xFF3B6D11);
        break;
      default:
        bg = kNavyLight;
        text = kNavy;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        role,
        style: TextStyle(
          color: text,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}