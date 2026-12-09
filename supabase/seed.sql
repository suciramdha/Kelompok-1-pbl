-- Seed pengembangan (dev-only) — katalog dari mock Flutter + satu outlet.
--
-- Sumber teks/harga: lib/features/home/presentation/mock/home_mock.dart,
-- lib/features/menu/presentation/mock/menu_detail_mock.dart,
-- lib/features/menu/presentation/mock/customize_mock.dart.
-- Gambar memakai remote URL stabil dari lib/core/constants/remote_images.dart.
-- Pilot pickup-only: delivery_enabled = false.
--
-- Jangan menaruh data pelanggan nyata, kunci, atau token di file ini.
-- Seed produksi dijalankan sekali oleh pengguna, bukan oleh agent.

-- ---------------------------------------------------------------- kategori

insert into public.categories (slug, name, sort_order, is_active) values
  ('seblak', 'Seblak', 0, true),
  ('makanan', 'Makanan', 1, true),
  ('cemilan', 'Cemilan', 2, true),
  ('minuman', 'Minuman', 3, true)
on conflict (slug) do update set
  name = excluded.name,
  sort_order = excluded.sort_order,
  is_active = excluded.is_active;

-- ---------------------------------------------------------------- menu

insert into public.menus (
  slug, name, description, category_id, base_price, compare_at_price,
  image_url, badge, cook_time_minutes, is_available, is_featured, sort_order
)
select v.slug, v.name, v.description, c.id, v.base_price, v.compare_at_price,
       v.image_url, v.badge, v.cook_time_minutes, true, v.is_featured, v.sort_order
