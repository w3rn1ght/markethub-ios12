const fs = require('fs');

function makeDocument() {
  const empty = [];
  empty.length = 0;
  const doc = {
    title: 'Тестовая страница — магазин',
    body: null,
    documentElement: null,
    querySelector: () => null,
    querySelectorAll: () => [],
  };
  return doc;
}

global.document = makeDocument();
global.location = { origin: 'https://example.com', href: 'https://example.com/', pathname: '/product/12345/' };
global.window = global;

function run(file) {
  const code = fs.readFileSync(file, 'utf8');
  try {
    const value = eval(code);
    console.log(file, '=>', String(value).slice(0, 200));
  } catch (error) {
    console.log(file, 'ERROR =>', error && error.stack ? error.stack.split('\n').slice(0, 4).join(' | ') : error);
  }
}

run('Resources/products.js');
run('Resources/details.js');
run('Resources/orders.js');
run('Resources/profile.js');
