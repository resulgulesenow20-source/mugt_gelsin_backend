import 'dart:math';
import 'package:mugut_gelsin/models/restaurant_model.dart';
import 'package:mugut_gelsin/models/top_category_model.dart';

class PopularSearchTag {
  final String label;
  final String query;
  final int matchCount;
  final String? imageUrl;

  const PopularSearchTag({
    required this.label,
    required this.query,
    required this.matchCount,
    this.imageUrl,
  });
}

class ScoredRestaurant {
  final Restaurant restaurant;
  final double score;
  final int matchedFoodCount;
  final bool directNameOrCategoryMatch;

  const ScoredRestaurant({
    required this.restaurant,
    required this.score,
    required this.matchedFoodCount,
    required this.directNameOrCategoryMatch,
  });
}

class ScoredFood {
  final FoodWithRestaurant item;
  final double score;

  const ScoredFood({
    required this.item,
    required this.score,
  });
}

class SearchResultBundle {
  final List<ScoredRestaurant> restaurants;
  final List<ScoredFood> foods;
  final bool preferRestaurantsFirst;

  const SearchResultBundle({
    required this.restaurants,
    required this.foods,
    required this.preferRestaurantsFirst,
  });
}

/// Multi-language, synonym-aware, typo-tolerant food & restaurant search engine.
class SearchEngine {
  static final RegExp _multiSpaceRegex = RegExp(r'\s+');
  static final RegExp _splitPunctuationRegex = RegExp(r'[^a-z0-9]+');

  static const Map<String, String> _charMap = {
    // Turkmen & Turkish diacritics
    'ä': 'a',
    'à': 'a',
    'á': 'a',
    'â': 'a',
    'ç': 'c',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ğ': 'g',
    'ı': 'i',
    'î': 'i',
    'ï': 'i',
    'ň': 'n',
    'ñ': 'n',
    'ö': 'o',
    'ô': 'o',
    'ş': 's',
    'ü': 'u',
    'û': 'u',
    'ý': 'y',
    'ž': 'z',
    'w': 'v',
    // Russian Cyrillic -> Latin
    'а': 'a',
    'б': 'b',
    'в': 'v',
    'г': 'g',
    'д': 'd',
    'е': 'e',
    'ё': 'e',
    'ж': 'z',
    'з': 'z',
    'и': 'i',
    'й': 'i',
    'к': 'k',
    'л': 'l',
    'м': 'm',
    'н': 'n',
    'о': 'o',
    'п': 'p',
    'р': 'r',
    'с': 's',
    'т': 't',
    'у': 'u',
    'ф': 'f',
    'х': 'h',
    'ц': 'c',
    'ч': 'c',
    'ш': 's',
    'щ': 's',
    'ъ': '',
    'ы': 'y',
    'ь': '',
    'э': 'e',
    'ю': 'yu',
    'я': 'ya',
  };

  static const List<List<String>> _synonymGroups = [
    ['pizza', 'piza', 'pitsa', 'picca', 'margarita', 'peperoni', 'pepperoni'],
    ['doner', 'shawarma', 'savurma', 'lavas', 'lawas', 'durum', 'tandir'],
    ['burger', 'gamburger', 'hamburger', 'cheeseburger', 'cizburger', 'ciz'],
    ['saslyk', 'shashlyk', 'shashlik', 'kebap', 'kebab', 'mangal', 'izgara', 'lule'],
    ['tavuk', 'tovuk', 'chicken', 'kurica', 'kuriny', 'naggets', 'nuggets', 'kriliski'],
    ['et', 'etli', 'govyadina', 'myaso', 'beef', 'steak', 'steyk', 'bonfile'],
    ['corba', 'sorpa', 'sup', 'mercimek', 'ezogelin', 'iskembe'],
    ['suyji', 'suyjilik', 'tatli', 'desert', 'tort', 'cake', 'piroznoe', 'baklava', 'ekler', 'cheesecake'],
    ['icgi', 'icecek', 'drink', 'napitok', 'napitki', 'suv', 'sok', 'sire', 'kola', 'cola', 'pepsi', 'fanta', 'ayran'],
    ['kofe', 'coffee', 'cay', 'cai', 'latte', 'kapucino', 'cappuccino', 'espresso', 'amerikano'],
    ['susi', 'sushi', 'roll', 'rolly', 'set', 'filadelfiya', 'kaliforniya'],
    ['manty', 'manti', 'somsa', 'samsa', 'borek', 'gutap', 'pelmeni', 'vareniki', 'fici'],
    ['pide', 'lahmacun', 'lahmadzun', 'hacapuri'],
    ['fri', 'kartofel', 'kartoska', 'fries'],
    ['salat', 'salata', 'sezar', 'caesar', 'greceski'],
    ['palav', 'palov', 'plov'],
    ['mugt', 'bepul', 'bedava', 'ucretsiz', 'besplatno', 'besplatnaya'],
  ];

