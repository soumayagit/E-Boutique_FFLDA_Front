import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'app/app_pages.dart';
import 'package:flutter_stripe/flutter_stripe.dart'; // ← ajout
import 'package:google_fonts/google_fonts.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
//  Stripe.publishableKey = 'pk_test_51Tku0HDonmrfcXrQ88JnGmmcmauRXnbeKONF0Ld8Zm6lQBZ5LuqyVUZLySWwdU44JrRizxFUhTkV2ywRlPeUSInT00Viy0bFPq'; 
 // await Stripe.instance.applySettings();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      splitScreenMode: true,
      useInheritedMediaQuery: true,
      builder: (context, child) {
        return GetMaterialApp(
          theme: ThemeData(
        textTheme: GoogleFonts.interTextTheme(), 
      ),
          title: 'E-Boutique-FFLDA',
          debugShowCheckedModeBanner: false,
          initialRoute: AppPages.initial,
          getPages: AppPages.routes,
          builder: (context, widget) {
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaleFactor: 1.0),
              child: widget!,
            );
          },
        );
      },
    );
  }
}