from (values
  (
    'seblak-prasmanan-komplit', 'Seblak Prasmanan',
    'Pilih kuah Original Kencur, Pedas Korea, atau Tomyum. Bebas pilih aneka topping!',
    'seblak', 10000, null,
    'https://images.unsplash.com/photo-1569718212165-3a8278d5f624?w=600&h=600&fit=crop&q=80&auto=format',
    'Best Seller #1', 12, true, 0
  ),
  (
    'mie-rawit-hijau', 'Mie Rawit Hijau',
    'Bumbu uleg rawit hijau segar, pedas gurih nagih.',
    'makanan', 12000, 15000,
    'https://images.unsplash.com/photo-1569718212165-3a8278d5f624?w=600&h=600&fit=crop&q=80&auto=format',
    'Terlaris #2', 18, false, 1
  ),
  (
    'nasi-goreng-spesial', 'Nasi Goreng',
    'Nasi goreng wangi smoky dengan suwiran ayam & telur.',
    'makanan', 12000, null,
    'https://images.unsplash.com/photo-1603133872878-684f208fb84b?w=600&h=600&fit=crop&q=80&auto=format',
    null, null, false, 2
  ),
  (
    'mie-jontor', 'Mie Jontor',
    'Olahan mie kuah nyemek super pedas cabe merah.',
    'makanan', 12000, null,
    'https://images.unsplash.com/photo-1569718212165-3a8278d5f624?w=600&h=600&fit=crop&q=80&auto=format',
    null, null, false, 3
  ),
  (
    'nasi-ayam-penyet-korek', 'Nasi Ayam Penyet',
    'Ayam goreng gurih digeprek sambal korek minyak panas.',
    'makanan', 18000, null,
    'https://images.unsplash.com/photo-1532550907401-a500c9a57435?w=600&h=600&fit=crop&q=80&auto=format',
    null, null, false, 4
  ),
  (
    'mie-narako', 'Mie Narako',
    'Sensasi pedas manis rempah khas Seblak Lokuak.',
    'makanan', 12000, null,
    'https://images.unsplash.com/photo-1569718212165-3a8278d5f624?w=600&h=600&fit=crop&q=80&auto=format',
    null, null, false, 5
  ),
  (
    'nasgor-ayam-penyet', 'Nasi Goreng Ayam Penyet',
    'Kombinasi nasi goreng spesial + paha ayam penyet pedas.',
    'makanan', 22000, null,
    'https://images.unsplash.com/photo-1603133872878-684f208fb84b?w=600&h=600&fit=crop&q=80&auto=format',
    null, null, false, 6
  ),
  (
    'nasi-katsu-sambal-bawang', 'Nasi Chicken Katsu',
    'Chicken katsu renyah berpadu sambal bawang melimpah.',
    'makanan', 15000, null,
    'https://images.unsplash.com/photo-1532550907401-a500c9a57435?w=600&h=600&fit=crop&q=80&auto=format',
    null, null, false, 7
  ),
  (
    'minas', 'MieNas',
    'Paduan mie goreng dan nasi goreng khas porsi kenyang.',
    'makanan', 15000, null,
    'https://images.unsplash.com/photo-1569718212165-3a8278d5f624?w=600&h=600&fit=crop&q=80&auto=format',
    null, null, false, 8
  ),
  (
    'nuget-crispy', 'Nuget Goreng',
    '5 pcs renyah + saus.',
    'cemilan', 10000, null,
    'https://images.unsplash.com/photo-1541592106381-b31e9677c0e5?w=600&h=600&fit=crop&q=80&auto=format',
    null, null, false, 9
  ),
  (
    'sosis-mekar', 'Sosis Goreng',
    'Bumbu tabur balado.',
    'cemilan', 10000, null,
    'https://images.unsplash.com/photo-1541592106381-b31e9677c0e5?w=600&h=600&fit=crop&q=80&auto=format',
    null, null, false, 10
  ),
  (
    'kentang-gurih', 'Kentang Goreng',
    'Renyah rasa keju/asin.',
    'cemilan', 10000, null,
    'https://images.unsplash.com/photo-1541592106381-b31e9677c0e5?w=600&h=600&fit=crop&q=80&auto=format',
    null, null, false, 11
  ),
  (
    'piscok-lumer', 'Pisang Coklat',
    'Kulit krispi isi cokelat.',
    'cemilan', 10000, null,
    'https://images.unsplash.com/photo-1541592106381-b31e9677c0e5?w=600&h=600&fit=crop&q=80&auto=format',
    null, null, false, 12
  ),
  (
    'chicken-katsu-alacarte', 'Chicken Katsu',
    'Daging ayam tebal fillet murni.',
    'cemilan', 12000, null,
    'https://images.unsplash.com/photo-1532550907401-a500c9a57435?w=600&h=600&fit=crop&q=80&auto=format',
    null, null, false, 13
  ),
  (
    'teh-telur-padang', 'Teh Telur',
    'Stamina & creamy nikmat berbusa.',
    'minuman', 10000, null,
    'https://images.unsplash.com/photo-1556679343-c7306c1976bc?w=600&h=600&fit=crop&q=80&auto=format',
    null, null, false, 14
  ),
  (
    'teh-es-jumbo', 'Teh Es',
    'Penyegar dahaga porsi gelas besar.',
    'minuman', 5000, null,
    'https://images.unsplash.com/photo-1556679343-c7306c1976bc?w=600&h=600&fit=crop&q=80&auto=format',
    null, null, false, 15
  ),
  (
    'es-kosong', 'Es Kosong',
    'Air mineral dingin & es batu kristal.',
    'minuman', 2000, null,
    'https://images.unsplash.com/photo-1556679343-c7306c1976bc?w=600&h=600&fit=crop&q=80&auto=format',
    null, null, false, 16
  ),
  (
    'jus-jeruk', 'Jus Jeruk',
    'Jeruk peras asli kaya vitamin C.',
    'minuman', 10000, null,
    'https://images.unsplash.com/photo-1623065422902-30a2d299bbe4?w=600&h=600&fit=crop&q=80&auto=format',
    null, null, false, 17
  ),
  (
    'jus-pokat', 'Jus Pokat',
    'Alpukat mentega legit dengan susu cokelat.',
    'minuman', 10000, null,
    'https://images.unsplash.com/photo-1623065422902-30a2d299bbe4?w=600&h=600&fit=crop&q=80&auto=format',
    null, null, false, 18
  )
) as v (
  slug, name, description, category_slug, base_price, compare_at_price,
  image_url, badge, cook_time_minutes, is_featured, sort_order
)
join public.categories c on c.slug = v.category_slug
on conflict (slug) do update set
  name = excluded.name,
  description = excluded.description,
  category_id = excluded.category_id,
  base_price = excluded.base_price,
  compare_at_price = excluded.compare_at_price,
  image_url = excluded.image_url,
  badge = excluded.badge,
  cook_time_minutes = excluded.cook_time_minutes,
  is_available = excluded.is_available,
  is_featured = excluded.is_featured,
  sort_order = excluded.sort_order;

