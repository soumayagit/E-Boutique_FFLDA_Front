import 'package:get/get.dart';
import '../modules/auth/binding/auth_binding.dart';
import '../modules/auth/views/login_view.dart';
import '../modules/auth/views/register_view.dart';
import '../modules/auth/views/forgot_password_view.dart';
import '../modules/users/bindings/user_binding.dart';
import '../modules/users/views/profile_view.dart';
import '../modules/users/views/role_management_view.dart';
import '../modules/home/views/home_view.dart';
import '../modules/home/bindings/home_binding.dart';
import '../modules/catalog/views/catalog_page.dart';
import '../modules/catalog/bindings/catalog_binding.dart';
import '../modules/catalog/views/products_page.dart';
import '../modules/catalog/bindings/product_binding.dart';
import '../modules/catalog/views/add_product_page.dart';
import '../modules/catalog/bindings/add_product_binding.dart';
import '../modules/catalog/views/add_category_page.dart';
import '../modules/catalog/bindings/add_category_binding.dart';
import '../modules/cart/views/cart_page.dart';
import '../modules/cart/bindings/cart_binding.dart';
import '../modules/orders/views/checkout_page.dart';
import '../modules/orders/bindings/checkout_binding.dart';
import '../modules/orders/views/orders_page.dart';
import '../modules/payment/views/payment_view.dart';        // ← ajout
import '../modules/payment/bindings/payment_binding.dart';  // ← ajout
import '../modules/payment/views/payment_success_view.dart';
import '../modules/payment/views/paypal_login_view.dart';
import '../modules/payment/views/paypal_confirm_view.dart';
import '../modules/payment/views/payment_cancel_view.dart';
import '../modules/wishlist/views/wishlist_page.dart';
import '../modules/promo/views/promo_page.dart';
import '../modules/promo/bindings/promo_binding.dart';
import '../modules/catalog/views/manage_products_page.dart';
import '../modules/catalog/views/add_category_page.dart';

abstract class AppPages {
  static const initial = '/home';

  static final routes = [
    GetPage(
      name: '/login',
      page: () => const LoginView(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: '/register',
      page: () => const RegisterView(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: '/home',
      page: () => const HomeView(),
      bindings: [HomeBinding(), UserBinding()],
    ),
    GetPage(
      name: '/profile',
      page: () => const ProfileView(),
      binding: UserBinding(),
    ),
    GetPage(
      name: '/forgot-password',
      page: () => const ForgotPasswordView(),
    ),
    GetPage(
      name: '/admin/roles',
      page: () => const RoleManagementView(),
      binding: UserBinding(),
    ),
    GetPage(
      name: '/catalogue',
      page: () => const CatalogPage(),
      binding: CatalogBinding(),
    ),
    GetPage(
      name: '/products',
      page: () => const ProductsPage(),
      binding: ProductBinding(),
    ),
    GetPage(
      name: '/admin/products/add',
      page: () => const AddProductPage(),
      binding: AddProductBinding(),
    ),
    GetPage(
      name: '/admin/categories/add',
      page: () => const AddCategoryPage(),
      binding: AddCategoryBinding(),
    ),
    GetPage(
      name: '/cart',
      page: () => const CartPage(),
      binding: CartBinding(),
    ),
    GetPage(
      name: '/checkout',
      page: () => const CheckoutPage(),
      binding: CheckoutBinding(),
    ),
    GetPage(
  name: '/orders',
  page: () => const OrdersPage(),
),
    GetPage(                                   // ← ajout
      name: '/payment',
      page: () => const PaymentView(),
      binding: PaymentBinding(),
    ),
    GetPage(
  name: '/payment-success',
  page: () => const PaymentSuccessView(),
),

// Dans la liste routes :
GetPage(
  name: '/paypal-login',
  page: () => const PaypalLoginView(),
),
GetPage(
  name: '/paypal-confirm',
  page: () => const PaypalConfirmView(),
),
GetPage(
  name: '/payment-cancel',
  page: () => const PaymentCancelView(),
),
GetPage(
  name: '/wishlist',
  page: () => WishlistPage(), // ← sans const
),
GetPage(
  name:    '/admin/promo',
  page:    () => PromoPage(),
  binding: PromoBinding(),
),
GetPage(
  name: '/admin/products',
  page: () => const ManageProductsPage(),
),
GetPage(
  name: '/admin/categories',
  page: () => const AddCategoryPage(),
  binding: AddCategoryBinding(),   // ← ajouté
),
  ];
}