-- Nilai enum baru tidak dapat dipakai dalam transaksi yang sama, jadi migrasi ini terpisah dari transisinya.

alter type public.order_status add value if not exists 'ready';
