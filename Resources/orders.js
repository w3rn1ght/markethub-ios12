(function () {
  function text(el) {
    return el ? (el.innerText || el.textContent || '').trim() : '';
  }
  function absolute(url) {
    if (!url) return '';
    if (url.indexOf('//') === 0) return 'https:' + url;
    if (url.charAt(0) === '/') return location.origin + url;
    return url;
  }

  var nodes = document.querySelectorAll('div,section,article,li');
  var out = [];
  var seen = {};
  for (var index = 0; index < nodes.length && out.length < 30; index++) {
    var element = nodes[index];
    var body = text(element);
    if (body.length < 30 || body.length > 1200) continue;
    if (!/(заказ|order)\s*[№#]?\s*[A-Za-zА-Яа-я0-9-]{3,}/i.test(body)) continue;

    var numberMatch = body.match(/(?:заказ|order)\s*[№#]?\s*([A-Za-zА-Яа-я0-9-]{3,})/i);
    if (!numberMatch) continue;
    var identifier = numberMatch[1].replace(/[^0-9A-Za-zА-Яа-я-]/g, '');
    if (!identifier || seen[identifier]) continue;

    var status = '';
    var statusMatch = body.match(/(доставлен|в пути|собирается|отменён|отменен|ожидает|получен|готов к выдаче|возврат|оформлен|оплачен)/i);
    if (statusMatch) status = statusMatch[1];

    var total = '';
    var totalMatch = body.match(/(?:итого|сумма|на сумму)[^\d]{0,12}(\d[\d\s\u00a0]*₽)/i) ||
                     body.match(/(\d[\d\s\u00a0]{2,}₽)/);
    if (totalMatch) total = totalMatch[1];

    var date = '';
    var dateMatch = body.match(/(\d{1,2}[./]\d{1,2}[./]\d{2,4}|\d{1,2}\s+(?:янв|фев|мар|апр|май|июн|июл|авг|сен|окт|ноя|дек)[а-я]*\s*\d{0,4})/i);
    if (dateMatch) date = dateMatch[0];

    var image = element.querySelector('img');
    var link = element.querySelector("a[href*='order'],a[href*='/my/']");

    seen[identifier] = 1;
    out.push({
      id: identifier,
      title: 'Заказ №' + identifier,
      status: status,
      date: date,
      total: total,
      image: image ? absolute(image.currentSrc || image.src || image.getAttribute('data-src')) : '',
      url: link ? absolute(link.getAttribute('href')) : ''
    });
  }

  return JSON.stringify({ orders: out });
})();
