// lib/main.dart
import 'package:flutter/material.dart';
import 'screens/products_screen.dart';
import 'screens/product_detail_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class Routes {
  static const String home = '/';
  static const String productDetail = '/product';
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DummyJSON Shop',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.teal,
        scaffoldBackgroundColor: Colors.grey[50],
        appBarTheme: const AppBarTheme(
          elevation: 0,
          centerTitle: true,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        ),
      ),
      initialRoute: Routes.home,
      // Routes básicos
      routes: {
        Routes.home: (_) => const ProductsScreen(),
      },
      // Manejo dinámico para abrir product detail con argumentos (productId)
      onGenerateRoute: (RouteSettings settings) {
        if (settings.name == Routes.productDetail) {
          final args = settings.arguments;
          if (args is int) {
            return MaterialPageRoute(
              builder: (_) => ProductDetailScreen(productId: args),
              settings: settings,
            );
          } else {
            // Si no llega un id válido, mostramos una pantalla de error simple
            return MaterialPageRoute(
              builder: (_) => Scaffold(
                appBar: AppBar(title: const Text('Error')),
                body: const Center(child: Text('Product ID inválido')),
              ),
              settings: settings,
            );
          }
        }

        // Fallback: ruta no encontrada
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(title: const Text('No encontrado')),
            body: const Center(child: Text('Ruta no encontrada')),
          ),
          settings: settings,
        );
      },
    );
  }
}
