(function () {
  function text(el) {
    return el ? (el.innerText || el.textContent || '').trim() : '';
  }
  function firstLine(value) {
    return (value || '').split('\n')[0].trim();
  }
  function absolute(url) {
    if (!url) return '';
    if (url.indexOf('//') === 0) return 'https:' + url;
    if (url.charAt(0) === '/') return location.origin + url;
    return url;
  }

  var jsonld = null;
  var scripts = document.querySelectorAll("script[type='application/ld+json']");
  for (var index = 0; index < scripts.length; index++) {
    try {
      var parsed = JSON.parse(scripts[index].textContent || '{}');
      var candidates = Array.isArray(parsed) ? parsed : [parsed];
      if (parsed && parsed['@graph'] && Array.isArray(parsed['@graph'])) {
        candidates = candidates.concat(parsed['@graph']);
      }
      for (var candidateIndex = 0; candidateIndex < candidates.length; candidateIndex++) {
        var candidate = candidates[candidateIndex];
        if (!candidate) continue;
        var type = candidate['@type'];
        var isProduct = type === 'Product' || (Array.isArray(type) && type.indexOf('Product') >= 0);
        if (isProduct) {
          jsonld = candidate;
          break;
        }
      }
    } catch (error) {
      // Один битый JSON-LD не должен ломать всю карточку.
    }
    if (jsonld) break;
  }

  var title = jsonld ? (jsonld.name || '') : '';
  if (!title) {
    var heading = document.querySelector('h1');
    title = heading ? firstLine(text(heading)) : document.title.replace(/\s*[—|-].*$/, '');
  }

  var price = '';
  var oldPrice = '';
  if (jsonld && jsonld.offers) {
    var offers = Array.isArray(jsonld.offers) ? jsonld.offers[0] : jsonld.offers;
    if (offers) {
      price = offers.price ? String(offers.price) : '';
      if (!price && offers.lowPrice) price = String(offers.lowPrice);
    }
  }
  var bodyText = document.body ? text(document.body) : '';
  var prices = bodyText.match(/\d[\d\s\u00a0]{2,}\s*₽/g) || [];
  if (!price && prices.length > 0) price = prices[0];
  if (prices.length > 1) oldPrice = prices[1];

  var images = [];
  function addImage(value) {
    var url = absolute(value);
    if (url && url.indexOf('data:') !== 0 && images.indexOf(url) < 0 && images.length < 12) {
      images.push(url);
    }
  }
  if (jsonld && jsonld.image) {
    if (Array.isArray(jsonld.image)) {
      for (var imageIndex = 0; imageIndex < jsonld.image.length; imageIndex++) addImage(jsonld.image[imageIndex]);
    } else {
      addImage(jsonld.image);
    }
  }
  var ogImage = document.querySelector("meta[property='og:image']");
  if (ogImage) addImage(ogImage.getAttribute('content'));
  var galleryImages = document.querySelectorAll("[class*='gallery'] img,[class*='Gallery'] img,[class*='carousel'] img,[data-testid*='gallery'] img");
  for (var galleryIndex = 0; galleryIndex < galleryImages.length; galleryIndex++) {
    var galleryImage = galleryImages[galleryIndex];
    addImage(galleryImage.currentSrc || galleryImage.src || galleryImage.getAttribute('data-src'));
  }
  if (images.length === 0) {
    var allImages = document.querySelectorAll('img');
    for (var allIndex = 0; allIndex < allImages.length && images.length < 8; allIndex++) {
      addImage(allImages[allIndex].currentSrc || allImages[allIndex].src);
    }
  }

  var rating = '';
  var feedbacks = '';
  if (jsonld && jsonld.aggregateRating) {
    rating = jsonld.aggregateRating.ratingValue ? String(jsonld.aggregateRating.ratingValue) : '';
    feedbacks = jsonld.aggregateRating.reviewCount ? String(jsonld.aggregateRating.reviewCount) : '';
  }
  if (!rating) {
    var ratingElement = document.querySelector("[class*='rating'],[class*='Rating'],[data-testid*='rating']");
    if (ratingElement) {
      var ratingMatch = text(ratingElement).match(/\d[.,]\d/);
      if (ratingMatch) rating = ratingMatch[0].replace(',', '.');
    }
  }

  var description = jsonld && jsonld.description ? jsonld.description : '';
  if (!description) {
    var descriptionElement = document.querySelector("[class*='description'],[class*='Description'],[data-testid*='description']");
    description = descriptionElement ? text(descriptionElement) : '';
  }

  var characteristics = {};
  var characteristicNodes = document.querySelectorAll("dl,table,[class*='characteristic'],[class*='Characteristic'],[class*='spec'],[class*='Spec']");
  for (var nodeIndex = 0; nodeIndex < characteristicNodes.length && Object.keys(characteristics).length < 24; nodeIndex++) {
    var node = characteristicNodes[nodeIndex];
    var rows = node.querySelectorAll('tr,li,div');
    for (var rowIndex = 0; rowIndex < rows.length && Object.keys(characteristics).length < 24; rowIndex++) {
      var row = rows[rowIndex];
      var rowText = text(row);
      if (rowText.length < 4 || rowText.length > 160) continue;
      var separator = rowText.indexOf(':');
      if (separator < 1) continue;
      var name = rowText.slice(0, separator).trim();
      var value = rowText.slice(separator + 1).trim();
      if (name.length > 0 && name.length < 60 && value.length > 0 && value.length < 120) {
        characteristics[name] = value;
      }
    }
  }

  var identifierMatch = location.pathname.match(/(\d{4,})/);
  var product = {
    id: jsonld && (jsonld.sku || jsonld.productID) ? String(jsonld.sku || jsonld.productID) : (identifierMatch ? identifierMatch[1] : ''),
    title: title,
    priceText: price,
    oldPriceText: oldPrice,
    image: images.length > 0 ? images[0] : '',
    images: images,
    rating: rating,
    feedbacks: feedbacks,
    description: description,
    characteristics: characteristics,
    brand: jsonld && jsonld.brand ? (typeof jsonld.brand === 'string' ? jsonld.brand : (jsonld.brand.name || '')) : '',
    url: location.href
  };

  return JSON.stringify({ product: product, jsonld: jsonld });
})();
