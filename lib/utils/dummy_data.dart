import '../models/restaurant_model.dart';
import '../models/category_model.dart';

final List<Category> dummyCategories = [
  Category(name: "Burger", imageUrl: "assets/images/cat_burger.png"),
  Category(name: "Pizza", imageUrl: "assets/images/cat_pizza.png"),
  Category(name: "Kebap", imageUrl: "assets/images/cat_kebap.png"),
  Category(name: "Tatli", imageUrl: "assets/images/cat_dessert.png"),
  Category(name: "Deniz Ürünü", imageUrl: "assets/images/cat_seafood.png"),
];

final List<Restaurant> dummyRestaurants = [
  Restaurant(
    id: "python_admin_1",
    name: "Mugut Gelsin Ana Dükkan",
    imageUrl: "https://images.unsplash.com/photo-1551632811-561732d1e306?w=500",
    rating: "5.0",
    deliveryTime: "0-5 dk",
    category: "Admin",
    minOrderAmount: 50.0,
    isOpen: true,
    menu: [],
  ),
];