  static final Map<String, Set<String>> _synonymIndex = _buildSynonymIndex();

  static Map<String, Set<String>> _buildSynonymIndex() {
    final map = <String, Set<String>>{};
    for (final group in _synonymGroups) {
      final normGroup = group.map(normalize).toSet();
      for (final term in normGroup) {
        map.putIfAbsent(term, () => <String>{}).addAll(normGroup);
      }
    }
    return map;
  }

  /// Normalizes Turkmen, Turkish, Russian Cyrillic, and common phonetic clusters into ASCII lowercase.
  static String normalize(String input) {
    if (input.isEmpty) return '';
    final lower = input.toLowerCase().trim();
    final buffer = StringBuffer();
    for (int i = 0; i < lower.length; i++) {
      final ch = lower[i];
      buffer.write(_charMap[ch] ?? ch);
    }
    String result = buffer.toString();
    result = result
        .replaceAll('sh', 's')
        .replaceAll('ch', 'c')
        .replaceAll('zh', 'z')
        .replaceAll('ts', 'c')
        .replaceAll('ph', 'f')
        .replaceAll('q', 'k')
        .replaceAll('askabat', 'asgabat')
        .replaceAll(_multiSpaceRegex, ' ')
        .trim();
    return result;
  }

  static List<String> _tokenize(String normalized) {
    if (normalized.isEmpty) return const [];
    return normalized
        .split(_splitPunctuationRegex)
        .where((t) => t.isNotEmpty)
        .toList();
  }

  static Set<String> _expandToken(String token) {
    final expanded = <String>{token};
    final exact = _synonymIndex[token];
    if (exact != null) {
      expanded.addAll(exact);
    }
    if (token.length >= 3) {
      for (final entry in _synonymIndex.entries) {
        if (entry.key.startsWith(token)) {
          expanded.addAll(entry.value);
        }
      }
    }
    return expanded;
  }

  static int _levenshtein(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;

    final prev = List<int>.generate(b.length + 1, (j) => j);
    final curr = List<int>.filled(b.length + 1, 0);

    for (int i = 1; i <= a.length; i++) {
      curr[0] = i;
      for (int j = 1; j <= b.length; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        curr[j] = min(min(curr[j - 1] + 1, prev[j] + 1), prev[j - 1] + cost);
      }
      for (int j = 0; j <= b.length; j++) {
        prev[j] = curr[j];
      }
    }
    return prev[b.length];
  }

  /// Scores how strongly [variants] of a query token match [fieldNormalized] / [fieldWords].
  /// Returns 0 if no match.
  static double _tokenFieldScore({
    required String rawToken,
    required Set<String> variants,
    required String fieldNormalized,
    required List<String> fieldWords,
    bool allowFuzzy = true,
  }) {
    if (fieldNormalized.isEmpty) return 0;

    if (fieldNormalized == rawToken) return 1.0;
    for (final w in fieldWords) {
      if (w == rawToken) return 0.95;
    }
    if (fieldNormalized.startsWith(rawToken)) return 0.88;
    for (final w in fieldWords) {
      if (w.startsWith(rawToken)) return 0.80;
    }
    if (fieldNormalized.contains(rawToken)) return 0.65;

    // Synonym match
    for (final alt in variants) {
      if (alt == rawToken) continue;
      for (final w in fieldWords) {
        if (w == alt) return 0.72;
        if (w.startsWith(alt)) return 0.64;
      }
      if (fieldNormalized.contains(alt)) return 0.54;
    }

    // Typo tolerance against words
    if (allowFuzzy && rawToken.length >= 4) {
      final int maxDist = rawToken.length >= 7 ? 2 : 1;
      for (final w in fieldWords) {
        if ((w.length - rawToken.length).abs() > maxDist) continue;
        final dist = _levenshtein(rawToken, w);
        if (dist <= maxDist) {
          return dist == 1 ? 0.45 : 0.32;
        }
      }
    }
    return 0;
  }

