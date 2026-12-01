import { element, layout, routeLink } from '../../shared/ui/view.js';
import { photo, recordPath } from '../../shared/ui/catalog.js';
import { enabled, endpoint, items, read } from '../../app/api.js';
import { eventCard } from '../events/event-card.js';
import { applyPriceBand, cityChoices, priceFilter, readFilterOptions } from '../../shared/ui/catalog-filters.js';

function setCities(target, query, options, selected) {
  const cities = cityChoices(options, selected);
  const city = target.querySelector('#home-search').elements.city;
  city.replaceChildren(new Option('Mọi thành phố', ''), ...cities.map(([value, label]) => new Option(label, value)));
  city.value = selected;

  const navigation = target.querySelector('.quick-cities');
  const focusedLink = navigation.contains(document.activeElement) ? document.activeElement.hash : undefined;
  const links = cities.slice(0, 3).map(([value, label]) => {
    const next = new URLSearchParams(query);
    next.set('city', value);
    const link = routeLink(label, 'home/discover?' + next);
    link.dataset.city = value;
    if (value === query.get('city')) {
      link.classList.add('active');
      link.setAttribute('aria-current', 'true');
    }
    return link;
  });
  if (query.size) links.push(routeLink('Xóa lọc', 'home/discover'));
  navigation.replaceChildren(...links);
  if (focusedLink) links.find(link => link.hash === focusedLink)?.focus({ preventScroll: true });
}

export function renderHome(target, query, view) {
  target.append(view);
  const form = target.querySelector('#home-search');
  form.elements.query.value = query.get('query') ?? '';
  const price = priceFilter(query).control;
  const selectedPrice = price.value;
  form.elements.price.replaceChildren(...price.options);
  form.elements.price.value = selectedPrice;
  setCities(target, query, undefined, query.get('city') ?? '');

  const more = new URLSearchParams(query);
  applyPriceBand(more);
  more.set('upcoming', 'on');
  target.querySelector('a[href*="upcoming"]').href = '#events?' + more;

  form.addEventListener('submit', event => {
    event.preventDefault();
    const filters = new URLSearchParams();
    for (const [name, value] of new FormData(form)) {
      if (value.trim()) filters.set(name, value.trim());
    }
    location.hash = '#home/discover' + (filters.size ? '?' + filters : '');
  });
}

function renderCategories(target, rows) {
  const section = target.querySelector('[aria-labelledby="themes-title"]');
  const status = section.querySelector('[data-themes-status]');
  section.removeAttribute('aria-busy');
  if (!rows?.length) {
    status.textContent = rows ? 'Chưa có danh mục công khai.' : 'Danh mục sở thích chưa khả dụng.';
    return;
  }

  const themes = {
    'Âm nhạc': ['music', 'Lễ hội, concert và nhạc sống'],
    'Nghệ thuật': ['art', 'Triển lãm và nghệ thuật đương đại'],
    'Sân khấu': ['theatre', 'Kịch và biểu diễn trực tiếp'],
    'Hội thảo': ['conference', 'Gặp gỡ và học hỏi từ diễn giả'],
    Workshop: ['workshop', 'Trải nghiệm thực hành']
  };
  const cards = rows.map(({ name }) => {
    const [cover, description] = Object.hasOwn(themes, name) ? themes[name] : ['venue'];
    const link = routeLink('', 'events?' + new URLSearchParams({ cat: name }));
    link.append(photo('assets/images/' + cover + '.webp'), element('strong', name));
    if (description) link.append(element('small', description));
    const item = element('li');
    item.append(link);
    return item;
  });
  section.querySelector('.theme-list').replaceChildren(...cards);
  status.hidden = true;
}

export async function loadHomeData(target, query, api, signal) {
  if (signal.aborted) return;
  const search = new URLSearchParams({ upcoming: 'true', limit: '4' });
  for (const [name, key] of [['query', 'q'], ['city', 'city'], ['cat', 'category'], ['minPrice', 'minPrice'], ['maxPrice', 'maxPrice'], ['price', 'price']]) {
    if (query.get(name)) search.set(key, query.get(name));
  }
  applyPriceBand(search);

  if (enabled(api, 'work.overview')) {
    const organizer = target.querySelector('[data-organizer-link]');
    organizer.href = '#work';
    organizer.textContent = 'Vào khu vực vận hành';
  }

  const banners = read(api, 'catalog.banners', endpoint('banners'), { signal }).then(response => {
    if (signal.aborted) return;
    const banner = items(response)?.[0];
    if (!banner) return;
    const title = target.querySelector('#home-title');
    if (banner.title) {
      const [first, second] = banner.title.split('|');
      title.replaceChildren(first);
      if (second) title.append(element('br'), element('span', second));
    }
    if (banner.text) title.nextElementSibling.textContent = banner.text;
    if (banner.image) {
      const picture = photo(banner.image);
      picture.className = 'hero-banner-image';
      picture.loading = 'eager';
      target.querySelector('.hero').prepend(picture);
    }
  });

  const featured = read(api, 'catalog.events', endpoint('events'), {
    signal, query: new URLSearchParams({ featured: 'true', limit: '1' })
  }).then(response => {
    if (signal.aborted) return;
    const pick = items(response)?.[0];
    if (!pick) return;
    const link = target.querySelector('[data-featured-link]');
    link.href = '#' + recordPath('event', pick.id);
    link.querySelector('strong').textContent = pick.title;
    link.hidden = false;
  });

  const upcoming = read(api, 'catalog.events', endpoint('events'), { signal, query: search }).then(response => {
    if (signal.aborted) return;
    const section = target.querySelector('[aria-labelledby="upcoming-title"]');
    const status = section.querySelector('[data-upcoming-status]');
    const rows = items(response);
    if (rows?.length) {
      status.replaceWith(layout('catalog-grid', ...rows.map(row => eventCard(row, api))));
    } else {
      status.textContent = rows ? 'Không có sự kiện sắp diễn ra.' : 'Chưa tải được danh sách sự kiện.';
    }
    if (rows) {
      const suffix = response?.nextCursor ? '+ sự kiện phù hợp' : ' sự kiện phù hợp';
      section.querySelector('[data-upcoming-count]').textContent = rows.length + suffix;
    }
    section.removeAttribute('aria-busy');
  });

  const filters = readFilterOptions(api, signal).then(options => {
    if (signal.aborted || !options) return;
    const form = target.querySelector('#home-search');
    const selectedPrice = form.elements.price.value;
    const price = priceFilter(new URLSearchParams({ price: selectedPrice }), options.priceBands).control;
    form.elements.price.replaceChildren(...price.options);
    form.elements.price.value = selectedPrice;
    setCities(target, query, options.cities, form.elements.city.value);
  });

  const categories = read(api, 'catalog.categories', endpoint('event-categories'), { signal }).then(response => {
    if (!signal.aborted) renderCategories(target, items(response));
  });

  await Promise.all([banners, featured, upcoming, filters, categories]);
}
