-- Ejecutar con psql en primario y replica. Las ramas distinguen los roles.
SELECT pg_is_in_recovery() AS replica \gset
SHOW transaction_read_only;
\if :replica
SELECT status, sender_host, sender_port, written_lsn, flushed_lsn FROM pg_stat_wal_receiver;
SELECT pg_last_wal_receive_lsn() AS wal_recibido, pg_last_wal_replay_lsn() AS wal_aplicado, pg_wal_lsn_diff(pg_last_wal_receive_lsn(), pg_last_wal_replay_lsn()) AS diferencia_bytes;
\else
SELECT state, sync_state, pg_current_wal_lsn() AS wal_generado, sent_lsn, write_lsn, flush_lsn, replay_lsn, pg_wal_lsn_diff(pg_current_wal_lsn(), replay_lsn) AS diferencia_bytes FROM pg_stat_replication;
\endif