  static SearchResultBundle search({
    required List<Restaurant> restaurants,
    required String rawQuery,
  }) {
    final normQuery = normalize(rawQuery);
    final queryTokens = _tokenize(normQuery);

    if (queryTokens.isEmpty) {
      return const SearchResultBundle(
        restaurants: [],
        foods: [],
        preferRestaurantsFirst: true,
      );
    }

    final expandedTokens = queryTokens.map(_expandToken).toList();
    final List<ScoredRestaurant> scoredRestaurants = [];
    final List<ScoredFood> scoredFoods = [];

    for (final res in restaurants) {
      final resNameNorm = normalize(res.name);
      final resNameWords = _tokenize(resNameNorm);
      final resCatNorm = normalize(res.category);
      final resCatWords = _tokenize(resCatNorm);
      final resLocNorm = normalize('${res.city} ${res.address}');
      final resLocWords = _tokenize(resLocNorm);

      // Check restaurant-level direct score across all query tokens
      bool allTokensMatchResDirectly = true;
      double directResScore = 0;
      double directNameOnlyScore = 0;

      for (int i = 0; i < queryTokens.length; i++) {
        final t = queryTokens[i];
        final variants = expandedTokens[i];

        final nameScore = _tokenFieldScore(
          rawToken: t,
          variants: variants,
          fieldNormalized: resNameNorm,
          fieldWords: resNameWords,
        );
        final catScore = _tokenFieldScore(
          rawToken: t,
          variants: variants,
          fieldNormalized: resCatNorm,
          fieldWords: resCatWords,
        );
        final locScore = _tokenFieldScore(
          rawToken: t,
          variants: variants,
          fieldNormalized: resLocNorm,
          fieldWords: resLocWords,
          allowFuzzy: false,
        );

        final bestTokenScore = max(nameScore * 110, max(catScore * 65, locScore * 30));
        if (bestTokenScore <= 0) {
          allTokensMatchResDirectly = false;
        } else {
          directResScore += bestTokenScore;
          directNameOnlyScore += nameScore * 110;
        }
      }

      if (allTokensMatchResDirectly && resNameNorm == normQuery) {
        directResScore += 60;
      } else if (allTokensMatchResDirectly && resNameNorm.startsWith(normQuery)) {
        directResScore += 35;
      }

      int resMatchedFoods = 0;
      double bestMenuMatchScoreForRes = 0;

      for (final food in res.menu) {
        final foodNameNorm = normalize(food.name);
        final foodNameWords = _tokenize(foodNameNorm);
        final foodCatNorm = normalize(food.category);
        final foodCatWords = _tokenize(foodCatNorm);
        final foodDescNorm = normalize(food.description);
        final foodDescWords = _tokenize(foodDescNorm);

        bool allFoodTokensMatch = true;
        double foodTokenSum = 0;

        for (int i = 0; i < queryTokens.length; i++) {
          final t = queryTokens[i];
          final variants = expandedTokens[i];

          final fName = _tokenFieldScore(
            rawToken: t,
            variants: variants,
            fieldNormalized: foodNameNorm,
            fieldWords: foodNameWords,
          );
          final fCat = _tokenFieldScore(
            rawToken: t,
            variants: variants,
            fieldNormalized: foodCatNorm,
            fieldWords: foodCatWords,
          );
          final fDesc = _tokenFieldScore(
            rawToken: t,
            variants: variants,
            fieldNormalized: foodDescNorm,
            fieldWords: foodDescWords,
            allowFuzzy: false,
          );
          final rContext = max(
            _tokenFieldScore(
              rawToken: t,
              variants: variants,
              fieldNormalized: resNameNorm,
              fieldWords: resNameWords,
              allowFuzzy: false,
            ) * 0.35,
            _tokenFieldScore(
              rawToken: t,
              variants: variants,
              fieldNormalized: resCatNorm,
              fieldWords: resCatWords,
              allowFuzzy: false,
            ) * 0.30,
          );

          final best = max(max(fName * 110, fCat * 58), max(fDesc * 36, rContext * 40));
          if (best <= 0) {
            allFoodTokensMatch = false;
            break;
          }
          foodTokenSum += best;
        }

        if (allFoodTokensMatch) {
          resMatchedFoods++;

          double totalFoodScore = foodTokenSum / queryTokens.length;
          if (foodNameNorm == normQuery) {
            totalFoodScore += 55;
          } else if (foodNameNorm.startsWith(normQuery)) {
            totalFoodScore += 30;
          } else if (foodNameNorm.contains(normQuery)) {
            totalFoodScore += 15;
          }

          if (food.isAvailable && food.inStock) {
            totalFoodScore += 28;
          } else {
            totalFoodScore -= 25;
          }

          if (res.isOpen) {
            totalFoodScore += 24;
          } else {
            totalFoodScore -= 20;
          }

          if (food.oldPrice != null && food.oldPrice! > food.price) {
            totalFoodScore += 6;
          }
          if (food.isCampaign) {
            totalFoodScore += 4;
          }

          if (totalFoodScore > bestMenuMatchScoreForRes) {
            bestMenuMatchScoreForRes = totalFoodScore;
          }

          scoredFoods.add(
            ScoredFood(
              item: FoodWithRestaurant(
                food: food,
                restaurantId: res.id,
                restaurantName: res.name,
                minOrderAmount: res.minOrderAmount,
                restaurantIsOpen: res.isOpen,
                deliveryTime: res.deliveryTime,
              ),
              score: totalFoodScore,
            ),
          );
        }
      }

      if (allTokensMatchResDirectly || resMatchedFoods > 0) {
        double totalResScore = allTokensMatchResDirectly
            ? (directResScore / queryTokens.length)
            : 0;
        if (resMatchedFoods > 0) {
          totalResScore += (bestMenuMatchScoreForRes * 0.55) + min(resMatchedFoods * 4.0, 28.0);
        }

        if (res.isOpen) {
          totalResScore += 32;
        } else {
          totalResScore -= 18;
        }

        final ratingVal = double.tryParse(res.rating) ?? 0.0;
        totalResScore += ratingVal * 3.0;
        if (res.isTrending) totalResScore += 6;
        if (res.deliveryFee <= 0) totalResScore += 4;
        if (res.specialOfferActive) totalResScore += 4;

        scoredRestaurants.add(
          ScoredRestaurant(
            restaurant: res,
            score: totalResScore,
            matchedFoodCount: resMatchedFoods,
            directNameOrCategoryMatch: allTokensMatchResDirectly && directNameOnlyScore > 0,
          ),
        );
      }
    }

    scoredRestaurants.sort((a, b) => b.score.compareTo(a.score));
    scoredFoods.sort((a, b) => b.score.compareTo(a.score));

    final bool hasDirectNameLeader =
        scoredRestaurants.isNotEmpty && scoredRestaurants.first.directNameOrCategoryMatch;
    final bool preferRestaurantsFirst =
        hasDirectNameLeader || scoredFoods.isEmpty;

    return SearchResultBundle(
      restaurants: scoredRestaurants,
      foods: scoredFoods,
      preferRestaurantsFirst: preferRestaurantsFirst,
    );
  }

