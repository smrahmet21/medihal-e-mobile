-- 0008: canlı bildirim akışı.
-- Tasarım: docs/modules/notification.md "Backend"

-- Realtime, yayındaki tablonun satır güvenliğine uyar: kullanıcıya yalnızca kendi bildirimi gider.
alter publication supabase_realtime add table public.bildirim;
