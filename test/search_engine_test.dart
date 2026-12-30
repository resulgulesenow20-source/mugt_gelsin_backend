import 'package:flutter_test/flutter_test.dart';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/models/top_category_model.dart';
import 'package:mugut_gelsin/utils/search_engine.dart';

void main() {
  final restaurants = [
    Restaurant(
      id: 'r1',
      name: 'Damak Döner',
      imageUrl: '',
      rating: '4.9',
      deliveryTime: '20-30 min',
      category: 'Döner & Kebap',
      minOrderAmount: 20,
      isOpen: true,
      menu: [
        Food(
          id: 'f1',
          name: 'Etli Lawaş Döner',
          description: 'Ýumşak lawaşda sygyr etli döner',
          price: 35,
          imageUrl: '',
          category: 'Döner',
        ),
        Food(
          id: 'f2',
          name: 'Tawukly Şaşlyk',
          description: 'Közde bişirilen tawuk şaşlyk',
          price: 45,
          imageUrl: '',
          category: 'Şaşlyk',
        ),
      ],
    ),
    Restaurant(
      id: 'r2',
      name: 'Gara Altyn Pizza',
      imageUrl: '',
      rating: '4.6',
      deliveryTime: '30-40 min',
      category: 'Pizza',
      minOrderAmount: 30,
      isOpen: true,
      menu: [
        Food(
          id: 'f3',
          name: 'Peperoni Pizza',
          description: 'Mozzarella peýnirli pizza',
          price: 60,
          imageUrl: '',
          category: 'Pizza',
        ),
        Food(
          id: 'f4',
          name: 'Pizza Etli',
          description: 'Et we burçly pizza',
          price: 65,
          imageUrl: '',
          category: 'Pizza',
        ),
      ],
    ),
    Restaurant(
      id: 'r3',
      name: 'Süýji Älem',
      imageUrl: '',
      rating: '4.8',
      deliveryTime: '25-35 min',
      category: 'Süýjülikler',
      minOrderAmount: 25,
      isOpen: false,
      menu: [
        Food(
          id: 'f5',
          name: 'Şokoladly Tort',
          description: 'Täze şokoladly tort',
          price: 50,
          imageUrl: '',
          category: 'Süýjülikler',
        ),
      ],
    ),
  ];

  group('SearchEngine', () {
    test('normalizes Turkmen and Russian Cyrillic inputs', () {
      final donerRes = SearchEngine.search(restaurants: restaurants, rawQuery: 'донер');
      expect(donerRes.restaurants.map((e) => e.restaurant.id), contains('r1'));
      expect(donerRes.foods.map((e) => e.item.food.id), contains('f1'));

      final pizzaRes = SearchEngine.search(restaurants: restaurants, rawQuery: 'пицца');
      expect(pizzaRes.restaurants.map((e) => e.restaurant.id), contains('r2'));
      expect(pizzaRes.foods.length, greaterThanOrEqualTo(2));
    });

    test('matches multi-word queries regardless of word order', () {
      final res = SearchEngine.search(restaurants: restaurants, rawQuery: 'etli pizza');
      expect(res.foods, isNotEmpty);
      expect(res.foods.first.item.food.id, equals('f4'));
    });

    test('tolerates minor typos', () {
      final res = SearchEngine.search(restaurants: restaurants, rawQuery: 'peperni');
      expect(res.foods.map((e) => e.item.food.id), contains('f3'));
    });

    test('prefers restaurants first when direct restaurant name matches', () {
      final res = SearchEngine.search(restaurants: restaurants, rawQuery: 'Damak');
      expect(res.preferRestaurantsFirst, isTrue);
      expect(res.restaurants.first.restaurant.id, equals('r1'));
    });

    test('handles synonyms across Turkmen/Turkish/Russian', () {
      final dessertRes = SearchEngine.search(restaurants: restaurants, rawQuery: 'десерт');
      expect(dessertRes.restaurants.map((e) => e.restaurant.id), contains('r3'));
    });

    test('extractPopularTags filters out categories with zero region matches and ignores Genel', () {
      final topCats = [
        TopCategory(id: 'c1', title: 'Pizza', imageUrl: 'https://x/p.png', targetCategory: 'Pizza', order: 1, isActive: true),
        TopCategory(id: 'c2', title: 'Suşi', imageUrl: 'https://x/s.png', targetCategory: 'Suşi', order: 2, isActive: true),
      ];
      final tags = SearchEngine.extractPopularTags(restaurants: restaurants, topCategories: topCats);
      expect(tags.any((t) => t.query == 'Pizza'), isTrue);
      expect(tags.any((t) => t.query == 'Suşi'), isFalse);
      expect(tags.any((t) => t.label.toLowerCase() == 'genel'), isFalse);
    });

    test('displayRestaurantCategory infers menu categories when restaurant category is Genel', () {
      final genelRes = Restaurant(
        id: 'r4',
        name: 'Zemin Kafe',
        imageUrl: '',
        rating: '0',
        deliveryTime: '30-45 min',
        category: 'Genel',
        minOrderAmount: 20,
        menu: [
          Food(id: 'f10', name: 'Şorpa', description: '', price: 25, imageUrl: '', category: 'Şorpa'),
          Food(id: 'f11', name: 'Döner', description: '', price: 30, imageUrl: '', category: 'Döner'),
        ],
      );
      expect(SearchEngine.displayRestaurantCategory(genelRes, 'TM'), equals('Şorpa • Döner'));
    });

    test('extractFeaturedFoods returns only open in-stock dishes', () {
      final featured = SearchEngine.extractFeaturedFoods(restaurants: restaurants);
      expect(featured, isNotEmpty);
      expect(featured.every((f) => f.restaurantIsOpen), isTrue);
    });
  });
}
