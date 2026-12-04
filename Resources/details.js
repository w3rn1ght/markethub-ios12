// MarketHub: извлекает карточку товара — название, цену, фото, рейтинг,
// отзывы, описание и характеристики. Сначала пробует JSON-LD и встроенное
// состояние страницы, затем DOM. Возвращает JSON { product: {...}, jsonld: {...} }.
(function () {
  function textOf(node) {
    if (!node) return '';
    return String(node.innerText || node.textContent || '').replace(/\s+/g, ' ').trim();
  }

  function absolute(url) {
    if (!url) return '';
    var value = String(url).trim();
    if (!value || value.indexOf('data:') === 0 || value.indexOf('blob:') === 0) return '';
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

  function firstString() {
    for (var index = 0; index < arguments.length; index++) {
      var value = arguments[index];
      if (typeof value === 'string' && value.trim().length > 0) return value.trim();
      if (typeof value === 'number' && isFinite(value)) return String(value);
    }
    return '';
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

  function cleanPrice(value) {
    var text = firstString(value);
    if (!text) return '';
    if (text.indexOf('₽') >= 0 || /руб/i.test(text)) return text;
    var number = Number(text.replace(/[^0-9.,]/g, '').replace(',', '.'));
    return isFinite(number) ? money(number) : text;
  }

  function priceStrings(value) {
    var found = String(value || '').match(/\d[\d\u00a0\s]{2,}\s*(?:₽|руб\.?)/g);
    return found || [];
  }

  function ratingValue(value) {
    var match = String(value || '').match(/(\d[.,]\d)/);
    return match ? match[1].replace(',', '.') : '';
  }

  function starRating(value) {
    var match = String(value || '').match(/(\d(?:[.,]\d)?)/);
    return match ? match[1].replace(',', '.') : '';
  }

  function feedbackText(value) {
    var match = String(value || '').match(/(\d[\d\s\u00a0]*)\s*(?:отзыв\w*|оцен\w*)/i);
    if (match) return match[0].replace(/\s+/g, ' ').trim();
    var number = String(value || '').match(/\d{1,7}/);
    return number ? number[0] + ' отзывов' : '';
  }

  // ---- Сбор объектов товара ----

  function productScore(object) {
    if (!object || typeof object !== 'object') return -1;
    var title = firstString(object.name, object.title, object.productName, object.goodsName);
    if (!title) return -1;
    var score = 1;
    if (object.description) score += 3;
    if (object.options || object.characteristics || object.specs) score += 3;
    if (object.images || object.pictures || object.photo) score += 2;
    if (object.price || object.salePrice || object.priceU || object.salePriceU || object.sizes) score += 2;
    if (object.rating || object.reviewRating || object.feedbacks) score += 1;
    if (object.brand) score += 1;
    return score;
  }

  var bestObject = null;
  var bestScore = -1;
  var budget = 0;
  var BUDGET = 60000;

  function consider(object) {
    var score = productScore(object);
    if (score > bestScore) {
      bestScore = score;
      bestObject = object;
    }
  }

  function walk(node, depth) {
    if (!node || typeof node !== 'object' || depth > 9 || budget > BUDGET) return;
    budget++;
    if (Array.isArray(node)) {
      for (var index = 0; index < node.length; index++) walk(node[index], depth + 1);
      return;
    }
    consider(node);
    for (var property in node) {
      if (!Object.prototype.hasOwnProperty.call(node, property)) continue;
      var value = node[property];
      if (value && typeof value === 'object') walk(value, depth + 1);
      if (budget > BUDGET) return;
    }
  }

  var jsonld = null;
  var ldScripts = document.querySelectorAll("script[type='application/ld+json']");
  for (var ldIndex = 0; ldIndex < ldScripts.length; ldIndex++) {
    try {
      var parsedLD = JSON.parse(ldScripts[ldIndex].textContent || 'null');
      var candidates = Array.isArray(parsedLD) ? parsedLD.slice() : [parsedLD];
      if (parsedLD && parsedLD['@graph'] && Array.isArray(parsedLD['@graph'])) {
        candidates = candidates.concat(parsedLD['@graph']);
      }
      for (var candidateIndex = 0; candidateIndex < candidates.length; candidateIndex++) {
        var candidate = candidates[candidateIndex];
        if (!candidate) continue;
        var type = candidate['@type'];
        var types = Array.isArray(type) ? type : [type];
        if (types.indexOf('Product') >= 0 && (!jsonld || productScore(candidate) > productScore(jsonld))) {
          jsonld = candidate;
        }
        walk(candidate, 0);
      }
    } catch (error) {
      // Битый JSON-LD пропускаем.
    }
  }

  var globalNames = ['__NEXT_DATA__', '__NUXT__', '__INITIAL_STATE__', '__PRELOADED_STATE__',
                     '__STATE__', '__DATA__', '__APOLLO_STATE__', '__REDUX_STATE__', '__APP_STATE__'];
  for (var globalIndex = 0; globalIndex < globalNames.length; globalIndex++) {
    try {
      var globalValue = window[globalNames[globalIndex]];
      if (globalValue) walk(globalValue, 0);
    } catch (error) {
      // Состояние может быть несериализуемым.
    }
  }

  var jsonScripts = document.querySelectorAll("script[type='application/json'],script#__NEXT_DATA__,script[data-state]");
  for (var jsonIndex = 0; jsonIndex < jsonScripts.length; jsonIndex++) {
    try {
      walk(JSON.parse(jsonScripts[jsonIndex].textContent || 'null'), 0);
    } catch (error) {
      // Нечитаемый блок пропускаем.
    }
  }

  // ---- DOM ----

  var heading = document.querySelector('h1');
  var title = firstString(jsonld && jsonld.name, bestObject && (bestObject.name || bestObject.title || bestObject.productName),
                          heading && textOf(heading));
  if (!title) title = (document.title || '').replace(/\s*[—|-].*$/, '').trim();

  var brand = '';
  if (jsonld && jsonld.brand) {
    brand = typeof jsonld.brand === 'string' ? jsonld.brand : firstString(jsonld.brand.name);
  }
  if (!brand && bestObject) {
    brand = firstString(bestObject.brand && typeof bestObject.brand === 'object' ? bestObject.brand.name : bestObject.brand,
                        bestObject.brandName, bestObject.vendor, bestObject.supplier);
  }

  var bodyText = document.body ? textOf(document.body) : '';
  var bodyPrices = priceStrings(bodyText);

  var price = '';
  var oldPrice = '';
  var offers = jsonld && jsonld.offers;
  if (Array.isArray(offers)) offers = offers[0];
  if (offers && typeof offers === 'object') {
    price = cleanPrice(offers.price || offers.lowPrice);
    if (offers.highPrice) oldPrice = cleanPrice(offers.highPrice);
  }
  if (!price && bestObject) {
    var sizes = bestObject.sizes;
    if (Array.isArray(sizes) && sizes.length > 0 && sizes[0] && sizes[0].price) {
      var block = sizes[0].price;
      var sale = block.product || block.sale || block.final;
      var basic = block.basic || block.old;
      if (sale) price = money(Number(sale) > 100000 ? Number(sale) / 100 : Number(sale));
      if (basic) oldPrice = money(Number(basic) > 100000 ? Number(basic) / 100 : Number(basic));
    }
    if (!price) {
      var priceU = bestObject.salePriceU || bestObject.priceU;
      if (priceU) price = money(Number(priceU) / 100);
      if (bestObject.salePriceU && bestObject.priceU) oldPrice = money(Number(bestObject.priceU) / 100);
    }
    if (!price) price = cleanPrice(bestObject.priceText || bestObject.price || bestObject.salePrice || bestObject.finalPrice);
  }

  var priceNodes = document.querySelectorAll(
    "[data-testid*='price'],[itemprop='price'],[class*='price'],[class*='Price']," +
    "[class*='finalPrice'],[class*='FinalPrice'],[class*='cost'],[class*='Cost']");
  for (var priceIndex = 0; priceIndex < priceNodes.length; priceIndex++) {
    var priceNode = priceNodes[priceIndex];
    var contentPrice = priceNode.getAttribute && priceNode.getAttribute('content');
    var priceCandidate = cleanPrice(contentPrice || textOf(priceNode));
    if (priceCandidate && /\d/.test(priceCandidate)) {
      if (!price) price = priceCandidate;
      else if (!oldPrice && priceCandidate !== price) oldPrice = priceCandidate;
      if (price && oldPrice) break;
    }
  }
  if (!price && bodyPrices.length > 0) price = bodyPrices[0];
  if (!oldPrice && bodyPrices.length > 1 && bodyPrices[1] !== price) oldPrice = bodyPrices[1];

  var images = [];
  function addImage(value) {
    if (value && typeof value === 'object') {
      value = value.url || value.src || value.image || value.large || '';
    }
    var url = absolute(value);
    if (!url) return;
    var lower = url.toLowerCase();
    if (lower.indexOf('logo') >= 0 || lower.indexOf('sprite') >= 0 || lower.indexOf('icon') >= 0) return;
    if (images.indexOf(url) < 0 && images.length < 12) images.push(url);
  }

  if (jsonld && jsonld.image) {
    if (Array.isArray(jsonld.image)) {
      for (var imageIndex = 0; imageIndex < jsonld.image.length; imageIndex++) addImage(jsonld.image[imageIndex]);
    } else {
      addImage(jsonld.image);
    }
  }
  if (bestObject) {
    var objectImages = bestObject.images || bestObject.pictures || bestObject.photos || bestObject.gallery;
    if (Array.isArray(objectImages)) {
      for (var objectImageIndex = 0; objectImageIndex < objectImages.length; objectImageIndex++) {
        var item = objectImages[objectImageIndex];
        addImage(typeof item === 'string' ? item : (item && (item.url || item.image || item.src || item.large)));
      }
    }
    addImage(bestObject.image || bestObject.imageUrl || bestObject.img || bestObject.tileImage);
  }
  var ogImage = document.querySelector("meta[property='og:image'],meta[name='og:image']");
  if (ogImage) addImage(ogImage.getAttribute('content'));

  var galleryImages = document.querySelectorAll(
    "[class*='gallery'] img,[class*='Gallery'] img,[class*='carousel'] img," +
    "[class*='slider'] img,[class*='photo'] img,[data-testid*='gallery'] img");
  for (var galleryIndex = 0; galleryIndex < galleryImages.length; galleryIndex++) {
    var galleryImage = galleryImages[galleryIndex];
    var width = galleryImage.naturalWidth || Number(galleryImage.getAttribute('width')) || 0;
    if (width > 0 && width < 120) continue;
    addImage(imageOf(galleryImage));
  }
  if (images.length < 2) {
    // Если галерея не размечена классами, берём крупные фото с CDN магазина,
    // но не раньше, чем закончатся явные изображения галереи.
    var cdnImages = document.querySelectorAll(
      "img[src*='ozonstatic'],img[src*='wbbasket'],img[src*='mds.yandex.net']");
    for (var cdnIndex = 0; cdnIndex < cdnImages.length && images.length < 12; cdnIndex++) {
      var cdnImage = cdnImages[cdnIndex];
      var cdnWidth = cdnImage.naturalWidth || Number(cdnImage.getAttribute('width')) || 0;
      if (cdnWidth > 0 && cdnWidth < 150) continue;
      addImage(imageOf(cdnImage));
    }
  }
  if (images.length === 0) {
    var allImages = document.querySelectorAll('img');
    for (var allIndex = 0; allIndex < allImages.length && images.length < 8; allIndex++) {
      addImage(imageOf(allImages[allIndex]));
    }
  }

  var rating = '';
  var feedbacks = '';
  if (jsonld && jsonld.aggregateRating) {
    rating = ratingValue(jsonld.aggregateRating.ratingValue);
    feedbacks = feedbackText(jsonld.aggregateRating.reviewCount || jsonld.aggregateRating.ratingCount);
  }
  if (!rating) {
    var ratingNodes = document.querySelectorAll("[itemprop='ratingValue'],[class*='rating'],[class*='Rating'],[data-testid*='rating']");
    for (var ratingIndex = 0; ratingIndex < ratingNodes.length; ratingIndex++) {
      var ratingCandidate = ratingValue(ratingNodes[ratingIndex].getAttribute('content') || textOf(ratingNodes[ratingIndex]));
      if (ratingCandidate) { rating = ratingCandidate; break; }
    }
  }
  if (!feedbacks) {
    var reviewCountNodes = document.querySelectorAll("[itemprop='reviewCount'],[class*='review'],[class*='feedback'],[class*='Review'],[class*='Feedback']");
    for (var countIndex = 0; countIndex < reviewCountNodes.length; countIndex++) {
      var countCandidate = feedbackText(reviewCountNodes[countIndex].getAttribute('content') || textOf(reviewCountNodes[countIndex]));
      if (countCandidate) { feedbacks = countCandidate; break; }
    }
  }
  if (!feedbacks && bestObject) {
    feedbacks = feedbackText(bestObject.feedbacks || bestObject.feedbackCount || bestObject.reviewsCount ||
                             bestObject.reviewCount || bestObject.opinions);
  }

  var description = '';
  if (jsonld && typeof jsonld.description === 'string') description = jsonld.description;
  if (!description && bestObject) {
    description = firstString(bestObject.description, bestObject.annotation, bestObject.richAnnotation, bestObject.details);
  }
  if (!description) {
    var descriptionNodes = document.querySelectorAll(
      "[itemprop='description'],[data-widget*='escription'],[class*='description'],[class*='Description']," +
      "[class*='annotation'],[class*='product-description']");
    for (var descriptionIndex = 0; descriptionIndex < descriptionNodes.length; descriptionIndex++) {
      var descriptionText = textOf(descriptionNodes[descriptionIndex]);
      if (descriptionText.length > 40 && descriptionText.length < 4000) { description = descriptionText; break; }
    }
  }
  if (description.length > 2500) description = description.slice(0, 2500);

  var characteristics = {};
  function addCharacteristic(name, value) {
    name = String(name || '').replace(/\s+/g, ' ').trim().replace(/:$/, '');
    value = String(value || '').replace(/\s+/g, ' ').trim();
    if (!name || !value || name.length > 70 || value.length > 300) return;
    if (Object.keys(characteristics).length >= 30) return;
    characteristics[name] = value;
  }

  if (jsonld && Array.isArray(jsonld.additionalProperty)) {
    for (var propertyIndex = 0; propertyIndex < jsonld.additionalProperty.length; propertyIndex++) {
      var property = jsonld.additionalProperty[propertyIndex];
      if (property) addCharacteristic(property.name, property.value);
    }
  }
  if (bestObject) {
    var optionSource = bestObject.options || bestObject.characteristics || bestObject.specs || bestObject.attributes;
    if (Array.isArray(optionSource)) {
      for (var optionIndex = 0; optionIndex < optionSource.length; optionIndex++) {
        var option = optionSource[optionIndex];
        if (!option) continue;
        addCharacteristic(option.name || option.title || option.key, option.value || option.text);
      }
    }
  }

  var characteristicNodes = document.querySelectorAll(
    "[data-widget*='haracteristic'],[class*='characteristic'],[class*='Characteristic']," +
    "[class*='specification'],[class*='specs'],[class*='options'],[class*='properties'],dl,table");
  for (var nodeIndex = 0; nodeIndex < characteristicNodes.length && Object.keys(characteristics).length < 30; nodeIndex++) {
    var node = characteristicNodes[nodeIndex];
    var rows = node.querySelectorAll('tr,li,div,dt,dd');
    for (var rowIndex = 0; rowIndex < rows.length && Object.keys(characteristics).length < 30; rowIndex++) {
      var row = rows[rowIndex];
      var rowText = textOf(row);
      if (rowText.length < 5 || rowText.length > 220) continue;
      var separator = rowText.indexOf(':');
      if (separator > 0) {
        addCharacteristic(rowText.slice(0, separator), rowText.slice(separator + 1));
      } else {
        var keyNode = row.querySelector('dt,[class*="name"],[class*="key"],[class*="title"]');
        var valueNode = row.querySelector('dd,[class*="value"],[class*="text"]');
        if (keyNode && valueNode) addCharacteristic(textOf(keyNode), textOf(valueNode));
      }
    }
  }

  // ---- Отзывы ----

  var reviews = [];
  function addReview(author, rating, text, date) {
    text = String(text || '').replace(/\s+/g, ' ').trim();
    if (text.length < 15) return;
    if (reviews.length >= 8) return;
    reviews.push({
      author: String(author || '').replace(/\s+/g, ' ').trim().slice(0, 80),
      rating: starRating(rating),
      text: text.slice(0, 1200),
      date: String(date || '').replace(/\s+/g, ' ').trim().slice(0, 40)
    });
  }

  function readReviewObject(object) {
    if (!object || typeof object !== 'object') return;
    addReview(object.author && (object.author.name || object.author),
              object.reviewRating && object.reviewRating.ratingValue || object.rating,
              object.reviewBody || object.text || object.comment || object.body,
              object.datePublished || object.date);
  }

  if (jsonld && jsonld.review) {
    if (Array.isArray(jsonld.review)) {
      for (var reviewIndex = 0; reviewIndex < jsonld.review.length; reviewIndex++) readReviewObject(jsonld.review[reviewIndex]);
    } else {
      readReviewObject(jsonld.review);
    }
  }
  if (bestObject && bestObject.reviews) {
    if (Array.isArray(bestObject.reviews)) {
      for (var objectReviewIndex = 0; objectReviewIndex < bestObject.reviews.length; objectReviewIndex++) {
        readReviewObject(bestObject.reviews[objectReviewIndex]);
      }
    } else {
      readReviewObject(bestObject.reviews);
    }
  }

  var reviewNodes = document.querySelectorAll(
    "[itemprop='review'],[data-widget*='eview'],[class*='review-item'],[class*='ReviewItem']," +
    "[class*='feedback-item'],[class*='comment-item'],[class*='reviewCard']");
  for (var reviewNodeIndex = 0; reviewNodeIndex < reviewNodes.length && reviews.length < 8; reviewNodeIndex++) {
    var reviewNode = reviewNodes[reviewNodeIndex];
    var reviewText = textOf(reviewNode);
    if (reviewText.length < 30 || reviewText.length > 1600) continue;
    var authorNode = reviewNode.querySelector("[itemprop='author'],[class*='author'],[class*='Author'],[class*='user']");
    var ratingNode = reviewNode.querySelector("[itemprop='ratingValue'],[class*='rating'],[class*='Rating'],[class*='star']");
    var dateNode = reviewNode.querySelector("[itemprop='datePublished'],[class*='date'],[class*='Date']");
    var bodyNode = reviewNode.querySelector("[itemprop='reviewBody'],[class*='text'],[class*='Text'],[class*='comment'],[class*='body']");
    addReview(authorNode ? textOf(authorNode) : '',
              ratingNode ? (ratingNode.getAttribute('content') || textOf(ratingNode)) : '',
              bodyNode ? textOf(bodyNode) : reviewText,
              dateNode ? textOf(dateNode) : '');
  }

  var identifier = firstString(jsonld && (jsonld.sku || jsonld.productID),
                               bestObject && (bestObject.sku || bestObject.id || bestObject.nmId || bestObject.productId || bestObject.root));
  if (!identifier) {
    var match = location.pathname.match(/(\d{4,})/);
    if (match) identifier = match[1];
  }

  var product = {
    id: identifier,
    title: title,
    brand: brand,
    priceText: price,
    oldPriceText: oldPrice && oldPrice !== price ? oldPrice : '',
    image: images.length > 0 ? images[0] : '',
    images: images,
    rating: rating,
    feedbacks: feedbacks,
    description: description,
    characteristics: characteristics,
    reviews: reviews,
    url: location.href
  };

  return JSON.stringify({ product: product, jsonld: jsonld });
})();