-- ---------------------------------------------------------------- grup opsi

insert into public.option_groups (
  slug, name, type, is_required, min_select, max_select, sort_order
) values
  ('kuah', 'Pilihan Kuah', 'single', true, 1, 1, 0),
  ('level-pedas', 'Level Pedas', 'single', true, 1, 1, 1),
  ('topping-kerupuk-karbo', 'Aneka Kerupuk & Karbo', 'multi', false, 0, null, 2),
  ('topping-frozen', 'Frozen Food & Aneka Bakso Gurih', 'multi', false, 0, null, 3),
  ('topping-protein', 'Protein & Sayuran Segar', 'multi', false, 0, null, 4),
  ('topping-tambahan', 'Topping Tambahan', 'multi', false, 0, null, 5),
  ('suhu', 'Suhu Penyajian', 'single', true, 1, 1, 6)
on conflict (slug) do update set
  name = excluded.name,
  type = excluded.type,
  is_required = excluded.is_required,
  min_select = excluded.min_select,
  max_select = excluded.max_select,
  sort_order = excluded.sort_order;

-- ---------------------------------------------------------------- opsi

-- Kuah
insert into public.options (
  group_id, slug, name, description, price_delta, icon_key,
  is_recommended, max_qty, sort_order, tag
)
select g.id, v.slug, v.name, v.description, v.price_delta, v.icon_key,
       v.is_recommended, v.max_qty, v.sort_order, v.tag
from (values
  ('nyemek', 'Kuah Nyemek Gurih', 'Kental basah beraroma kencur bawang dan bumbu rempah medok', 0, null, false, 1, 0, 'Favorit'),
  ('segar', 'Kuah Pedas Berkuah Segar', 'Kuah kaldu merah hangat berlimpah, sedap diseruput selagi panas', 0, null, false, 1, 1, null),
  ('kental', 'Kuah Kental Medok', 'Ekstra rempah rawit kental pekat dengan aroma tumis wangi khas Bandung', 0, null, false, 1, 2, null)
) as v (slug, name, description, price_delta, icon_key, is_recommended, max_qty, sort_order, tag)
cross join (select id from public.option_groups where slug = 'kuah') g
on conflict (group_id, slug) do update set
  name = excluded.name,
  description = excluded.description,
  price_delta = excluded.price_delta,
  icon_key = excluded.icon_key,
  is_recommended = excluded.is_recommended,
  max_qty = excluded.max_qty,
  sort_order = excluded.sort_order,
  tag = excluded.tag;

-- Level pedas
insert into public.options (
  group_id, slug, name, description, price_delta, icon_key,
  is_recommended, max_qty, sort_order, tag
)
select g.id, v.slug, v.name, v.description, v.price_delta, v.icon_key,
       v.is_recommended, v.max_qty, v.sort_order, v.tag
from (values
  ('level-0', 'Tanpa Cabe', 'Gurih Manis Original', 0, 'sentiment_satisfied', false, 1, 0, null),
  ('level-1', 'Pedas Santai', '1 Sendok Sambal', 0, 'local_fire_department', false, 1, 1, 'Gurih'),
  ('level-2', 'Pedas Nampol', '3 Sendok Sambal Rawit', 0, 'local_fire_department', true, 1, 2, 'Favorit'),
  ('level-3', 'Pedas Jontor', '5 Sendok Sambal Rawit', 0, 'local_fire_department', false, 1, 3, 'Ekstrem'),
  ('level-4', 'Pedas Gila', '7 Sendok Cabe Rawit', 0, 'whatshot', false, 1, 4, null),
  ('level-5', 'Level Narako', '10 Sendok Cabe Domba', 0, 'dangerous', false, 1, 5, null)
) as v (slug, name, description, price_delta, icon_key, is_recommended, max_qty, sort_order, tag)
cross join (select id from public.option_groups where slug = 'level-pedas') g
on conflict (group_id, slug) do update set
  name = excluded.name,
  description = excluded.description,
  price_delta = excluded.price_delta,
  icon_key = excluded.icon_key,
  is_recommended = excluded.is_recommended,
  max_qty = excluded.max_qty,
  sort_order = excluded.sort_order,
  tag = excluded.tag;