  static const Set<String> _ignoredCategories = {
    '',
    'genel',
    'diger',
    'beylekiler',
    'hepsi',
    'ahlisi',
    'все',
    'restoran',
  };

  /// Derives real, non-empty popular search tags from active [topCategories] and
  /// the region's actual [restaurants] and menu items.
  static List<PopularSearchTag> extractPopularTags({
    required List<Restaurant> restaurants,
    List<TopCategory> topCategories = const [],
    int maxCount = 10,
  }) {
    if (restaurants.isEmpty) return const [];

    final List<({String label, String query, String? imageUrl, bool isTopCat})> candidates = [];
    final Set<String> seenKeys = {};

    void addCandidate(String label, String query, {String? imageUrl, bool isTopCat = false}) {
      final cleanLabel = label.trim();
      final cleanQuery = query.trim();
      if (cleanLabel.isEmpty || cleanQuery.isEmpty) return;
      final norm = normalize(cleanQuery);
      if (norm.isEmpty || _ignoredCategories.contains(norm) || seenKeys.contains(norm)) return;
      seenKeys.add(norm);
      candidates.add((label: cleanLabel, query: cleanQuery, imageUrl: imageUrl, isTopCat: isTopCat));
    }

    // 1. Admin-curated active top categories first
    final activeTopCats = topCategories.where((c) => c.isActive).toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    for (final cat in activeTopCats) {
      final q = cat.targetCategory.trim().isNotEmpty ? cat.targetCategory.trim() : cat.title.trim();
      final img = cat.imageUrl.trim().isNotEmpty ? cat.imageUrl.trim() : null;
      addCandidate(cat.title, q, imageUrl: img, isTopCat: true);
    }

    // 2. Real food & restaurant categories sorted by item frequency (open shops weighted higher)
    final Map<String, ({String display, int weight})> catCounts = {};
    void countCat(String raw, int weight) {
      final clean = raw.trim();
      final norm = normalize(clean);
      if (norm.isEmpty || _ignoredCategories.contains(norm)) return;
      final existing = catCounts[norm];
      if (existing == null) {
        catCounts[norm] = (display: clean, weight: weight);
      } else {
        catCounts[norm] = (display: existing.display, weight: existing.weight + weight);
      }
    }

    for (final r in restaurants) {
      final openBoost = r.isOpen ? 2 : 1;
      for (final part in r.category.split(RegExp(r'[,&/|•]+'))) {
        countCat(part, openBoost * 2);
      }
      for (final f in r.menu) {
        if (f.isAvailable && f.inStock) {
          countCat(f.category, openBoost);
        }
      }
    }

    final sortedMenuCats = catCounts.values.toList()
      ..sort((a, b) => b.weight.compareTo(a.weight));
    for (final entry in sortedMenuCats) {
      addCandidate(entry.display, entry.display);
    }

    // 3. Validate each candidate against real region data so zero-result tags never appear
    final List<PopularSearchTag> topValidated = [];
    final List<PopularSearchTag> extraValidated = [];

    for (final c in candidates) {
      final res = search(restaurants: restaurants, rawQuery: c.query);
      final int count = res.foods.isNotEmpty ? res.foods.length : res.restaurants.length;
      if (count <= 0) continue;

      final tag = PopularSearchTag(
        label: c.label,
        query: c.query,
        matchCount: count,
        imageUrl: c.imageUrl,
      );
      if (c.isTopCat) {
        topValidated.add(tag);
      } else {
        extraValidated.add(tag);
      }
    }

    extraValidated.sort((a, b) => b.matchCount.compareTo(a.matchCount));
    return [...topValidated, ...extraValidated].take(maxCount).toList();
  }

