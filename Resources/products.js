// MarketHub: извлекает список товаров со страницы магазина.
// Работает без внутренних API: сначала пробует JSON-LD и встроенное
// состояние страницы (__NEXT_DATA__, __NUXT__ и т. п.), затем разбирает DOM.
// Возвращает строку JSON { products: [...] }.
(function () {
  var out = [];
  var seen = {};
  var budget = 0;
  var BUDGET = 40000;

  function textOf(node) {
    if (!node) return '';
    var value = node.innerText || node.textContent || '';
    return String(value).replace(/\s+/g, ' ').trim();
  }

  function absolute(url) {
    if (!url) return '';
    var value = String(url).trim();
    if (!value) return '';
    if (value.indexOf('data:') === 0 || value.indexOf('blob:') === 0 || value.indexOf('javascript:') === 0) return '';
    if (value.indexOf('//') === 0) return 'https:' + value;
    if (value.charAt(0) === '/') return location.origin + value;
    return value;
  }

  function imageOf(node) {
    if (!node) return '';
    var value = node.currentSrc || node.src || node.getAttribute('data-src') ||
                node.getAttribute('data-original') || node.getAttribute('data-lazy') || '';
    if (!value && node.getAttribute('srcset')) {
      value = (node.getAttribute('srcset') || '').split(',')[0].split(' ')[0];
    }
    return absolute(value);
  }

  function money(number) {
    var n = Math.round(Number(number));
    if (!isFinite(n) || n <= 0) return '';
    var s = String(n);
    var grouped = '';
    for (var index = 0; index < s.length; index++) {
      if (index > 0 && (s.length - index) % 3 === 0) grouped += '\u00a0';
      grouped += s.charAt(index);
    }
    return grouped + '\u00a0₽';
  }

  function priceStrings(value) {
    var found = String(value || '').match(/\d[\d\u00a0\s]{2,}\s*(?:₽|руб\.?)/g);
    return found || [];
  }

  function ratingOf(value) {
    var match = String(value || '').match(/(\d[.,]\d)\s*(?:★|\/\s*5|из\s*5)?/);
    return match ? match[1].replace(',', '.') : '';
  }

  function feedbackOf(value) {
    var match = String(value || '').match(/(\d[\d\s\u00a0]*)\s*(?:отзыв\w*|оцен\w*)/i);
    if (match) return match[0].replace(/\s+/g, ' ').trim();
    return '';
  }

  function firstString() {
    for (var index = 0; index < arguments.length; index++) {
      var value = arguments[index];
      if (typeof value === 'string' && value.trim().length > 0) return value.trim();
      if (typeof value === 'number' && isFinite(value)) return String(value);
    }
    return '';
  }

  function isJunkTitle(title) {
    var t = String(title || '').replace(/\s+/g, ' ').trim();
    if (t.length < 5) return true;
    if (/navBar|advBanner|shell\.|rtb\.|css-|widgetState/i.test(t)) return true;
    // Внутренние имена компонентов: точки/дефисы без пробелов, начинается со строчной.
    if (t.indexOf('.') >= 0 && t.indexOf(' ') < 0) return true;
    if (/^[a-z][A-Za-z0-9_./-]*$/.test(t)) return true;
    if (/^(цена на сайте|цена|товар|купить|подробнее|в корзину|избранное|войти)$/i.test(t)) return true;
    return false;
  }

  function add(product) {
    if (!product) return;
    var title = String(product.title || '').replace(/\s+/g, ' ').trim();
    if (isJunkTitle(title)) return;
    product.title = title.length > 200 ? title.slice(0, 200) : title;
    // Без цены карточка бесполезна и часто оказывается служебным узлом страницы.
    if (!product.priceText || !/\d/.test(product.priceText)) return;
    var key = product.id ? 'id:' + product.id : (product.url || title.toLowerCase());
    if (!key) return;
    var existing = seen[key];
    if (existing) {
      // Дополняем товар полями из другого представления (JSON-LD + DOM).
      if (!existing.image && product.image) existing.image = product.image;
      if ((!existing.images || existing.images.length === 0) && product.images) existing.images = product.images;
      if (!existing.priceText && product.priceText) existing.priceText = product.priceText;
      if (!existing.oldPriceText && product.oldPriceText) existing.oldPriceText = product.oldPriceText;
      if (!existing.rating && product.rating) existing.rating = product.rating;
      if (!existing.feedbacks && product.feedbacks) existing.feedbacks = product.feedbacks;
      if (!existing.url && product.url) existing.url = product.url;
      return;
    }
    seen[key] = product;
    out.push(product);
  }

  // ---- Разбор объектов, похожих на товар (JSON-LD и состояние страницы) ----

  function readImages(object) {
    var images = [];
    var source = object.images || object.pictures || object.photos || object.gallery;
    if (Array.isArray(source)) {
      for (var index = 0; index < source.length && images.length < 8; index++) {
        var item = source[index];
        var url = '';
        if (typeof item === 'string') url = item;
        else if (item && typeof item === 'object') url = item.url || item.image || item.src || item.large || item.big || '';
        url = absolute(url);
        if (url && images.indexOf(url) < 0) images.push(url);
      }
    }
    var single = object.image || object.imageUrl || object.img || object.tileImage || object.thumbnail;
    if (typeof single === 'object' && single) single = single.url || single.src || '';
    single = absolute(single);
    if (single && images.indexOf(single) < 0) images.unshift(single);
    return images;
  }

  function readPrice(object) {
    var price = '';
    var oldPrice = '';

    var sizes = object.sizes;
    if (Array.isArray(sizes) && sizes.length > 0 && sizes[0] && typeof sizes[0] === 'object') {
      var priceBlock = sizes[0].price;
      if (priceBlock && typeof priceBlock === 'object') {
        var sale = priceBlock.product || priceBlock.sale || priceBlock.final || priceBlock.total;
        var basic = priceBlock.basic || priceBlock.old;
        if (sale) price = money(Number(sale) > 100000 ? Number(sale) / 100 : Number(sale));
        if (basic) oldPrice = money(Number(basic) > 100000 ? Number(basic) / 100 : Number(basic));
      }
    }

    if (!price) {
      var rawU = object.salePriceU || object.priceU || object.basicPriceU;
      if (rawU) {
        price = money(Number(rawU) / 100);
        if (object.priceU && object.salePriceU) oldPrice = money(Number(object.priceU) / 100);
      }
    }

    if (!price) {
      var candidate = firstString(object.priceText, object.price, object.salePrice, object.finalPrice,
                                  object.currentPrice, object.priceWithCard, object.cardPrice);
      if (typeof object.price === 'number' && object.priceText === undefined) {
        var numericPrice = Number(object.price);
        candidate = money(numericPrice > 100000 ? numericPrice / 100 : numericPrice);
      }
      if (candidate) price = /\d/.test(candidate) && candidate.indexOf('₽') < 0 && candidate.indexOf('руб') < 0
        ? money(Number(String(candidate).replace(/[^0-9.,]/g, '').replace(',', '.')))
        : candidate;
    }

    if (!oldPrice) {
      var old = firstString(object.oldPrice, object.originalPrice, object.basicPrice, object.oldPriceText);
      if (old && old !== price) oldPrice = /\d/.test(old) && old.indexOf('₽') < 0 ? money(Number(String(old).replace(/[^0-9.,]/g, '').replace(',', '.'))) : old;
    }

    return { price: price, oldPrice: oldPrice };
  }

  function productFromObject(object, fallbackURL) {
    if (!object || typeof object !== 'object') return null;
    var title = firstString(object.name, object.title, object.productName, object.goodsName, object.nmName);
    if (!title) return null;

    var prices = readPrice(object);
    var images = readImages(object);

    var priceText = prices.price;
    var oldPriceText = prices.oldPrice;
    if (!priceText) {
      var strings = priceStrings(title + ' ' + firstString(object.description, ''));
      if (strings.length > 0) priceText = strings[0];
    }

    var rating = firstString(object.rating, object.reviewRating, object.ratingValue, object.score);
    if (typeof object.rating === 'object' && object.rating) rating = firstString(object.rating.value, object.rating.rating);
    if (rating && /\d/.test(rating) && rating.indexOf('.') < 0 && rating.indexOf(',') >= 0) rating = rating.replace(',', '.');

    var feedbacks = firstString(object.feedbacks, object.feedbackCount, object.reviewsCount, object.reviewCount, object.numReviews, object.opinions);
    if (typeof feedbacks === 'number') feedbacks = String(feedbacks) + ' отзывов';

    var offers = object.offers;
    if (Array.isArray(offers)) offers = offers[0];
    if (offers && typeof offers === 'object') {
      if (!priceText && (offers.price || offers.lowPrice)) {
        priceText = money(Number(offers.price || offers.lowPrice));
      }
      if (!oldPriceText && offers.highPrice) {
        var high = money(Number(offers.highPrice));
        if (high && high !== priceText) oldPriceText = high;
      }
    }

    var identifier = firstString(object.sku, object.id, object.nmId, object.productId, object.wareId,
                                 object.marketSku, object.root, object.productID);
    if (!identifier) {
      var urlMatch = String(fallbackURL || object.url || object.link || '').match(/(\d{4,})/);
      identifier = urlMatch ? urlMatch[1] : '';
    }

    var url = absolute(firstString(object.url, object.link, object.productUrl, object.webUrl, object.href) || fallbackURL);

    return {
      id: identifier,
      title: title,
      priceText: priceText,
      oldPriceText: oldPriceText,
      image: images.length > 0 ? images[0] : '',
      images: images,
      rating: rating,
      feedbacks: feedbacks,
      brand: firstString(object.brand && typeof object.brand === 'object' ? (object.brand.name || '') : object.brand,
                         object.brandName, object.vendor, object.supplier),
      url: url,
      description: typeof object.description === 'string' ? object.description : ''
    };
  }

  function scanJSONLD(value) {
    if (!value || typeof value !== 'object' || out.length >= 60 || budget > BUDGET) return;
    budget++;
    if (Array.isArray(value)) {
      for (var index = 0; index < value.length; index++) scanJSONLD(value[index]);
      return;
    }
    var type = value['@type'];
    var types = Array.isArray(type) ? type : (type ? [type] : []);
    var isProduct = types.indexOf('Product') >= 0;
    var isItemList = types.indexOf('ItemList') >= 0;
    if (isProduct) {
      add(productFromObject(value, value.url));
    }
    if (isItemList && Array.isArray(value.itemListElement)) {
      for (var itemIndex = 0; itemIndex < value.itemListElement.length; itemIndex++) {
        var element = value.itemListElement[itemIndex];
        if (!element) continue;
        if (element.item) {
          if (typeof element.item === 'object') add(productFromObject(element.item, element.url));
          else if (typeof element.url === 'string') add(productFromObject({ name: element.name, url: element.url }, element.url));
        } else if (element.url) {
          add(productFromObject(element, element.url));
        }
      }
    }
    if (value['@graph']) scanJSONLD(value['@graph']);
    // Иногда товары лежат в произвольных полях.
    for (var key in value) {
      if (!Object.prototype.hasOwnProperty.call(value, key)) continue;
      var child = value[key];
      if (child && typeof child === 'object') scanJSONLD(child);
      if (out.length >= 60 || budget > BUDGET) return;
    }
  }

  function scanState(node, depth) {
    if (!node || typeof node !== 'object' || depth > 9 || out.length >= 60 || budget > BUDGET) return;
    budget++;
    if (Array.isArray(node)) {
      for (var index = 0; index < node.length; index++) scanState(node[index], depth + 1);
      return;
    }
    var title = node.name || node.title || node.productName || node.goodsName;
    if (typeof title === 'string' && title.length >= 3 && title.length <= 300 && node['@type'] !== 'BreadcrumbList') {
      var keys = ['price', 'salePrice', 'priceU', 'salePriceU', 'finalPrice', 'priceWithCard',
                  'sizes', 'image', 'images', 'pictures', 'brand', 'rating', 'feedbacks',
                  'reviewRating', 'root', 'nmId', 'productId'];
      var looksProduct = false;
      for (var keyIndex = 0; keyIndex < keys.length; keyIndex++) {
        if (node[keys[keyIndex]] !== undefined && node[keys[keyIndex]] !== null) { looksProduct = true; break; }
      }
      if (looksProduct) {
        var candidate = productFromObject(node, node.url || node.link);
        if (candidate && (candidate.priceText || candidate.image || candidate.id)) add(candidate);
      }
    }
    for (var property in node) {
      if (!Object.prototype.hasOwnProperty.call(node, property)) continue;
      var value = node[property];
      if (value && typeof value === 'object') scanState(value, depth + 1);
      if (out.length >= 60 || budget > BUDGET) return;
    }
  }

  // ---- DOM ----

  function ancestorCard(node) {
    var current = node;
    for (var depth = 0; depth < 5 && current; depth++) {
      var value = textOf(current);
      if (current.querySelector && current.querySelector('img') && value.length >= 12 && value.length <= 1400) {
        return current;
      }
      current = current.parentElement;
    }
    return node;
  }

  function productFromCard(card, link, href) {
    var title = '';
    var titleNode = card.querySelector("[class*='name'],[class*='Name'],[class*='title'],[class*='Title'],h3,h4");
    if (!titleNode && link) {
      titleNode = link.querySelector("[class*='name'],[class*='title'],span");
    }
    if (titleNode) {
      title = firstString(titleNode.getAttribute && titleNode.getAttribute('aria-label'), textOf(titleNode));
    }
    if (!title && link) {
      title = firstString(link.getAttribute('aria-label'), link.getAttribute('title'));
    }
    if (!title && card.querySelector('img')) {
      title = firstString(card.querySelector('img').getAttribute('alt'));
    }
    if (!title && link) {
      title = textOf(link);
    }
    // Убираем прилипшие к названию цену и рейтинг.
    title = String(title || '').replace(/\d[\d\s\u00a0]{2,}\s*(?:₽|руб).*$/, '').trim();
    if (!title || title.length < 3) return null;

    var full = textOf(card);
    var priceNode = card.querySelector("[class*='price'],[class*='Price'],[itemprop='price'],[data-testid*='price']");
    var prices = priceNode ? priceStrings(textOf(priceNode)) : [];
    if (prices.length === 0) prices = priceStrings(full);
    var image = imageOf(card.querySelector('img'));

    var ratingElement = card.querySelector("[class*='rating'],[class*='Rating'],[class*='stars'],[class*='Stars'],[data-testid*='rating']");
    var rating = ratingElement ? ratingOf(textOf(ratingElement)) : ratingOf(full);
    var feedbackElement = card.querySelector("[class*='review'],[class*='feedback'],[class*='Review'],[class*='Feedback'],[class*='comment']");
    var feedbacks = feedbackElement ? feedbackOf(textOf(feedbackElement)) : feedbackOf(full);
    var badgeElement = card.querySelector("[class*='badge'],[class*='discount'],[class*='promo'],[class*='label']");
    var badge = badgeElement ? textOf(badgeElement) : '';

    var identifier = '';
    var digits = String(href || '').match(/(\d{4,})/);
    if (digits) identifier = digits[1];

    return {
      id: identifier,
      title: title,
      priceText: prices.length > 0 ? prices[0] : '',
      oldPriceText: prices.length > 1 ? prices[1] : '',
      image: image,
      images: image ? [image] : [],
      rating: rating,
      feedbacks: feedbacks,
      badge: badge.length < 40 ? badge : '',
      url: absolute(href)
    };
  }

  function scanDOM() {
    var links = document.querySelectorAll(
      "a[href*='/product'],a[href*='/catalog/'][href*='detail'],a[href*='/goods/']," +
      "a[href*='/card/'],a[href*='/detail.aspx'],a[href*='/context/detail']," +
      "a[data-testid*='product'],a[href*='market.yandex.ru/product']");
    for (var index = 0; index < links.length && out.length < 60; index++) {
      var link = links[index];
      var href = link.getAttribute('href') || '';
      if (!href || href.charAt(0) === '#') continue;
      var card = ancestorCard(link);
      var product = productFromCard(card, link, href);
      if (product) add(product);
    }

    if (out.length < 12) {
      var cards = document.querySelectorAll(
        "[class*='product-card'],[class*='ProductCard'],[class*='catalog-card']," +
        "[class*='goods-card'],[data-testid*='product'],[class*='productCard']");
      for (var cardIndex = 0; cardIndex < cards.length && out.length < 60; cardIndex++) {
        var node = cards[cardIndex];
        var anchor = node.querySelector('a[href]');
        var product = productFromCard(node, anchor, anchor ? anchor.getAttribute('href') : '');
        if (product) add(product);
      }
    }
  }

  // ---- Запуск ----

  var ldScripts = document.querySelectorAll("script[type='application/ld+json']");
  for (var ldIndex = 0; ldIndex < ldScripts.length && out.length < 60; ldIndex++) {
    try {
      scanJSONLD(JSON.parse(ldScripts[ldIndex].textContent || 'null'));
    } catch (error) {
      // Битый JSON-LD не должен ломать страницу.
    }
  }

  var globalNames = ['__NEXT_DATA__', '__NUXT__', '__INITIAL_STATE__', '__PRELOADED_STATE__',
                     '__STATE__', '__DATA__', '__APOLLO_STATE__', '__REDUX_STATE__', '__APP_STATE__'];
  for (var globalIndex = 0; globalIndex < globalNames.length && out.length < 60; globalIndex++) {
    try {
      var globalValue = window[globalNames[globalIndex]];
      if (globalValue) scanState(globalValue, 0);
    } catch (error) {
      // Некоторые состояния не сериализуются — пропускаем.
    }
  }

  var jsonScripts = document.querySelectorAll("script[type='application/json'],script#__NEXT_DATA__,script[data-state]");
  for (var jsonIndex = 0; jsonIndex < jsonScripts.length && out.length < 60; jsonIndex++) {
    try {
      scanState(JSON.parse(jsonScripts[jsonIndex].textContent || 'null'), 0);
    } catch (error) {
      // Пропускаем нечитаемые блоки.
    }
  }

  scanDOM();

  return JSON.stringify({ products: out.slice(0, 60) });
})();