-- Topping kerupuk & karbo
insert into public.options (
  group_id, slug, name, description, price_delta, icon_key,
  is_recommended, max_qty, sort_order
)
select g.id, v.slug, v.name, v.description, v.price_delta, v.icon_key,
       v.is_recommended, v.max_qty, v.sort_order
from (values
  ('kerupuk-bawang-oranye', 'Kerupuk Bawang Oranye', 'Kenyal khas seblak basah', 2000, null, false, 20, 0),
  ('kerupuk-mawar-putih', 'Kerupuk Mawar Putih', 'Tekstur lembut kenyal', 2000, null, false, 20, 1),
  ('makaroni-spiral', 'Makaroni Spiral', 'Menyerap kuah pedas gurih', 2000, null, false, 20, 2),
  ('mie-kuning-kwetiau', 'Mie Kuning / Kwetiau', 'Kenyang mantap padat', 3000, null, false, 20, 3)
) as v (slug, name, description, price_delta, icon_key, is_recommended, max_qty, sort_order)
cross join (select id from public.option_groups where slug = 'topping-kerupuk-karbo') g
on conflict (group_id, slug) do update set
  name = excluded.name,
  description = excluded.description,
  price_delta = excluded.price_delta,
  icon_key = excluded.icon_key,
  is_recommended = excluded.is_recommended,
  max_qty = excluded.max_qty,
  sort_order = excluded.sort_order;

-- Topping frozen food
insert into public.options (
  group_id, slug, name, description, price_delta, icon_key,
  is_recommended, max_qty, sort_order
)
select g.id, v.slug, v.name, v.description, v.price_delta, v.icon_key,
       v.is_recommended, v.max_qty, v.sort_order
from (values
  ('dumpling-keju', 'Dumpling Keju Lumer', 'Meleleh gurih saat digigit', 3500, null, false, 20, 0),
  ('chikuwa-ikan', 'Chikuwa Ikan', 'Olahan ikan lembut manis', 3000, null, false, 20, 1),
  ('cuanki-lidah', 'Cuanki Lidah Crispy', 'Kriuk gurih rendam kuah', 2500, null, false, 20, 2),
  ('siomay-mini', 'Siomay Mini Kering', 'Garing renyah ekstra gurih', 2000, null, false, 20, 3),
  ('sosis-sapi-bakar', 'Sosis Sapi Bakar Potong', 'Daging sapi beraroma asap', 3000, null, false, 20, 4),
  ('bakso-sapi-urat', 'Bakso Sapi Urat', 'Kenyal padat daging asli', 4000, null, false, 20, 5)
) as v (slug, name, description, price_delta, icon_key, is_recommended, max_qty, sort_order)
cross join (select id from public.option_groups where slug = 'topping-frozen') g
on conflict (group_id, slug) do update set
  name = excluded.name,
  description = excluded.description,
  price_delta = excluded.price_delta,
  icon_key = excluded.icon_key,
  is_recommended = excluded.is_recommended,
  max_qty = excluded.max_qty,
  sort_order = excluded.sort_order;

-- Topping protein & sayur
insert into public.options (
  group_id, slug, name, description, price_delta, icon_key,
  is_recommended, max_qty, sort_order
)
select g.id, v.slug, v.name, v.description, v.price_delta, v.icon_key,
       v.is_recommended, v.max_qty, v.sort_order
from (values
  ('ceker-ayam', 'Ceker Ayam Empuk', 'Presto lembut copot tulang', 3000, null, false, 20, 0),
  ('telur-ayam', 'Telur Ayam Segar', 'Bisa orak-arik / ceplok utuh', 4000, null, false, 20, 1),
  ('jamur-enoki', 'Jamur Enoki Segar', 'Krenyes kenyal segar', 3500, null, false, 20, 2),
  ('sayur-sawi', 'Sayur Sawi Hijau', 'Segar penyeimbang pedas', 2000, null, false, 20, 3)
) as v (slug, name, description, price_delta, icon_key, is_recommended, max_qty, sort_order)
cross join (select id from public.option_groups where slug = 'topping-protein') g
on conflict (group_id, slug) do update set
  name = excluded.name,
  description = excluded.description,
  price_delta = excluded.price_delta,
  icon_key = excluded.icon_key,
  is_recommended = excluded.is_recommended,
  max_qty = excluded.max_qty,
  sort_order = excluded.sort_order;