  /// Selects real popular/featured in-stock foods from open restaurants in the region.
  static List<FoodWithRestaurant> extractFeaturedFoods({
    required List<Restaurant> restaurants,
    int maxCount = 10,
  }) {
    final List<({FoodWithRestaurant item, double score})> pool = [];
    for (final r in restaurants) {
      if (!r.isOpen) continue;
      for (final f in r.menu) {
        if (!f.isAvailable || !f.inStock || f.name.trim().isEmpty) continue;
        double score = 10;
        if (f.imageUrl.trim().isNotEmpty) score += 20;
        if (f.oldPrice != null && f.oldPrice! > f.price) score += 18;
        if (f.isCampaign || f.isDailyOffer) score += 14;
        if (r.isTrending) score += 6;
        final rating = double.tryParse(r.rating) ?? 0.0;
        score += rating * 2;
        pool.add((
          item: FoodWithRestaurant(
            food: f,
            restaurantId: r.id,
            restaurantName: r.name,
            minOrderAmount: r.minOrderAmount,
            restaurantIsOpen: r.isOpen,
            deliveryTime: r.deliveryTime,
          ),
          score: score,
        ));
      }
    }

    pool.sort((a, b) => b.score.compareTo(a.score));

    final List<FoodWithRestaurant> result = [];
    final Map<String, int> perRes = {};
    for (final entry in pool) {
      final resId = entry.item.restaurantId;
      final count = perRes[resId] ?? 0;
      if (count >= 2) continue;
      perRes[resId] = count + 1;
      result.add(entry.item);
      if (result.length >= maxCount) break;
    }
    return result;
  }

  /// Resolves a clean display category for a restaurant, replacing empty or 'Genel' values
  /// with actual food categories from its menu or a localized fallback.
  static String displayRestaurantCategory(Restaurant r, String lang) {
    final raw = r.category.trim();
    if (raw.isNotEmpty && normalize(raw) != 'genel') {
      return raw;
    }
    final menuCats = <String>{};
    for (final f in r.menu) {
      final c = f.category.trim();
      final norm = normalize(c);
      if (c.isNotEmpty && !_ignoredCategories.contains(norm)) {
        menuCats.add(c);
        if (menuCats.length >= 2) break;
      }
    }
    if (menuCats.isNotEmpty) {
      return menuCats.join(' • ');
    }
    if (lang == 'RU') return 'Ресторан';
    return 'Restoran';
  }
}
