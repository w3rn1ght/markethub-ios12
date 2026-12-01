(function () {
  var out = [];
  var seen = {};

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
  function imageSource(img) {
    if (!img) return '';
    var source = img.currentSrc || img.src || img.getAttribute('data-src') || '';
    if (!source && img.getAttribute('srcset')) {
      source = img.getAttribute('srcset').split(' ')[0];
    }
    return absolute(source);
  }

  var links = document.querySelectorAll("a[href*='/product'],a[href*='/catalog/'],a[href*='/card/'],a[href*='/goods/']");
  for (var index = 0; index < links.length && out.length < 48; index++) {
    var link = links[index];
    var href = link.getAttribute('href') || '';
    if (!href || href.indexOf('javascript:') === 0 || href.indexOf('#') === 0) continue;

    var match = href.match(/(?:product|catalog|card|goods)[^0-9]*(\d{4,})/);
    var identifier = match ? match[1] : '';
    if (!identifier) {
      var digits = href.replace(/[^0-9]/g, '');
      if (digits.length >= 5) identifier = digits;
    }
    if (!identifier || seen[identifier]) continue;

    var card = link;
    for (var depth = 0; depth < 4 && card; depth++) {
      var cardText = text(card);
      if (card.querySelector('img') && cardText.length > 8 && cardText.length < 900) break;
      card = card.parentElement;
    }
    if (!card) continue;

    var image = card.querySelector('img');
    var title = firstLine(link.getAttribute('aria-label') || link.getAttribute('title') || text(link));
    if (!title || title.length < 3) {
      var titleElement = card.querySelector("[class*='name'],[class*='title'],[class*='Name'],[class*='Title'],h3,h4");
      title = firstLine(text(titleElement));
    }
    if (!title || title.length < 2) continue;

    var cardText = text(card);
    var prices = cardText.match(/\d[\d\s\u00a0]{2,}\s*₽/g) || [];
    var ratingElement = card.querySelector("[class*='rating'],[class*='Rating'],[data-testid*='rating'],[class*='stars']");
    var rating = ratingElement ? firstLine(text(ratingElement)).replace(',', '.') : '';
    if (!rating) {
      var ratingMatch = cardText.match(/\d[.,]\d\s*(?:★|\/5)?/);
      if (ratingMatch) rating = ratingMatch[0].replace(',', '.').replace(/[^\d.]/g, '');
    }
    var reviewElement = card.querySelector("[class*='review'],[class*='feedback'],[class*='Review'],[class*='Feedback']");
    var badgeElement = card.querySelector("[class*='badge'],[class*='label'],[class*='discount'],[class*='promo']");

    seen[identifier] = 1;
    out.push({
      id: identifier,
      title: title,
      priceText: prices[0] || '',
      oldPriceText: prices.length > 1 ? prices[1] : '',
      image: imageSource(image),
      url: absolute(href),
      rating: rating,
      feedbacks: reviewElement ? firstLine(text(reviewElement)) : '',
      badge: badgeElement ? firstLine(text(badgeElement)) : ''
    });
  }

  return JSON.stringify({ products: out });
})();