-- Topping tambahan (detail menu)
insert into public.options (
  group_id, slug, name, description, price_delta, icon_key,
  is_recommended, max_qty, sort_order
)
select g.id, v.slug, v.name, v.description, v.price_delta, v.icon_key,
       v.is_recommended, v.max_qty, v.sort_order
from (values
  ('telur-ekstra', 'Telur Mata Sapi / Dadar Ekstra', 'Setengah matang / matang', 4000, null, false, 5, 0),
  ('sosis-bakar', 'Sosis Bakar Iris', 'Sosis sapi smoky gurih', 3000, null, false, 5, 1),
  ('bakso-goreng', 'Bakso Sapi Goreng Crispy', 'Garing luar, empuk dagingnya', 4000, null, false, 5, 2),
  ('kerupuk-bawang', 'Kerupuk Bawang Pedas Gurih', 'Kriuk renyah tabur bubuk cabai', 2000, null, false, 5, 3),
  ('pangsit-goreng', 'Pangsit Goreng Renyah', 'Isi olahan ayam cincang mini (3 pcs)', 3000, null, false, 5, 4)
) as v (slug, name, description, price_delta, icon_key, is_recommended, max_qty, sort_order)
cross join (select id from public.option_groups where slug = 'topping-tambahan') g
on conflict (group_id, slug) do update set
  name = excluded.name,
  description = excluded.description,
  price_delta = excluded.price_delta,
  icon_key = excluded.icon_key,
  is_recommended = excluded.is_recommended,
  max_qty = excluded.max_qty,
  sort_order = excluded.sort_order;

-- Suhu penyajian
insert into public.options (
  group_id, slug, name, description, price_delta, icon_key,
  is_recommended, max_qty, sort_order
)
select g.id, v.slug, v.name, v.description, v.price_delta, v.icon_key,
       v.is_recommended, v.max_qty, v.sort_order
from (values
  ('dingin', 'Dingin', 'Disajikan dengan es', 0, null, false, 1, 0),
  ('panas', 'Panas', 'Disajikan hangat', 0, null, false, 1, 1)
) as v (slug, name, description, price_delta, icon_key, is_recommended, max_qty, sort_order)
cross join (select id from public.option_groups where slug = 'suhu') g
on conflict (group_id, slug) do update set
  name = excluded.name,
  description = excluded.description,
  price_delta = excluded.price_delta,
  icon_key = excluded.icon_key,
  is_recommended = excluded.is_recommended,
  max_qty = excluded.max_qty,
  sort_order = excluded.sort_order;

-- ---------------------------------------------------------------- tautan menu ↔ grup

insert into public.menu_option_groups (menu_id, group_id, sort_order)
select m.id, g.id, v.sort_order
from (values
  ('seblak-prasmanan-komplit', 'kuah', 0),
  ('seblak-prasmanan-komplit', 'level-pedas', 1),
  ('seblak-prasmanan-komplit', 'topping-kerupuk-karbo', 2),
  ('seblak-prasmanan-komplit', 'topping-frozen', 3),
  ('seblak-prasmanan-komplit', 'topping-protein', 4),
  ('mie-rawit-hijau', 'level-pedas', 0),
  ('mie-rawit-hijau', 'topping-tambahan', 1),
  ('nasi-goreng-spesial', 'topping-tambahan', 0),
  ('mie-jontor', 'level-pedas', 0),
  ('mie-jontor', 'topping-tambahan', 1),
  ('nasi-ayam-penyet-korek', 'topping-tambahan', 0),
  ('mie-narako', 'level-pedas', 0),
  ('mie-narako', 'topping-tambahan', 1),
  ('nasgor-ayam-penyet', 'topping-tambahan', 0),
  ('nasi-katsu-sambal-bawang', 'topping-tambahan', 0),
  ('minas', 'topping-tambahan', 0),
  ('jus-jeruk', 'suhu', 0)
) as v (menu_slug, group_slug, sort_order)
join public.menus m on m.slug = v.menu_slug
join public.option_groups g on g.slug = v.group_slug
on conflict (menu_id, group_id) do update set sort_order = excluded.sort_order;

-- ---------------------------------------------------------------- tautan menu ↔ opsi

