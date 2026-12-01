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

  var body = document.body ? text(document.body) : '';
  var heading = document.querySelector("h1,[data-testid*='user'],[class*='userName'],[class*='UserName'],[class*='profileName']");
  var name = heading ? firstLine(text(heading)) : '';
  if (/^(профиль|мой профиль|аккаунт|личный кабинет)$/i.test(name)) {
    name = '';
  }

  var phoneMatch = body.match(/(?:\+7|8)[\s\-()]*\d{3}[\s\-()]*\d{3}[\s\-]*\d{2}[\s\-]*\d{2}/);
  var emailMatch = body.match(/[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}/i);
  var bonusMatch = body.match(/(?:бонус|балл|кешбэк|cashback)[^\d]{0,24}(\d[\d\s\u00a0]*)/i);

  var loggedIn = !!(phoneMatch || emailMatch || name);
  if (/(войти|вход в аккаунт|зарегистрироваться)/i.test(body) && !phoneMatch && !emailMatch && !name) {
    loggedIn = false;
  }

  var avatar = document.querySelector("img[class*='avatar'],img[alt*='аватар'],img[src*='avatar'],[class*='Avatar'] img");

  return JSON.stringify({
    loggedIn: loggedIn ? '1' : '0',
    name: name,
    phone: phoneMatch ? phoneMatch[0] : '',
    email: emailMatch ? emailMatch[0] : '',
    bonus: bonusMatch ? bonusMatch[1].trim() : '',
    avatar: avatar ? absolute(avatar.currentSrc || avatar.src) : ''
  });
})();