-- Level 0, 4, dan 5 hanya untuk Seblak Prasmanan; menu lain memakai level 1–3.
insert into public.menu_options (menu_id, option_id, sort_order)
select mog.menu_id, o.id, o.sort_order
from public.menu_option_groups mog
join public.options o on o.group_id = mog.group_id
where not (
  mog.group_id = (select id from public.option_groups where slug = 'level-pedas')
  and mog.menu_id <> (select id from public.menus where slug = 'seblak-prasmanan-komplit')
  and o.slug in ('level-0', 'level-4', 'level-5')
)
on conflict (menu_id, option_id) do nothing;

-- ---------------------------------------------------------------- tampilan opsi per menu

-- Judul/deskripsi level pedas di Detail Menu; halaman Kustomisasi tetap memakai
-- nama dan deskripsi dasar opsi.
insert into public.menu_options (
  menu_id, option_id, sort_order, name_override, description_override
)
select m.id, o.id, o.sort_order, v.name_override, v.description_override
from (values
  ('mie-rawit-hijau', 'level-1', 'Level 1 - Pedas Santai', 'Rawit hijau uleg tipis-tipis, pas untuk pemula.'),
  ('mie-rawit-hijau', 'level-2', 'Level 2 - Pedas Nampol', 'Rawit hijau dobel uleg mantap, pedas & gurih nagih.'),
  ('mie-rawit-hijau', 'level-3', 'Level 3 - Pedas Narako', 'Ekstra rawit hijau setan segar melimpah, siap basah kuyup!'),
  ('mie-jontor', 'level-1', 'Level 1 - Pedas Santai', 'Rawit hijau uleg tipis-tipis, pas untuk pemula.'),
  ('mie-jontor', 'level-2', 'Level 2 - Pedas Nampol', 'Rawit hijau dobel uleg mantap, pedas & gurih nagih.'),
  ('mie-jontor', 'level-3', 'Level 3 - Pedas Narako', 'Ekstra rawit hijau setan segar melimpah, siap basah kuyup!'),
  ('mie-narako', 'level-1', 'Level 1 - Pedas Santai', 'Rawit hijau uleg tipis-tipis, pas untuk pemula.'),
  ('mie-narako', 'level-2', 'Level 2 - Pedas Nampol', 'Rawit hijau dobel uleg mantap, pedas & gurih nagih.'),
  ('mie-narako', 'level-3', 'Level 3 - Pedas Narako', 'Ekstra rawit hijau setan segar melimpah, siap basah kuyup!'),
  ('seblak-prasmanan-komplit', 'level-1', 'Level 1 - Pedas Santai', 'Rawit hijau uleg tipis-tipis, pas untuk pemula.'),
  ('seblak-prasmanan-komplit', 'level-2', 'Level 2 - Pedas Nampol', 'Rawit hijau dobel uleg mantap, pedas & gurih nagih.'),
  ('seblak-prasmanan-komplit', 'level-3', 'Level 3 - Pedas Narako', 'Ekstra rawit hijau setan segar melimpah, siap basah kuyup!')
) as v (menu_slug, option_slug, name_override, description_override)
join public.menus m on m.slug = v.menu_slug
join public.option_groups g on g.slug = 'level-pedas'
join public.options o on o.group_id = g.id and o.slug = v.option_slug
on conflict (menu_id, option_id) do update set
  name_override = excluded.name_override,
  description_override = excluded.description_override;

-- ---------------------------------------------------------------- outlet

-- Satu outlet, pickup-only. Alamat, telepon, koordinat, dan payload QRIS diisi
-- owner lewat dashboard setelah data nyata tersedia; jangan mengarang di seed.
insert into public.outlets (
  id, name, address_line, phone, latitude, longitude,
  delivery_enabled, delivery_fee_flat, service_fee, free_delivery_min,
  max_delivery_km, qris_static_payload, is_active
) values (
  '00000000-0000-4000-8000-000000000001', 'Seblak Lokuak', null, null, null, null,
  false, 8000, 2000, 50000, 8, null, true
)
on conflict (id) do update set
  name = excluded.name,
  delivery_enabled = excluded.delivery_enabled,
  delivery_fee_flat = excluded.delivery_fee_flat,
  service_fee = excluded.service_fee,
  free_delivery_min = excluded.free_delivery_min,
  max_delivery_km = excluded.max_delivery_km,
  is_active = excluded.is_active;
